import { Injectable, UnprocessableEntityException } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { DataSource } from 'typeorm';
import { PythonWorkerService } from '../core/python-worker.service';
import { RedisService } from '../core/redis.service';
import { CharacterEntity } from '../database/entities';

interface Catalog {
  provider: string;
  cloud_configured: boolean;
  fallback_enabled: boolean;
  ready: boolean;
  voices: { voice_id: string; recommended: boolean; recommended_archetypes: string[] }[];
}

@Injectable()
export class VoiceService {
  // Status depends on this process's provider settings. Rotate the key on restart.
  private readonly catalogKey = `voices:${randomUUID()}`;

  constructor(
    private readonly worker: PythonWorkerService,
    private readonly redis: RedisService,
    private readonly db: DataSource,
  ) {}

  async catalog(archetype?: string) {
    if (archetype !== undefined && typeof archetype !== 'string') {
      throw new UnprocessableEntityException('Invalid archetype');
    }
    const cached = await this.redis.get(this.catalogKey);
    let catalog: Catalog;
    if (cached) {
      catalog = JSON.parse(cached) as Catalog;
    } else {
      catalog = await this.worker.run<Catalog>('media.voice_catalog', {});
      await this.redis.set(this.catalogKey, JSON.stringify(catalog), 60);
    }
    if (!archetype) return catalog;
    const voices = catalog.voices.map(voice => ({
      ...voice, recommended: voice.recommended_archetypes.includes(archetype),
    }));
    voices.sort((a, b) => Number(b.recommended) - Number(a.recommended));
    return { ...catalog, voices };
  }

  async preview(request: unknown) {
    let refAudioUri: string | undefined;
    if (request && typeof request === 'object' && 'character_id' in request &&
        typeof request.character_id === 'string' && request.character_id) {
      const character = await this.db.getRepository(CharacterEntity).findOneBy({ id: request.character_id });
      const continuity = character?.continuity_state_json as {
        core_profile?: { voice_anchor?: { ref_audio_uri?: string } };
      } | undefined;
      refAudioUri = continuity?.core_profile?.voice_anchor?.ref_audio_uri;
    }
    return this.worker.run('media.voice_preview', { request, ref_audio_uri: refAudioUri });
  }

  file(filename: string) {
    return this.worker.run<string>('media.voice_file', { filename });
  }
}
