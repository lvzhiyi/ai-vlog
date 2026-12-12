import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { setTimeout as delay } from 'node:timers/promises';
import test from 'node:test';

const configuredUrl = process.env.TEST_API_URL;
const options = { skip: configuredUrl ? false : 'Set TEST_API_URL to an isolated mock deployment' };

// Accept either the origin or a versioned API base.
const api = new URL(configuredUrl || 'http://localhost');
if (api.pathname === '/') api.pathname = '/api/v1/';
if (!api.pathname.endsWith('/')) api.pathname += '/';

function request(path, method = 'GET', body, headers = {}) {
  return fetch(new URL(path, api), {
    method, signal: AbortSignal.timeout(30000),
    headers: body === undefined ? headers : { 'Content-Type': 'application/json', ...headers },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
}

async function json(path, status = 200, method = 'GET', body) {
  const response = await request(path, method, body);
  const text = await response.text();
  assert.equal(response.status, status, `${method} ${path}: ${text.slice(0, 1000)}`);
  return JSON.parse(text);
}

async function completedJob(entryPath, operation, body = { backend: 'mock' }) {
  const job = await json(`${entryPath}/${operation}`, 202, 'POST', body);
  const deadline = Date.now() + 120000;
  while (Date.now() < deadline) {
    const current = await json(`jobs/${job.id}`);
    assert.equal(current.entry_id, job.entry_id);
    assert.notEqual(current.status, 'failed', current.error_message);
    if (current.status === 'completed') {
      assert.equal(current.progress, 100);
      return current;
    }
    assert.ok(['queued', 'running'].includes(current.status));
    await delay(300);
  }
  assert.fail(`Timed out waiting for ${operation} job ${job.id}`);
}

test('Voice recommendations and a downloadable mock preview', options, async () => {
  const catalog = await json('voices?archetype=sunny_chatter');
  assert.equal(catalog.voices[0].recommended, true);
  assert.ok(catalog.voices[0].recommended_archetypes.includes('sunny_chatter'));
  const preview = await json('voices/preview', 200, 'POST', {
    provider: 'mock', voice_id: 'Vivian', emotion: 'happy', text: '讲真，今天终于收工啦',
  });
  assert.equal(preview.provider_used, 'mock');
  const wav = await request(preview.audio_url);
  assert.equal(wav.status, 200);
  assert.equal(Buffer.from(await wav.arrayBuffer()).toString('ascii', 0, 4), 'RIFF');
  await json('voices/preview', 422, 'POST', { emotion: 'invalid' });
});

test('Character profile, diary production and concurrent commit', options, async () => {
  const health = await json('health');
  assert.equal(health.director_mode, 'mock');
  assert.equal(health.render_backend, 'mock');
  const id = randomUUID();
  const character = await json('characters', 201, 'POST', {
    name: `陆野-${id.slice(0, 8)}`, city: '杭州', occupation: '独立摄影师',
    pet_name: '芝麻', weather: '晴', temperature_c: 21,
  });
  const charPath = `characters/${character.id}`;
  const day = character.continuity_state.current_day_index;
  assert.equal(day, 1);
  const profile = await json(`${charPath}/profile`, 200, 'PATCH', {
    bio: '每天早上五点揉面团的可颂主理人', voice_id: 'Nuan', voice_params: { speed: 0.94 },
  });
  assert.equal(profile.diary_version, character.diary_version + 1);
  const persisted = await json(charPath);
  assert.equal(persisted.voice_id, 'Nuan');
  assert.equal(persisted.continuity_state.core_profile.voice_anchor.params.speed, 0.94);
  const timeline = `${charPath}/entries`;
  assert.deepEqual(await json(timeline), []);
  const draft = await json(`${timeline}/draft`, 201, 'POST', {
    mode: 'manual', user_input: '今天忍住没点奶茶，台灯快递也到了。', target_duration_sec: 22,
  });
  const entry = `entries/${draft.id}`;
  assert.equal(draft.status, 'draft');
  assert.equal(draft.day_index, day);
  assert.equal(draft.shots.length, 3);
  assert.equal((await json(charPath)).diary_version, profile.diary_version);
  const sameDayDraft = await json(`${timeline}/draft`, 201, 'POST', {
    mode: 'manual', user_input: '午休时整理了书桌。', target_duration_sec: 22,
  });
  assert.equal(sameDayDraft.day_index, draft.day_index);
  await json(`${entry}/preview.mp4`, 404);
  draft.shots[0].dialogue_with_tags = '[breath] 今天终于忍住没点奶茶了。';
  await json(entry, 200, 'PUT', { title: '忍住奶茶但收到台灯', shots: draft.shots });
  const edited = await json(entry);
  assert.equal(edited.title, '忍住奶茶但收到台灯');
  assert.equal(edited.shots[0].dialogue_with_tags, draft.shots[0].dialogue_with_tags);

  await completedJob(entry, 'keyframes');
  const frames = await json(entry);
  assert.equal(frames.status, 'draft');
  const png = await request(frames.shots[0].keyframe_url);
  assert.equal(png.status, 200);
  assert.deepEqual(Buffer.from(await png.arrayBuffer()).subarray(0, 8), Buffer.from('89504e470d0a1a0a', 'hex'));

  const renderRequest = { backend: 'mock', request_id: randomUUID() };
  const render = await completedJob(entry, 'render', renderRequest);
  const repeatedRender = await json(`${entry}/render`, 202, 'POST', renderRequest);
  assert.equal(repeatedRender.id, render.id);
  const quota = await json(`${charPath}/quota`);
  assert.equal(quota.reserved, 0);
  assert.equal(quota.spent, quota.render + quota.keyframes);
  if (quota.remaining === 0 && quota.render > 0) {
    await json(`entries/${sameDayDraft.id}/render`, 429, 'POST', { backend: 'mock', request_id: randomUUID() });
    assert.equal((await json(`entries/${sameDayDraft.id}`)).status, 'draft');
  }
  assert.equal(repeatedRender.status, 'completed');
  await json(`${entry}/render`, 409, 'POST', { ...renderRequest, backend: 'ai_studio' });
  const video = render.output_video_url;
  assert.equal((await json(entry)).video_url, video);
  const full = await request(video);
  assert.equal(full.status, 200);
  const bytes = Buffer.from(await full.arrayBuffer());
  assert.equal(bytes.toString('ascii', 4, 8), 'ftyp');
  const head = await request(video, 'HEAD');
  assert.equal(head.status, 200);
  assert.equal(head.headers.get('accept-ranges'), 'bytes');
  assert.equal(Number(head.headers.get('content-length')), bytes.length);
  for (const [range, start, end] of [['0-15', 0, 16], ['-8', bytes.length - 8, bytes.length], ['12-', 12, bytes.length]]) {
    const res = await request(video, 'GET', undefined, { Range: `bytes=${range}` });
    assert.equal(res.status, 206);
    assert.equal(res.headers.get('content-range'), `bytes ${start}-${end - 1}/${bytes.length}`);
    assert.deepEqual(Buffer.from(await res.arrayBuffer()), bytes.subarray(start, end));
  }
  const unsatisfiable = await request(video, 'GET', undefined, { Range: `bytes=${bytes.length}-` });
  assert.equal(unsatisfiable.status, 416);
  await unsatisfiable.arrayBuffer();

  const commit = `${entry}/commit`;
  await json(commit, 409, 'POST', { expected_diary_version: profile.diary_version - 1 });
  const results = await Promise.all([1, 2].map(() =>
    request(commit, 'POST', { expected_diary_version: profile.diary_version })));
  assert.deepEqual(results.map(r => r.status).sort(), [200, 409]);
  for (const result of results) {
    const body = await result.json();
    if (result.status === 200) assert.equal(body.entry.status, 'committed');
  }
  const final = await json(charPath);
  assert.equal(final.diary_version, profile.diary_version + 1);
  assert.equal(final.continuity_state.current_day_index, day + 1);
  await json(entry, 409, 'PUT', { title: '不能再修改' });
  await json(`${entry}/keyframes`, 409, 'POST', {});
  await json(commit, 409, 'POST', {});
  await json(`entries/${sameDayDraft.id}/commit`, 409, 'POST', { expected_diary_version: final.diary_version });
  const entries = await json(timeline);
  assert.equal(entries.length, 2);
  assert.equal(entries.find(row => row.id === draft.id).status, 'committed');
  assert.equal(entries.find(row => row.id === sameDayDraft.id).status, 'draft');
  for (const missing of [`entries/${id}`, `jobs/${id}`, `characters/${id}`]) {
    const body = await json(missing, 404);
    assert.ok(body.detail);
  }
});
