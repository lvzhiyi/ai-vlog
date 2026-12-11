import { BadRequestException, ConflictException, Injectable, Logger, NotFoundException, OnApplicationBootstrap, OnApplicationShutdown } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import type { Request } from 'express';
import { DataSource, EntityManager, In } from 'typeorm';
import { PythonWorkerService } from '../core/python-worker.service';
import { CharacterAssetJobEntity, CharacterEntity } from '../database/entities';
import { applyContinuity, applyProfile, makePet, sceneForUpload, State, wardrobeItem } from './character-state';

type UploadKind = 'avatar' | 'scene' | 'wardrobe' | 'pet' | 'voice_ref';
type CharacterFields = Pick<CharacterEntity, 'name' | 'city' | 'voice_id' | 'avatar_url' | 'continuity_state_json'>;
type Upload = { bind: true; body: unknown } | { base64: string; mime: string };

function detail(row: CharacterEntity) {
  const { continuity_state_json, ...fields } = row;
  return { ...fields, continuity_state: continuity_state_json };
}

function jobView(row: CharacterAssetJobEntity) {
  const { target_keys_json, result_json, ...fields } = row;
  return { ...fields, target_keys: target_keys_json, result: result_json };
}

@Injectable()
export class CharacterService implements OnApplicationBootstrap, OnApplicationShutdown {
  private timer?: NodeJS.Timeout;
  private draining = false;
  private closing = false;
  private readonly logger = new Logger(CharacterService.name);

  constructor(private readonly db: DataSource, private readonly worker: PythonWorkerService) {}

  onApplicationBootstrap() {
    this.timer = setInterval(() => void this.drain(), 3000);
    this.timer.unref();
    void this.drain();
  }

  onApplicationShutdown() {
    this.closing = true;
    clearInterval(this.timer);
  }

  private run<T>(name: string, data: object = {}) {
    return this.worker.run<T>('character.' + name, data);
  }

  archetypes() { return this.run('archetypes'); }
  suggest(body: unknown) { return this.run('suggest', { body }); }

  async list() {
    const rows = await this.db.getRepository(CharacterEntity).find({ order: { created_at: 'ASC' } });
    return rows.map(row => {
      const state: State = row.continuity_state_json;
      const env = state.environment_state ?? {};
      const { id, name, city, avatar_url, voice_id, diary_version } = row;
      return {
        id, name, city, avatar_url, voice_id, diary_version, current_day_index: Number(state.current_day_index ?? 1),
        current_date: String(env.current_date ?? ''), weather: String(env.weather ?? ''),
        temperature_c: Number(env.temperature_c ?? 20), pet_count: state.pets?.length ?? 0,
        wardrobe_count: state.wardrobe_and_inventory?.length ?? 0,
        active_loop_count: (state.episodic_memory?.open_loops ?? []).filter((loop: State) => loop.status === 'active').length,
      };
    });
  }

  async create(body: unknown) {
    const id = 'char_' + randomUUID().replaceAll('-', '').slice(0, 10);
    const fields = await this.run<CharacterFields>('create', { id, body });
    const repo = this.db.getRepository(CharacterEntity);
    return detail(await repo.save(repo.create({ ...fields, id, diary_version: 1 })));
  }

  private async record(id: string, manager = this.db.manager) {
    const row = await manager.findOneBy(CharacterEntity, { id });
    if (!row) throw new NotFoundException('角色不存在');
    return row;
  }

  async get(id: string) { return detail(await this.record(id)); }

  assetPath(id: string, filename: string) {
    return this.run<{ path: string; mime: string }>('asset_path', { id, filename });
  }

  private async change(id: string, apply: (state: State, record: CharacterEntity) => Promise<void> | void, manager: EntityManager = this.db.manager) {
    // Generation and edits may overlap. Reapply the edit to the newest snapshot if another writer won.
    for (let attempt = 0; attempt < 5; attempt++) {
      const row = await this.record(id, manager);
      await apply(row.continuity_state_json, row);
      const update = await manager.update(CharacterEntity, { id, diary_version: row.diary_version }, {
        continuity_state_json: row.continuity_state_json, city: row.city, avatar_url: row.avatar_url,
        voice_id: row.voice_id, diary_version: row.diary_version + 1, updated_at: new Date(),
      });
      if (update.affected) return this.record(id, manager);
    }
    throw new ConflictException('角色信息已更新，请重新提交');
  }

  async profile(id: string, body: unknown) {
    return detail(await this.change(id, async (state, row) => {
      const patch = await this.run<State>('profile', { body, core: state.core_profile ?? {} });
      applyProfile(state, patch);
      if (patch.city?.trim()) row.city = patch.city.trim();
      if (patch.voice_id?.trim()) row.voice_id = patch.voice_id.trim();
    }));
  }

  async continuity(id: string, body: unknown) {
    const patch = await this.run<State>('continuity', { body });
    return detail(await this.change(id, state => applyContinuity(state, patch)));
  }

  async weather(id: string) {
    return detail(await this.change(id, async (state, row) => {
      const weather = await this.run<State>('weather', { city: row.city });
      Object.assign(state.environment_state ??= {}, weather);
    }));
  }

  async addWardrobe(id: string, body: unknown) {
    await this.record(id);
    const itemId = 'item_' + randomUUID().slice(0, 8);
    const item = await this.run<State>('wardrobe', { id, body, prefix: 'wardrobe_' + itemId });
    return detail(await this.change(id, state => {
      (state.wardrobe_and_inventory ??= []).push({
        ...item, item_id: itemId, wear_count: 0, last_worn_day: null, acquired_day: Number(state.current_day_index ?? 1),
      });
    }));
  }

  async removeWardrobe(id: string, item: string) {
    return detail(await this.change(id, state => {
      wardrobeItem(state, item);
      state.wardrobe_and_inventory = state.wardrobe_and_inventory.filter((entry: State) => entry.item_id !== item);
    }));
  }

  private async readUpload(request: Request, kind: UploadKind): Promise<Upload> {
    const mime = (request.headers['content-type'] ?? '').split(';')[0].trim().toLowerCase();
    if ((kind === 'avatar' || kind === 'wardrobe') && mime === 'application/json') {
      return { bind: true, body: request.body };
    }
    const audio = kind === 'voice_ref';
    const limit = (audio ? 15 : 5) * 1024 * 1024;
    const check = (size: number) => {
      if (size > limit) throw new BadRequestException(audio ? '请上传不超过 15 MB 的声音样本' : '请上传不超过 5 MB 的图片');
    };
    check(Number(request.headers['content-length']));
    if (Buffer.isBuffer(request.body)) {
      check(request.body.length);
      return { base64: request.body.toString('base64'), mime };
    }
    const chunks: Buffer[] = [];
    let size = 0;
    for await (const chunk of request) {
      const data = Buffer.from(chunk);
      size += data.length;
      check(size);
      chunks.push(data);
    }
    return { base64: Buffer.concat(chunks).toString('base64'), mime };
  }

  async upload(id: string, kind: UploadKind, request: Request, targetId = '') {
    await this.record(id);
    const data = await this.readUpload(request, kind);
    return detail(await this.change(id, async (state, row) => {
      const core = state.core_profile ??= {};
      let target: State | undefined;
      let prefix: string = kind;
      if (kind === 'scene') {
        target = sceneForUpload(state, targetId);
        prefix = 'scene_' + (target.scene_id || targetId);
      } else if (kind === 'wardrobe') {
        target = wardrobeItem(state, targetId);
        prefix = 'wardrobe_' + targetId;
      } else if (kind === 'pet') {
        const pets: State[] = state.pets ??= [];
        if (!pets.length) pets.push(makePet('麻薯', '银渐层', '猫'));
        target = pets[0];
        prefix = 'pet_01';
        state.last_updated_at = new Date().toISOString();
      }
      const url = await this.run<string>('upload', { ...data, prefix, id });
      if (target) target.ref_image_uri = url;
      else if (kind === 'avatar') {
        const anchors = core.visual_anchors ??= {};
        anchors.face_sheet_uris = [url, ...(anchors.face_sheet_uris ?? []).filter((u: string) => u && u !== url)];
        row.avatar_url = url;
      } else {
        const anchor = core.voice_anchor ??= {};
        anchor.ref_audio_uri = url;
        anchor.params = await this.run<State>('voice_params', { params: anchor.params });
        state.last_updated_at = new Date().toISOString();
      }
    }));
  }

  async generate(id: string, body: unknown) {
    await this.record(id);
    const { emotions, backend } = await this.run<{ emotions: string[]; backend: string }>('expression_request', { body });
    const jobs = this.db.getRepository(CharacterAssetJobEntity);
    const job = await jobs.save(jobs.create({
      id: randomUUID().replaceAll('-', ''), character_id: id, backend, job_type: 'expressions', status: 'queued',
      target_keys_json: emotions, progress: 5, stage_message: '已加入情感定妆照生成队列…', result_json: {}, error_message: null,
    }));
    setImmediate(() => void this.drain());
    return jobView(job);
  }

  private nextJob(manager: EntityManager) {
    return manager.findOne(CharacterAssetJobEntity, {
      where: { status: In(['queued', 'running']), job_type: 'expressions' },
      order: { created_at: 'ASC', id: 'ASC' },
    });
  }

  private async drain() {
    if (this.draining || this.closing) return;
    this.draining = true;
    try {
      if (!await this.nextJob(this.db.manager)) return;
      const runner = this.db.createQueryRunner();
      let locked = false;
      try {
        await runner.connect();
        // A dead instance releases this connection-scoped lock, leaving its job eligible for replay.
        const [result] = await runner.query("SELECT GET_LOCK(SHA2(CONCAT(DATABASE(), ':expressions'), 256), 0) AS acquired");
        locked = Number(result.acquired) === 1;
        if (!locked) return;
        while (!this.closing) {
          const job = await this.nextJob(runner.manager);
          if (!job) break;
          await this.render(runner.manager, job);
        }
      } finally {
        try {
          if (locked) await runner.query("SELECT RELEASE_LOCK(SHA2(CONCAT(DATABASE(), ':expressions'), 256))");
        } finally {
          await runner.release();
        }
      }
    } catch (error) {
      if (!this.closing) this.logger.error(error);
    } finally {
      this.draining = false;
    }
  }

  private async render(manager: EntityManager, job: CharacterAssetJobEntity) {
    const jobs = manager.getRepository(CharacterAssetJobEntity);
    const { id, character_id, target_keys_json: emotions, backend } = job;
    try {
      const row = await this.record(character_id, manager);
      await jobs.update(id, { status: 'running', progress: 15, stage_message: `正在准备 ${emotions.length} 张角色情感定妆照…` });
      const sheets = await this.worker.run<State>('character.render_expressions', {
        id: character_id, job_id: id, state: row.continuity_state_json, backend, emotions,
      }, async (progress, message) => {
        await jobs.update(id, { progress, stage_message: message.slice(0, 250) });
      });
      await manager.transaction(async tx => {
        const latest = await tx.findOne(CharacterEntity, { where: { id: character_id }, lock: { mode: 'pessimistic_write' } });
        if (!latest) throw new NotFoundException('角色不存在');
        const state = latest.continuity_state_json;
        const core = state.core_profile ??= {};
        const anchors = core.visual_anchors ??= {};
        Object.assign(anchors.expression_sheets ??= {}, sheets);
        state.last_updated_at = new Date().toISOString();
        latest.diary_version++;
        await tx.save(latest);
        await tx.update(CharacterAssetJobEntity, id, {
          status: 'completed', progress: 100, stage_message: `已完成 ${Object.keys(sheets).length} 张情感定妆照`,
          result_json: { expression_sheets: sheets }, error_message: null,
        });
      });
    } catch (error) {
      await jobs.update(id, { status: 'failed', stage_message: '情感定妆照生成失败', error_message: error instanceof Error ? error.message : String(error) });
    }
  }

  async jobs(id: string) {
    await this.record(id);
    const rows = await this.db.getRepository(CharacterAssetJobEntity).find({ where: { character_id: id }, order: { created_at: 'DESC' }, take: 20 });
    return rows.map(jobView);
  }

  async job(id: string, jobId: string) {
    const row = await this.db.getRepository(CharacterAssetJobEntity).findOneBy({ id: jobId, character_id: id });
    if (!row) throw new NotFoundException('资产生成任务不存在');
    return jobView(row);
  }
}
