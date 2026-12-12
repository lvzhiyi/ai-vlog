import assert from 'node:assert/strict';
import test from 'node:test';
import { setTimeout as delay } from 'node:timers/promises';
import { RenderQueue } from '../dist/entry/render-queue.js';

test('reject invalid render concurrency before polling', () => {
  for (const invalid of [0, -1, 1.5, NaN, 7]) {
    assert.throws(() => new RenderQueue().start(invalid), /RENDER_CONCURRENCY/);
  }
});

test('competing consumers skip held entries and recover abandoned jobs', {
  skip: process.env.TEST_QUEUE_DB === '1' ? false : 'Requires a dedicated empty *_test database without live workers',
  timeout: 20000,
}, async () => {
  assert.match(process.env.MYSQL_DATABASE || '', /_test$/);
  const { initializeDatabase } = await import('../dist/database/initialize.js');
  const { CharacterEntity, DiaryEntryEntity, RenderJobEntity } = await import('../dist/database/entities.js');
  const db = await initializeDatabase();
  const entries = [];
  const queues = [];
  const seen = [];
  const gate = Promise.withResolvers();
  const owner = db.createQueryRunner();
  let locked = false;
  async function until(condition) {
    for (let i = 0; i < 200; i++) {
      if (await condition()) return;
      await delay(25);
    }
    assert.fail('Timed out waiting for render queue');
  }
  try {
    assert.equal(await db.manager.countBy(RenderJobEntity, [{status:'queued'}, {status:'running'}]), 0);
    const [character] = await db.manager.find(CharacterEntity, {take: 1});
    for (const status of ['running', 'queued', 'queued']) {
      const entry = await db.manager.save(db.manager.create(DiaryEntryEntity, {
        character_id: character.id, day_index: 1, entry_date: '2026-01-01', title: 'test',
        user_input: '', status: 'draft', shots_json: [], proposed_diff_json: {},
        continuity_snapshot_json: {}, selected_outfit_ids_json: [],
      }));
      entries.push(entry.id);
      await db.manager.save(db.manager.create(RenderJobEntity, {
        entry_id: entry.id, backend: 'mock', status, progress: 5, stage_message: 'test',
      }));
    }
    const lockKey = "SHA2(CONCAT(DATABASE(), ':render:', ?), 256)";
    await owner.query('SELECT GET_LOCK(' + lockKey + ', 0)', [entries[0]]);
    locked = true;
    const execute = async (manager, job) => {
      seen.push(job.entry_id);
      await gate.promise;
      await manager.update(RenderJobEntity, job.id, {status: 'completed'});
    };
    for (const concurrency of [1, 2]) {
      const queue = new RenderQueue(db, execute);
      queues.push(queue);
      queue.start(concurrency);
    }
    await until(() => seen.length >= 2);
    assert.deepEqual([...seen].sort(), entries.slice(1).sort());
    await owner.query('SELECT RELEASE_LOCK(' + lockKey + ')', [entries[0]]);
    locked = false;
    gate.resolve();
    await until(() => seen.length >= 3);
    await Promise.all(queues.map(q => q.stop()));
    assert.deepEqual([...seen].sort(), [...entries].sort());
  } finally {
    gate.resolve();
    await Promise.all(queues.map(q => q.stop()));
    if (locked) await owner.query('SELECT RELEASE_ALL_LOCKS()');
    await owner.release();
    for (const id of entries) await db.manager.delete(DiaryEntryEntity, id);
    await db.destroy();
  }
});
