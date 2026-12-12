import { RedisService } from '../core/redis.service';
import { pricing, recordCost, reserve, settle, usage } from './render-usage';
import { RenderQueue } from './render-queue';
import {
  ConflictException, Injectable, Logger, NotFoundException,
  OnApplicationBootstrap, OnModuleDestroy, UnprocessableEntityException,
} from '@nestjs/common';
import { realpath, stat } from 'node:fs/promises';
import { isAbsolute, relative, resolve } from 'node:path';
import { DataSource, EntityManager, In } from 'typeorm';
import { CharacterEntity, DiaryEntryEntity, RenderJobEntity } from '../database/entities';
import { PythonWorkerService } from '../core/python-worker.service';
import { DraftDto, RenderDto, UpdateEntryDto } from './entry.dto';

type RenderKind = 'render' | 'keyframes';
type JsonObject = Record<string, any>;
interface DirectorOutput {
  vlog_title?: string;
  shots?: JsonObject[];
  continuity_diff?: JsonObject;
  selected_outfit_ids?: string[];
}
interface RenderOutput { frames: number[]; storyboard_path: string }

function entryResponse(row: DiaryEntryEntity) {
  const {
    shots_json: shots, selected_outfit_ids_json: selected_outfit_ids,
    continuity_snapshot_json: continuity_snapshot, proposed_diff_json: proposed_diff, ...fields
  } = row;
  return { ...fields, shots, selected_outfit_ids, continuity_snapshot, proposed_diff };
}

function jobResponse(job: RenderJobEntity) {
  const { job_type: _kind, request_id: _requestId, ...response } = job;
  return response;
}

@Injectable()
export class EntryService implements OnApplicationBootstrap, OnModuleDestroy {
  private readonly logger = new Logger(EntryService.name);
  private readonly queue: RenderQueue;

  constructor(private readonly db: DataSource, private readonly worker: PythonWorkerService,
              private readonly redis: RedisService) {
    this.queue = new RenderQueue(db, (manager, job) => this.execute(manager, job));
  }

  async onApplicationBootstrap() {
    pricing();
    const mode = process.env.RENDER_MODE || 'embedded';
    if (mode === 'api') return;
    if (!['embedded', 'worker'].includes(mode)) throw new Error('Invalid RENDER_MODE');
    await this.redis.subscribeRender(() => this.queue.wake());
    this.queue.start(Number(process.env.RENDER_CONCURRENCY || 1));
  }

  async onModuleDestroy() {
    await this.queue.stop();
  }

  private async entry(id: string, manager = this.db.manager, lock = false) {
    const row = await manager.findOne(DiaryEntryEntity, {
      where: { id }, ...(lock ? { lock: { mode: 'pessimistic_write' as const } } : {}),
    });
    if (!row) throw new NotFoundException('日记条目不存在');
    return row;
  }

  private async character(id: string) {
    const row = await this.db.manager.findOneBy(CharacterEntity, { id });
    if (!row) throw new NotFoundException('角色不存在');
    return row;
  }

  async list(id: string) {
    await this.character(id);
    const rows = await this.db.manager.find(DiaryEntryEntity, {
      where: { character_id: id }, order: { day_index: 'DESC', created_at: 'DESC' },
    });
    return rows.map(entryResponse);
  }

  async get(id: string) {
    return entryResponse(await this.entry(id));
  }

  async draft(id: string, dto: DraftDto) {
    const character = await this.character(id);
    const state = structuredClone(character.continuity_state_json);
    if (dto.weather_override != null) state.environment_state.weather = dto.weather_override;
    if (dto.temperature_override != null) state.environment_state.temperature_c = dto.temperature_override;
    const output = await this.worker.run<DirectorOutput>('entry.draft', {
      state, mode: dto.mode, user_input: dto.user_input,
      selected_item_ids: dto.selected_item_ids, target_duration_sec: dto.target_duration_sec,
    });
    const entry = this.db.manager.create(DiaryEntryEntity, {
      character_id: id,
      day_index: Number(state.current_day_index), entry_date: String(state.environment_state.current_date),
      title: output.vlog_title || `第${state.current_day_index}天日记`, user_input: dto.user_input.trim(),
      status: 'draft', shots_json: output.shots || [], proposed_diff_json: output.continuity_diff || {},
      continuity_snapshot_json: state, selected_outfit_ids_json: output.selected_outfit_ids || [],
      committed_at: null, storyboard_path: null, video_url: null,
    });
    return entryResponse(await this.db.manager.save(entry));
  }

  async edit(id: string, dto: UpdateEntryDto) {
    return this.db.transaction(async manager => {
      const entry = await this.entry(id, manager, true);
      if (entry.committed_at || entry.status === 'committed') {
        throw new ConflictException('已提交写入记忆的日记不可再修改');
      }
      if (await this.activeJob(manager, id)) {
        throw new ConflictException('生成任务正在使用当前分镜，请等任务结束后再修改');
      }
      if (dto.title != null) entry.title = dto.title;
      if (dto.selected_outfit_ids != null) entry.selected_outfit_ids_json = dto.selected_outfit_ids;
      if (dto.shots != null) entry.shots_json = dto.shots.map(shot => ({ ...shot }));
      return entryResponse(await manager.save(entry));
    });
  }

  async commit(id: string, expected?: number) {
    return this.db.transaction(async manager => {
      const entry = await this.entry(id, manager, true);
      if (entry.committed_at || entry.status === 'committed') {
        throw new ConflictException('该日记的记忆增量已提交，不能重复写入');
      }
      const character = await manager.findOne(CharacterEntity, {
        where: { id: entry.character_id }, lock: { mode: 'pessimistic_write' },
      });
      if (!character) throw new NotFoundException('关联角色不存在');
      if (expected != null && expected !== character.diary_version) {
        throw new ConflictException(`角色日记版本已更新（当前 v${character.diary_version}，请求 v${expected}），请刷新后复核再提交`);
      }
      if (Number(character.continuity_state_json.current_day_index) !== entry.day_index) {
        throw new ConflictException('该草稿的日记天数已变化，请为当前天数重新生成草稿');
      }
      character.continuity_state_json = await this.worker.run<JsonObject>('entry.commit', {
        state: character.continuity_state_json,
        director: {
          day_index: entry.day_index, vlog_title: entry.title,
          selected_outfit_ids: entry.selected_outfit_ids_json, continuity_diff: entry.proposed_diff_json,
        },
      });
      character.diary_version++;
      entry.status = 'committed';
      entry.committed_at = new Date();
      const { continuity_state_json: continuity_state, ...fields } = await manager.save(character);
      return { character: { ...fields, continuity_state }, entry: entryResponse(await manager.save(entry)) };
    });
  }

  async enqueue(id: string, kind: RenderKind, dto?: RenderDto) {
    // Read the latest balance after acquiring the character lock.
    const job = await this.db.transaction('READ COMMITTED', async manager => {
      const entry = await this.entry(id, manager, true);
      const requestId = dto?.request_id?.toLowerCase() ?? null;
      if (requestId) {
        const previous = await manager.findOneBy(RenderJobEntity, { entry_id: id, job_type: kind, request_id: requestId });
        if (previous) {
          if (dto?.backend && previous.backend !== dto.backend) {
            throw new ConflictException('该生成请求已使用另一种渲染方式');
          }
          return previous;
        }
      }
      const committed = entry.status === 'committed' || !!entry.committed_at;
      if (kind === 'keyframes' && committed) {
        throw new ConflictException('已提交写入记忆的日记不可重绘首帧');
      }
      const renderBackend = dto?.backend || process.env.RENDER_BACKEND || 'mock';
      const active = await this.activeJob(manager, id);
      if (active) {
        if (!requestId && active.job_type === kind && active.backend === renderBackend) return active;
        throw new ConflictException('该日记已有生成任务，请等当前任务结束');
      }
      if (kind === 'render' && !committed) {
        entry.status = 'rendering';
        await manager.save(entry);
      }
      const created = await manager.save(manager.create(RenderJobEntity, {
        entry_id: id, job_type: kind, request_id: requestId, backend: renderBackend,
        status: 'queued', progress: 5, stage_message: kind === 'keyframes' ? '已加入首帧预览队列…' : '已加入渲染队列…',
        output_video_url: null, error_message: null,
      }));
      await reserve(manager, entry.character_id, created.id, kind);
      return created;
    });
    if (job.status === 'queued') {
      this.queue.wake();
      void this.redis.notifyRender().catch(() => this.logger.warn('渲染通知失败，等待队列轮询'));
    }
    return jobResponse(job);
  }

  async quota(characterId: string) {
    await this.character(characterId);
    return usage(this.db.manager, characterId);
  }

  async job(id: string) {
    const job = await this.db.manager.findOneBy(RenderJobEntity, { id });
    if (!job) throw new NotFoundException('渲染任务不存在');
    return jobResponse(job);
  }

  private activeJob(manager: EntityManager, entryId: string) {
    return manager.findOne(RenderJobEntity, {
      where: { entry_id: entryId, status: In(['queued', 'running']) },
      order: { created_at: 'ASC', id: 'ASC' },
    });
  }

  private async execute(manager: EntityManager, job: RenderJobEntity) {
    // Legacy rows store the operation in the queue message.
    const keyframes = job.job_type ? job.job_type === 'keyframes'
      : job.stage_message.includes('首帧') || job.stage_message.includes('镜头构图');
    const kind: RenderKind = keyframes ? 'keyframes' : 'render';
    try {
      job.job_type = kind;
      job.status = 'running';
      job.progress = 15;
      job.stage_message = keyframes ? '正在生成分镜首帧…' : '正在渲染视频…';
      await manager.save(job);
      const source = await this.entry(job.entry_id, manager);
      const output = await this.worker.run<RenderOutput>(
        `entry.${kind}`, { entry: source, backend: job.backend }, async (progress: number, message: string) => {
          job.progress = Math.max(job.progress, Math.min(progress, 99));
          job.stage_message = message.slice(0, 250);
          await manager.save(job);
        }, event => recordCost(manager, job.id, event),
      );
      await manager.transaction(async tx => {
        const entry = await this.entry(job.entry_id, tx, true);
        const prefix = '/' + (process.env.API_V1_PREFIX || 'api/v1').replace(/^\/+|\/+$/g, '');
        entry.storyboard_path = output.storyboard_path;
        const frames = new Set(output.frames);
        entry.shots_json = entry.shots_json.map((shot, i) => {
          const index = Number(shot.shot_index ?? i + 1);
          return frames.has(index) ? { ...shot, keyframe_url: `${prefix}/entries/${entry.id}/keyframes/${index}.png` } : shot;
        });
        if (!keyframes) {
          job.output_video_url = `${prefix}/entries/${entry.id}/preview.mp4`;
          entry.video_url = job.output_video_url;
          if (!entry.committed_at && entry.status !== 'committed') entry.status = 'rendered';
        }
        job.status = 'completed';
        job.progress = 100;
        job.stage_message = keyframes ? '分镜首帧预览已生成' : '渲染完成，可以回看并确认写入角色日记';
        await tx.save(entry);
        await settle(tx, job.id, 'spent');
        await tx.save(job);
      });
    } catch (error) {
      job.status = 'failed';
      job.stage_message = keyframes ? '首帧预览生成异常' : '渲染遇到异常';
      job.error_message = error instanceof Error ? error.message : String(error);
      await manager.transaction(async tx => {
        await settle(tx, job.id, 'released');
        if (!keyframes) {
          await tx.update(DiaryEntryEntity, { id: job.entry_id, status: 'rendering' }, { status: 'draft' });
        }
        await tx.save(job);
      });
    }
  }

  async media(id: string, indexText?: string) {
    const keyframe = indexText !== undefined;
    const index = Number(indexText);
    if (keyframe && !/^-?\d+$/.test(indexText)) throw new UnprocessableEntityException('分镜序号必须为整数');
    if (keyframe && (index < 1 || index > 99)) throw new NotFoundException('分镜首帧不存在');
    const entry = await this.entry(id);
    if (!keyframe && !entry.video_url) throw new NotFoundException('成片尚未生成');
    const root = resolve(process.env.EXPORTS_DIR || 'data/exports');
    const filename = keyframe ? `keyframes/shot_${String(index).padStart(2, '0')}.png` : 'preview.mp4';
    if (process.env.STORAGE_PROVIDER === 's3') {
      return this.worker.run<string>('media.export_file', { id: entry.id, filename });
    }
    const missing = new NotFoundException(keyframe ? '分镜首帧尚未生成' : '成片文件不存在，请重新生成');
    try {
      const file = await realpath(resolve(root, entry.id, filename));
      const path = relative(await realpath(root), file);
      if (path.startsWith('..') || isAbsolute(path) || !(await stat(file)).isFile()) throw missing;
      return file;
    } catch {
      throw missing;
    }
  }
}
