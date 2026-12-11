import { Injectable, Logger, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import Redis from 'ioredis';

@Injectable()
export class RedisService implements OnModuleInit, OnModuleDestroy {
  private readonly client = new Redis(process.env.REDIS_URL || 'redis://127.0.0.1:6379', {
    lazyConnect: true, maxRetriesPerRequest: 1, keyPrefix: 'aivlog:',
  });

  async onModuleInit() {
    this.client.on('error', error => Logger.warn(error.message, 'Redis'));
    await this.client.connect();
  }

  onModuleDestroy() { this.client.disconnect(); }
  ping() { return this.client.ping(); }
  get(key: string) { return this.client.get(key); }
  async set(key: string, value: string, ttlSeconds: number) {
    await this.client.set(key, value, 'EX', ttlSeconds);
  }
}
