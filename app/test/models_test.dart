import 'package:ai_vlog_app/data/character/models/character.dart';
import 'package:ai_vlog_app/data/diary_entry/models/diary_entry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CharacterDetail round-trips continuity_state fields', () {
    final detail = CharacterDetail.fromJson({
      'id': 'char_linxiaoxia_001',
      'name': '林小夏',
      'city': '上海',
      'avatar_url': null,
      'voice_id': 'voice_lxx_clone_v2',
      'diary_version': 2,
      'continuity_state': {
        'current_day_index': 12,
        'core_profile': {'occupation': '自由平面设计师'},
        'environment_state': {
          'current_date': '2026-11-30',
          'weather': '小雨转阴',
          'temperature_c': 11,
          'physical_mood': '有点疲惫',
        },
        'pets': [
          {
            'pet_id': 'pet_meiqiou',
            'name': '煤球',
            'species': 'cat',
            'recent_status': '冷战中',
          },
        ],
        'wardrobe_and_inventory': [
          {
            'item_id': 'cloth_knit_olive',
            'category': 'outerwear',
            'name': '橄榄绿粗针织开衫',
            'wear_count': 1,
            'last_worn_day': 11,
            'origin_note': '降温穿搭',
          },
        ],
        'episodic_memory': {
          'open_loops': [
            {
              'loop_id': 'loop_lamp_delivery',
              'title': '二手复古台灯快递',
              'status': 'active',
              'created_day': 10,
              'due_day_hint': 12,
              'context': '今天送到',
            },
          ],
        },
      },
    });

    expect(detail.currentDayIndex, 12);
    expect(detail.pets.single.name, '煤球');
    expect(detail.wardrobe.single.wearCount, 1);
    expect(detail.openLoops.single.title, '二手复古台灯快递');
    expect(CharacterDetail.fromJson(detail.toJson()).diaryVersion, 2);
  });

  test('DiaryEntry and RenderJob serialize and deserialize', () {
    final entry = DiaryEntry.fromJson({
      'id': 'entry_1',
      'character_id': 'char_1',
      'day_index': 12,
      'entry_date': '2026-11-30',
      'title': '忍住奶茶',
      'user_input': '今天忍住了',
      'status': 'draft',
      'shots': [
        {
          'shot_index': 1,
          'shot_type': 'selfie_talking',
          'duration_sec': 8,
          'camera_rig': 'handheld_front_cam',
          'scene_anchor_id': 'scene_desk_01',
          'ref_asset_ids': ['face_sheet'],
          'visual_generation_prompt': 'selfie prompt',
          'dialogue_with_tags': '[breath] 讲真',
          'tts_emotion': 'warm',
          'ambient_sfx': 'rain',
          'subtitle_text': '讲真',
        },
      ],
      'proposed_diff': {'new_day_summary': '忍住奶茶'},
      'selected_outfit_ids': ['cloth_knit_olive'],
      'storyboard_path': null,
      'video_url': null,
    });

    expect(entry.shots.single.durationSec, 8.0);
    expect(entry.diffSummary, '忍住奶茶');
    expect(DiaryEntry.fromJson(entry.toJson()).id, 'entry_1');

    final job = RenderJob.fromJson({
      'id': 'job_1',
      'entry_id': 'entry_1',
      'backend': 'mock',
      'status': 'completed',
      'progress': 100,
      'stage_message': '完成',
      'output_video_url': '/api/v1/entries/entry_1/preview.mp4',
      'error_message': null,
    });

    expect(job.isDone, isTrue);
    expect(RenderJob.fromJson(job.toJson()).progress, 100);
  });

  test('WardrobeItem ref_image_uri, VlogShot keyframe_url and MediaLibraryPage parse cleanly', () {
    final item = WardrobeItem.fromJson({
      'item_id': 'item_1',
      'category': 'top',
      'name': '米白针织衫',
      'visual_prompt_tag': 'cream knit',
      'ref_image_uri': '/api/v1/characters/c1/assets/wardrobe_item_1.png',
      'wear_count': 2,
    });
    expect(item.refImageUri, '/api/v1/characters/c1/assets/wardrobe_item_1.png');
    expect(item.visualPromptTag, 'cream knit');

    final entry = DiaryEntry.fromJson({
      'id': 'e1',
      'character_id': 'c1',
      'shots': [
        {'shot_index': 1, 'keyframe_url': '/api/v1/entries/e1/keyframes/1.png'},
      ],
    });
    expect(entry.coverImageUrl, '/api/v1/entries/e1/keyframes/1.png');

    final page = MediaLibraryPage.fromJson({
      'categories': [
        {'name': 'face', 'count': 12},
      ],
      'total': 12,
      'offset': 0,
      'limit': 18,
      'items': [
        {
          'id': 'face/001.png',
          'category': 'face',
          'name': '001',
          'thumb_url': '/api/v1/assets/character-refs/image?id=face%2F001.png&thumb=1',
          'image_url': '/api/v1/assets/character-refs/image?id=face%2F001.png',
          'season_fit': ['autumn'],
        },
      ],
    });
    expect(page.categories.single.count, 12);
    expect(page.items.single.seasonFit, ['autumn']);
  });
}
