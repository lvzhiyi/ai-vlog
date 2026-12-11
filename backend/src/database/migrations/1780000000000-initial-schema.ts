import { MigrationInterface, QueryRunner } from 'typeorm';

export class InitialSchema1780000000000 implements MigrationInterface {
  async up(runner: QueryRunner): Promise<void> {
    await runner.query(`CREATE TABLE IF NOT EXISTS characters (
      id VARCHAR(64) NOT NULL PRIMARY KEY,
      name VARCHAR(120) NOT NULL,
      city VARCHAR(120) NOT NULL,
      avatar_url VARCHAR(512) NULL,
      voice_id VARCHAR(120) NOT NULL,
      diary_version INT NOT NULL,
      continuity_state_json JSON NOT NULL,
      created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
      updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin`);
    await runner.query(`CREATE TABLE IF NOT EXISTS diary_entries (
      id VARCHAR(64) NOT NULL PRIMARY KEY,
      character_id VARCHAR(64) NOT NULL,
      day_index INT NOT NULL,
      entry_date VARCHAR(32) NOT NULL,
      title VARCHAR(200) NOT NULL,
      user_input TEXT NOT NULL,
      status VARCHAR(32) NOT NULL,
      shots_json JSON NOT NULL,
      proposed_diff_json JSON NOT NULL,
      continuity_snapshot_json JSON NOT NULL,
      selected_outfit_ids_json JSON NOT NULL,
      storyboard_path VARCHAR(512) NULL,
      video_url VARCHAR(512) NULL,
      committed_at DATETIME(6) NULL,
      created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
      updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
      FOREIGN KEY (character_id) REFERENCES characters (id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin`);
    await runner.query(`CREATE TABLE IF NOT EXISTS render_jobs (
      id VARCHAR(64) NOT NULL PRIMARY KEY,
      entry_id VARCHAR(64) NOT NULL,
      backend VARCHAR(32) NOT NULL,
      status VARCHAR(32) NOT NULL,
      progress INT NOT NULL,
      stage_message VARCHAR(255) NOT NULL,
      output_video_url VARCHAR(512) NULL,
      error_message TEXT NULL,
      created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
      updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
      FOREIGN KEY (entry_id) REFERENCES diary_entries (id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin`);
    await runner.query(`CREATE TABLE IF NOT EXISTS character_asset_jobs (
      id VARCHAR(64) NOT NULL PRIMARY KEY,
      character_id VARCHAR(64) NOT NULL,
      job_type VARCHAR(32) NOT NULL,
      target_keys_json JSON NOT NULL,
      backend VARCHAR(32) NOT NULL,
      status VARCHAR(32) NOT NULL,
      progress INT NOT NULL,
      stage_message VARCHAR(255) NOT NULL,
      result_json JSON NOT NULL,
      error_message TEXT NULL,
      created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
      updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
      FOREIGN KEY (character_id) REFERENCES characters (id) ON DELETE CASCADE
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin`);
    await runner.query('CREATE TABLE IF NOT EXISTS legacy_imports (digest CHAR(64) PRIMARY KEY, imported_at DATETIME DEFAULT CURRENT_TIMESTAMP) ENGINE=InnoDB');
  }

  async down(runner: QueryRunner): Promise<void> {
    for (const table of ['legacy_imports', 'character_asset_jobs', 'render_jobs', 'diary_entries', 'characters']) {
      await runner.query('DROP TABLE IF EXISTS ' + table);
    }
  }
}
