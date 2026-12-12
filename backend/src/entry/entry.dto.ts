import { Type } from 'class-transformer';
import {
  IsArray, IsIn, IsInt, IsNumber, IsOptional, IsString, IsUUID,
  Max, Min, ValidateIf, ValidateNested, IsPositive,
} from 'class-validator';

export class DraftDto {
  @ValidateIf((_, v) => v !== undefined) @IsIn(['manual', 'auto'])
  mode: 'manual' | 'auto' = 'manual';

  @IsString() user_input = '';
  @IsArray() @IsString({ each: true }) selected_item_ids: string[] = [];
  @IsInt() @Min(10) @Max(60) target_duration_sec = 22;
  @IsOptional() @IsString() weather_override?: string;
  @IsOptional() @IsInt() temperature_override?: number;
}

export class ShotDto {
  @IsInt() @Min(1) shot_index!: number;
  @IsIn(['selfie_talking', 'pov_broll']) shot_type!: string;
  @IsNumber() @IsPositive() @Max(30) duration_sec!: number;
  @IsString() camera_rig = 'handheld_front_cam';
  @IsString() scene_anchor_id = 'scene_desk_01';
  @IsArray() @IsString({ each: true }) ref_asset_ids: string[] = [];
  @IsString() visual_generation_prompt!: string;
  @IsString() dialogue_with_tags!: string;
  @IsString() tts_emotion = 'warm';
  @IsString() ambient_sfx = 'room_tone_quiet_rain';
  @IsString() subtitle_text = '';
  @IsOptional() @IsString() keyframe_url: string | null = null;
}

export class UpdateEntryDto {
  @IsOptional() @IsString() title?: string;
  @IsOptional() @IsArray() @IsString({ each: true }) selected_outfit_ids?: string[];
  @IsOptional() @IsArray() @ValidateNested({ each: true }) @Type(() => ShotDto) shots?: ShotDto[];
}

export class RenderDto {
  @IsOptional() @IsIn(['mock', 'ai_studio']) backend?: string;
  @IsOptional() @IsUUID('4') request_id?: string;
}

export class CommitDto {
  @IsOptional() @IsInt() expected_diary_version?: number;
}
