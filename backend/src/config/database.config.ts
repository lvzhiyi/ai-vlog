import type { DataSourceOptions } from 'typeorm';
import * as entities from '../database/entities';
import { InitialSchema1780000000000 } from '../database/migrations/1780000000000-initial-schema';
import { RenderJobType1780000000001 } from '../database/migrations/1780000000001-render-job-type';
import { RenderJobRequest1780000000002 } from '../database/migrations/1780000000002-render-job-request';
import { RenderQueueIndex1780000000003 } from '../database/migrations/1780000000003-render-queue-index';

import { RenderUsage1780000000004 } from '../database/migrations/1780000000004-render-usage';

export function databaseConfig(): DataSourceOptions {
  if (!process.env.MYSQL_PASSWORD) throw new Error('MYSQL_PASSWORD is required');
  return {
    type: 'mysql',
    connectorPackage: 'mysql2',
    host: process.env.MYSQL_HOST || '127.0.0.1',
    port: Number(process.env.MYSQL_PORT || 3306),
    username: process.env.MYSQL_USER || 'aivlog',
    password: process.env.MYSQL_PASSWORD,
    database: process.env.MYSQL_DATABASE || 'aivlog',
    charset: 'utf8mb4',
    timezone: 'Z',
    entities: Object.values(entities),
    migrations: [InitialSchema1780000000000, RenderJobType1780000000001, RenderJobRequest1780000000002, RenderQueueIndex1780000000003, RenderUsage1780000000004],
    migrationsTransactionMode: 'none',
    synchronize: false,
  };
}
