import assert from 'node:assert/strict';
import test from 'node:test';
import { randomUUID } from 'node:crypto';
import { reserve, settle, usage, recordCost } from '../dist/entry/render-usage.js';

test('daily reservation race, release, settlement and provider deduplication', {
  skip: process.env.TEST_QUEUE_DB !== '1',
}, async () => {
  assert.match(process.env.MYSQL_DATABASE || '', /_test$/);
  process.env.RENDER_DAILY_CREDITS = '1';
  process.env.RENDER_VIDEO_CREDITS = '1';
  const { initializeDatabase } = await import('../dist/database/initialize.js');
  const db = await initializeDatabase();
  const id = randomUUID();
  const [a,b,c] = [randomUUID(),randomUUID(),randomUUID()];
  const charge = job => db.transaction('READ COMMITTED', tx => reserve(tx,id,job,'render'));
  try {
    await db.query(`INSERT INTO characters (id,name,city,voice_id,diary_version,continuity_state_json)
      VALUES (?, 'quota', 'test', 'Vivian', 1, '{}')`, [id]);
    const results = await Promise.allSettled([charge(a),charge(b)]);
    assert.equal(results.filter(x=>x.status==='fulfilled').length,1);
    assert.equal(results.find(x=>x.status==='rejected').reason.getStatus(),429);
    assert.equal((await usage(db.manager,id)).reserved,1);
    const first = results[0].status==='fulfilled'?a:b;
    await settle(db.manager,first,'released');
    await charge(c);
    await settle(db.manager,c,'spent');
    await settle(db.manager,c,'released');
    assert.equal((await usage(db.manager,id)).spent,1);
    const event = {request_id:randomUUID().replaceAll('-',''),shot:'01',model:'test',status:'failed',cost:'0.125',currency:'usd'};
    await recordCost(db.manager,first,event);
    await recordCost(db.manager,c,event);
    const rows = await db.query('SELECT amount,currency FROM render_costs WHERE request_id=?',[event.request_id]);
    assert.equal(rows.length,1);
    assert.equal(Number(rows[0].amount),0.125);
    assert.equal(rows[0].currency,'USD');
  } finally {
    await db.query('DELETE FROM render_costs WHERE job_id IN (?,?,?)',[a,b,c]);
    await db.query('DELETE FROM render_usage WHERE character_id=?',[id]);
    await db.query('DELETE FROM characters WHERE id=?',[id]);
    await db.destroy();
  }
});
