import { HttpException } from '@nestjs/common';
import type { EntityManager } from 'typeorm';

function units(name: string, fallback: number) {
  const raw = process.env[name] ?? String(fallback);
  if (!/^\d+$/.test(raw) || Number(raw) > 1_000_000_000) throw new Error('Invalid ' + name);
  return Number(raw);
}

export function pricing() {
  return {
    daily_limit: process.env.RENDER_DAILY_CREDITS ? units('RENDER_DAILY_CREDITS', 0) : null,
    render: units('RENDER_VIDEO_CREDITS', 1),
    keyframes: units('RENDER_KEYFRAME_CREDITS', 0),
  };
}

export async function usage(manager: EntityManager, character: string) {
  const rates = pricing();
  const [{ day }] = await manager.query("SELECT DATE_FORMAT(UTC_DATE(), '%Y-%m-%d') AS day");
  const [row] = await manager.query(`SELECT
    COALESCE(SUM(IF(state='spent', units, 0)),0) AS spent,
    COALESCE(SUM(IF(state='reserved', units, 0)),0) AS reserved
    FROM render_usage WHERE character_id=? AND usage_day=?`, [character, day]);
  const spent = Number(row.spent), reserved = Number(row.reserved);
  const remaining = rates.daily_limit === null ? null : Math.max(0, rates.daily_limit - spent - reserved);
  return { day, timezone: 'UTC', ...rates, spent, reserved, remaining };
}

export async function reserve(manager: EntityManager, character: string, job: string, kind: 'render' | 'keyframes') {
  await manager.query('SELECT id FROM characters WHERE id=? FOR UPDATE', [character]);
  const current = await usage(manager, character);
  const charge = current[kind];
  if (current.remaining !== null && charge > current.remaining) {
    throw new HttpException('该角色今日生成额度不足，请等待额度刷新', 429);
  }
  await manager.query("INSERT INTO render_usage (job_id,character_id,usage_day,units,state) VALUES (?,?,?,?,'reserved')",
    [job, character, current.day, charge]);
}

export async function settle(manager: EntityManager, job: string, state: 'spent' | 'released') {
  await manager.query("UPDATE render_usage SET state=? WHERE job_id=? AND state='reserved'", [state, job]);
}

export interface CostEvent {
  request_id: string; shot: string; model: string; status: 'succeeded' | 'failed';
  cost?: string | number | null; currency?: string | null;
}

export async function recordCost(manager: EntityManager, job: string, event: CostEvent) {
  if (!/^[a-f0-9]{32}$/.test(event.request_id) || !['succeeded', 'failed'].includes(event.status)) {
    throw new Error('Invalid render cost event');
  }
  const currency = String(event.currency ?? '').toUpperCase();
  const known = /^[A-Z]{3}$/.test(currency) && /^\d{1,12}(\.\d{1,8})?$/.test(String(event.cost));
  await manager.query(`INSERT INTO render_costs (request_id,job_id,shot,model,outcome,amount,currency)
    VALUES (?,?,?,?,?,?,?) ON DUPLICATE KEY UPDATE request_id=request_id`,
    [event.request_id, job, event.shot, event.model.slice(0, 255), event.status,
      known ? String(event.cost) : null, known ? currency : null]);
}
