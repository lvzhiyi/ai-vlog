import { randomUUID } from 'node:crypto';
import { NotFoundException } from '@nestjs/common';

// Continuity snapshots include extensible director-generated fields and older schema versions.
export type State = Record<string, any>;

export function applyProfile(state: State, patch: State) {
  const core = state.core_profile ??= {};
  const speech = core.speech_habits ??= {};
  const anchors = core.visual_anchors ??= {};
  const voice = core.voice_anchor ??= {};
  if (patch.age_display !== undefined) core.age_display = patch.age_display.trim() || core.age_display || '24岁';
  for (const key of ['gender', 'persona_archetype', 'personality_axes']) {
    if (patch[key] !== undefined) core[key] = patch[key];
  }
  for (const key of ['city', 'occupation']) {
    if (patch[key]?.trim()) core[key] = patch[key].trim();
  }
  if (patch.bio !== undefined) core.bio = patch.bio.trim();
  const trimmedList = (list: string[]) => list.map(value => value.trim()).filter(Boolean);
  if (patch.personality_traits) core.personality_traits = trimmedList(patch.personality_traits);
  if (patch.worldview_tags) core.worldview_tags = trimmedList(patch.worldview_tags);
  if (patch.catchphrases) speech.catchphrases = trimmedList(patch.catchphrases);
  if (patch.tone_style !== undefined) speech.tone_style = patch.tone_style.trim();
  if (patch.appearance_prompt_tag !== undefined) anchors.appearance_prompt_tag = patch.appearance_prompt_tag.trim();
  if (patch.voice_id?.trim()) voice.voice_id = patch.voice_id.trim();
  if (patch.voice_provider?.trim()) voice.provider = patch.voice_provider.trim();
  if (patch.voice_params) voice.params = patch.voice_params;
  if (patch.has_pet === false) {
    state.pets = [];
  } else if (patch.has_pet || patch.pet_name !== undefined || patch.pet_species !== undefined) {
    const pets = state.pets ??= [];
    const name = patch.pet_name?.trim();
    const species = patch.pet_species?.trim();
    if (pets.length === 0) pets.push(makePet(name || '麻薯', species || '银渐层'));
    else {
      if (name) pets[0].name = name;
      if (species) Object.assign(pets[0], { species, breed: species });
    }
  }
  state.last_updated_at = new Date().toISOString();
}

export function makePet(name: string, breed: string, species = breed) {
  return {
    pet_id: 'pet_01', name, species, breed,
    visual_prompt_tag: `一只粘人的${breed}，毛发柔顺，喜欢趴在主人桌面或脚边`,
    ref_image_uri: '', recent_status: `${name}今天状态不错，正懒洋洋地晒太阳`,
  };
}

export function sceneForUpload(state: State, id: string): State {
  const core = state.core_profile ??= {};
  const anchors = core.visual_anchors ??= {};
  const scenes: State[] = anchors.home_scenes ??= [];
  const scene = scenes.find(s => s.scene_id === id);
  if (scene) return scene;
  if (id !== 'room_main') throw new NotFoundException('常驻场景不存在');
  if (!scenes.length) scenes.push({
    scene_id: 'scene_desk_01', name: '常驻房间', visual_prompt_tag: 'cozy natural daylight apartment desk',
    ref_image_uri: '', ambient_sfx_default: 'room_tone_quiet_keyboard',
  });
  return scenes[0];
}

export function wardrobeItem(state: State, id: string): State {
  const item = (state.wardrobe_and_inventory ?? []).find((i: State) => i.item_id === id);
  if (!item) throw new NotFoundException('衣橱单品不存在');
  return item;
}

function loopStatus(value: unknown) {
  const status = String(value || '').toLowerCase().trim();
  if (status.startsWith('resolved') || ['done', 'completed', 'closed'].includes(status)) return 'resolved';
  if (status.startsWith('expired') || ['cancelled', 'dropped'].includes(status)) return 'expired';
  if (status.startsWith('active') || ['open', 'pending'].includes(status)) return 'active';
}

export function applyContinuity(state: State, patch: State) {
  const env = state.environment_state ??= {};
  for (const key of ['weather', 'temperature_c', 'physical_mood']) {
    if (patch[key] !== undefined) env[key] = patch[key];
  }
  const pets = new Map<string, string>();
  for (const update of patch.pet_status_updates ?? []) {
    if (update.pet_id && update.recent_status) pets.set(update.pet_id, update.recent_status);
  }
  for (const pet of state.pets ?? []) {
    if (pets.has(pet.pet_id)) pet.recent_status = pets.get(pet.pet_id);
  }
  if (patch.wardrobe_additions?.length) {
    const inventory: State[] = state.wardrobe_and_inventory ??= [];
    const ids = new Set(inventory.map(item => item.item_id));
    for (const item of patch.wardrobe_additions) {
      const id = item.item_id || 'item_' + randomUUID().slice(0, 6);
      if (ids.has(id)) continue;
      inventory.push({
        item_id: id, category: item.category ?? 'top', name: item.name ?? '新单品',
        season_fit: item.season_fit ?? ['all'], visual_prompt_tag: item.visual_prompt_tag ?? item.name ?? '新单品',
        ref_image_uri: item.ref_image_uri ?? '', wear_count: Number(item.wear_count ?? 0),
        last_worn_day: item.last_worn_day ?? null, acquired_day: Number(state.current_day_index ?? 1),
        origin_note: item.origin_note ?? '用户手动添置',
      });
      ids.add(id);
    }
  }
  const updates = new Map<string, State>();
  for (const update of patch.open_loops_updates ?? []) if (update.loop_id) updates.set(update.loop_id, update);
  for (const loop of state.episodic_memory?.open_loops ?? []) {
    const update = updates.get(loop.loop_id);
    if (!update) continue;
    const status = loopStatus(update.new_status || update.status);
    if (status) loop.status = status;
    if (update.note) loop.context = `${loop.context ?? ''} -> ${update.note}`.trim();
  }
}
