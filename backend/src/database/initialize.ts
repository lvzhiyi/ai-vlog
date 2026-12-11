import { readFile } from 'node:fs/promises';
import { existsSync } from 'node:fs';
import { DataSource } from 'typeorm';
import { databaseConfig } from '../config/database.config';
import { CharacterEntity } from './entities';
import { importSqlite } from './import-sqlite';

export async function initializeDatabase() {
  const db = await new DataSource(databaseConfig()).initialize();
  const runner = db.createQueryRunner();
  try {
    const [lock] = await runner.query("SELECT GET_LOCK(CONCAT(LEFT(DATABASE(), 40), '.aivlog.bootstrap'), 60) AS acquired");
    if (Number(lock.acquired) !== 1) throw new Error('Database bootstrap lock timed out');
    await db.runMigrations();
    const repository = runner.manager.getRepository(CharacterEntity);
    if (await repository.count() === 0) {
      const legacy = process.env.LEGACY_SQLITE_PATH;
      if (legacy && existsSync(legacy)) await importSqlite(legacy, runner);
      if (await repository.count() === 0) {
        const state = JSON.parse(await readFile(process.env.SAMPLE_STATE_PATH || '../schemas/sample_continuity_state.json', 'utf8'));
        await repository.insert({
          id: state.character_id, name: state.core_profile.name, city: state.core_profile.city,
          avatar_url: null, voice_id: state.core_profile.voice_anchor?.voice_id || 'Vivian',
          diary_version: 1, continuity_state_json: state,
        });
      }
    }
  } catch (error) {
    await runner.release();
    await db.destroy();
    throw error;
  }
  await runner.query("SELECT RELEASE_LOCK(CONCAT(LEFT(DATABASE(), 40), '.aivlog.bootstrap'))");
  await runner.release();
  return db;
}
