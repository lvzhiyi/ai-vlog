import { Column, Entity } from 'typeorm';
import { RecordEntity } from '../../database/record.entity';

@Entity('diary_entries')
export class DiaryEntryEntity extends RecordEntity {
  @Column({ type: 'varchar', length: 64 })
  character_id!: string;

  @Column({ type: 'int' })
  day_index!: number;

  @Column({ type: 'varchar', length: 32 })
  entry_date!: string;

  @Column({ type: 'varchar', length: 200 })
  title!: string;

  @Column({ type: 'text' })
  user_input!: string;

  @Column({ type: 'varchar', length: 32 })
  status!: string;

  @Column({ type: 'json' })
  shots_json!: Record<string, any>[];

  @Column({ type: 'json' })
  proposed_diff_json!: Record<string, any>;

  @Column({ type: 'json' })
  continuity_snapshot_json!: Record<string, any>;

  @Column({ type: 'json' })
  selected_outfit_ids_json!: string[];

  @Column({ type: 'varchar', length: 512, nullable: true })
  storyboard_path!: string | null;

  @Column({ type: 'varchar', length: 512, nullable: true })
  video_url!: string | null;

  @Column({ type: 'datetime', precision: 6, nullable: true })
  committed_at!: Date | null;
}
