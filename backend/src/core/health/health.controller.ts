import { Controller, Get, ServiceUnavailableException } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { RedisService } from '../redis.service';

@Controller()
export class HealthController {
  constructor(private readonly db: DataSource, private readonly redis: RedisService) {}

  @Get(['health', ((process.env.API_V1_PREFIX || 'api/v1').replace(/^\/+|\/+$/g, '')) + '/health'])
  async health() {
    try {
      await Promise.all([this.db.query('SELECT 1'), this.redis.ping()]);
    } catch {
      throw new ServiceUnavailableException('存储服务不可用');
    }
    return {
      status: 'ok', app_name: process.env.APP_NAME || 'AI Vlog Backend API',
      director_mode: process.env.DIRECTOR_MODE || 'mock',
      director_language: process.env.DIRECTOR_LANGUAGE || 'zh-CN',
      render_backend: process.env.RENDER_BACKEND || 'mock',
      tts_provider: process.env.TTS_PROVIDER || 'mock',
    };
  }
}
