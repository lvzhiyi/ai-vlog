import { MigrationInterface, QueryRunner } from 'typeorm';

export class RenderUsage1780000000004 implements MigrationInterface {
  async up(runner: QueryRunner) {
    await runner.query(`CREATE TABLE IF NOT EXISTS render_usage (
      job_id VARCHAR(64) PRIMARY KEY,
      character_id VARCHAR(64) NOT NULL,
      usage_day DATE NOT NULL,
      units INT UNSIGNED NOT NULL,
      state ENUM('reserved','spent','released') NOT NULL,
      INDEX usage_day_character (character_id, usage_day, state)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin`);
    await runner.query(`CREATE TABLE IF NOT EXISTS render_costs (
      request_id CHAR(32) PRIMARY KEY,
      job_id VARCHAR(64) NOT NULL,
      shot VARCHAR(16) NOT NULL,
      model VARCHAR(255) NOT NULL,
      outcome ENUM('succeeded','failed') NOT NULL,
      amount DECIMAL(20,8) NULL,
      currency CHAR(3) NULL,
      recorded_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
      INDEX costs_job (job_id), INDEX costs_date (recorded_at)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin`);
  }

  async down(runner: QueryRunner) {
    await runner.query('DROP TABLE render_costs');
    await runner.query('DROP TABLE render_usage');
  }
}
