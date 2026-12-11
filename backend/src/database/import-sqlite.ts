import 'reflect-metadata';
import { createHash } from 'node:crypto';
import { DatabaseSync } from 'node:sqlite';
import { resolve } from 'node:path';
import { DataSource, QueryRunner } from 'typeorm';
import { databaseConfig } from '../config/database.config';
import { CharacterEntity, CharacterAssetJobEntity, DiaryEntryEntity, RenderJobEntity } from './entities';

const tables = [CharacterEntity, DiaryEntryEntity, RenderJobEntity, CharacterAssetJobEntity];

/** Read one consistent SQLite snapshot. Insert the entire snapshot or roll back. */
export async function importSqlite(source: string, runner: QueryRunner) {
  const sqlite = new DatabaseSync(source, { readOnly: true });
  try {
    sqlite.exec('BEGIN');
    const hash = createHash('sha256');
    const snapshots = tables.map(entity => {
      const { tableName, columns } = runner.connection.getMetadata(entity);
      const names = columns.map(column => column.databaseName)
        .filter(name => !(tableName === 'render_jobs' && name === 'job_type'));
      const rows = sqlite.prepare(`SELECT ${names.join(', ')} FROM ${tableName} ORDER BY id`).all();
      hash.update(JSON.stringify([tableName, rows]));
      return { tableName, names, rows };
    });
    const digest = hash.digest('hex');
    await runner.startTransaction();
    try {
      const done = await runner.query('SELECT digest FROM legacy_imports WHERE digest = ?', [digest]);
      if (!done.length) {
        for (const { tableName, names, rows } of snapshots) {
          const sql = `INSERT INTO ${tableName} (${names.join(', ')}) VALUES (${names.map(() => '?').join(', ')})`;
          for (const row of rows) {
            if (tableName === 'diary_entries' && row.storyboard_path) {
              row.storyboard_path = resolve(process.env.EXPORTS_DIR || 'data/exports', String(row.id), 'studio_storyboard.json');
            }
            await runner.query(sql, names.map(name => row[name]));
          }
        }
        await runner.query('INSERT INTO legacy_imports (digest) VALUES (?)', [digest]);
      }
      await runner.commitTransaction();
      return Object.fromEntries(snapshots.map(({ tableName, rows }) => [tableName, rows.length]));
    } catch (error) {
      await runner.rollbackTransaction();
      throw error;
    }
  } finally {
    sqlite.close();
  }
}

if (require.main === module) {
  const source = process.argv[2];
  if (!source) throw new Error('Usage: npm run db:import -- path/to/aivlog.db');
  (async () => {
    const db = await new DataSource(databaseConfig()).initialize();
    const runner = db.createQueryRunner();
    try {
      await db.runMigrations();
      console.log(await importSqlite(source, runner));
    } finally {
      await runner.release();
      await db.destroy();
    }
  })().catch(error => { console.error(error.message); process.exitCode = 1; });
}
