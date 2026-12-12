"""云端高表现力 TTS 统一路由与声线实时试听合成服务（支持火山引擎豆包 / Fish Audio / OpenAI 兼容 / Gemini / 离线 Mock + ffmpeg DSP）。"""
from __future__ import annotations

import base64
import hashlib
import io
import json
import math
import struct
import subprocess
import tempfile
import uuid
import wave
from pathlib import Path
from typing import Any

import httpx

from workers.config import Settings
from workers.services import storage
from workers.services.asset_library import resolve_character_asset_url_to_path

DEFAULT_VOICE_PARAMS: dict[str, Any] = {
    "speed": 1.0,
    "pitch_semitones": 0.0,
    "emotion_intensity": 0.65,
    "breathiness": 0.5,
    "room_reverb": 0.25,
    "clone_ready": False,
}

VOICE_CATALOG: list[dict[str, Any]] = [
    {
        "voice_id": "Vivian",
        "name": "Vivian · 松弛御姐",
        "gender": "female",
        "age_range": "24-28岁",
        "style_tags": ["松弛口语", "微带鼻音", "吐槽感"],
        "description": "像刚下班窝在沙发里发微信语音的真实女生声线，吐字慵懒自然。",
        "recommended_archetypes": ["relaxed_sarcastic", "gentle_healer"],
        "base_pitch_hz": 212.0,
        "default_params": {"speed": 0.98, "pitch_semitones": 0.0, "emotion_intensity": 0.68, "breathiness": 0.55, "room_reverb": 0.28},
        "cloud_voice_map": {"volcengine": "zh_female_vv_uranus_bigtts", "fish_audio": "vivian_relaxed_zh", "openai_compat": "nova", "gemini": "Aoede"},
    },
    {
        "voice_id": "Lin",
        "name": "Lin · 元气邻家",
        "gender": "female",
        "age_range": "20-24岁",
        "style_tags": ["清亮元气", "笑场感", "轻快"],
        "description": "语调带笑意、尾音微扬，非常适合碎碎念安利与日常打卡。",
        "recommended_archetypes": ["sunny_chatter", "overthink_soft"],
        "base_pitch_hz": 246.0,
        "default_params": {"speed": 1.06, "pitch_semitones": 0.5, "emotion_intensity": 0.78, "breathiness": 0.45, "room_reverb": 0.20},
        "cloud_voice_map": {"volcengine": "zh_female_shuangkuaisisi_moon_bigtts", "fish_audio": "lin_sunny_zh", "openai_compat": "shimmer", "gemini": "Leda"},
    },
    {
        "voice_id": "Su",
        "name": "Su · 清冷知性",
        "gender": "female",
        "age_range": "25-30岁",
        "style_tags": ["克制冷幽默", "质感中音", "干脆"],
        "description": "偏冷静克制的中低女声，念冷笑话和深夜独白极有电影感。",
        "recommended_archetypes": ["cool_deadpan", "relaxed_sarcastic"],
        "base_pitch_hz": 188.0,
        "default_params": {"speed": 0.94, "pitch_semitones": -0.5, "emotion_intensity": 0.48, "breathiness": 0.35, "room_reverb": 0.30},
        "cloud_voice_map": {"volcengine": "zh_female_gaolengyujie_moon_bigtts", "fish_audio": "su_cool_zh", "openai_compat": "alloy", "gemini": "Kore"},
    },
    {
        "voice_id": "Nuan",
        "name": "Nuan · 温柔气泡",
        "gender": "female",
        "age_range": "22-27岁",
        "style_tags": ["深夜电台", "贴耳气声", "治愈"],
        "description": "气声丰沛温润，像睡前靠近手机麦克风的轻声安慰。",
        "recommended_archetypes": ["gentle_healer", "overthink_soft", "sunny_chatter"],
        "base_pitch_hz": 224.0,
        "default_params": {"speed": 0.92, "pitch_semitones": 0.0, "emotion_intensity": 0.62, "breathiness": 0.72, "room_reverb": 0.34},
        "cloud_voice_map": {"volcengine": "zh_female_wanwanxiaohe_moon_bigtts", "fish_audio": "nuan_whisper_zh", "openai_compat": "sage", "gemini": "Zephyr"},
    },
    {
        "voice_id": "Mo",
        "name": "Mo · 酷飒中性",
        "gender": "non_binary",
        "age_range": "23-28岁",
        "style_tags": ["中性沙哑", "干练", "独特辨识度"],
        "description": "带轻微颗粒感的少年感中性声线，不媚俗、很有态度。",
        "recommended_archetypes": ["cool_deadpan", "relaxed_sarcastic"],
        "base_pitch_hz": 168.0,
        "default_params": {"speed": 1.0, "pitch_semitones": 0.0, "emotion_intensity": 0.58, "breathiness": 0.42, "room_reverb": 0.24},
        "cloud_voice_map": {"volcengine": "zh_female_qingxinnvsheng_mars_bigtts", "fish_audio": "mo_neutral_zh", "openai_compat": "verse", "gemini": "Puck"},
    },
    {
        "voice_id": "Kai",
        "name": "Kai · 阳光少年",
        "gender": "male",
        "age_range": "21-25岁",
        "style_tags": ["清爽男声", "有冲劲", "朋友感"],
        "description": "明亮干净的年轻男声，节奏利落，很有线下见面的亲近感。",
        "recommended_archetypes": ["sunny_chatter", "relaxed_sarcastic"],
        "base_pitch_hz": 146.0,
        "default_params": {"speed": 1.04, "pitch_semitones": 0.0, "emotion_intensity": 0.75, "breathiness": 0.40, "room_reverb": 0.20},
        "cloud_voice_map": {"volcengine": "zh_male_yangguangqingnian_moon_bigtts", "fish_audio": "kai_bright_zh", "openai_compat": "echo", "gemini": "Fenrir"},
    },
    {
        "voice_id": "Chen",
        "name": "Chen · 低沉磁性",
        "gender": "male",
        "age_range": "27-33岁",
        "style_tags": ["低音炮", "慢节奏", "稳重治愈"],
        "description": "胸腔共鸣厚实温暖，适合深夜复盘、咖啡店独白与温柔陪伴。",
        "recommended_archetypes": ["cool_deadpan", "gentle_healer"],
        "base_pitch_hz": 116.0,
        "default_params": {"speed": 0.93, "pitch_semitones": -0.5, "emotion_intensity": 0.55, "breathiness": 0.38, "room_reverb": 0.32},
        "cloud_voice_map": {"volcengine": "zh_male_chenwen_moon_bigtts", "fish_audio": "chen_deep_zh", "openai_compat": "onyx", "gemini": "Charon"},
    },
    {
        "voice_id": "Jie",
        "name": "Jie · 慵懒青年",
        "gender": "male",
        "age_range": "23-28岁",
        "style_tags": ["微倦生活感", "自嘲吐槽", "真实"],
        "description": "带点熬夜微倦但很有趣的青年男声，说“算了先这样吧”特别对味。",
        "recommended_archetypes": ["relaxed_sarcastic", "overthink_soft"],
        "base_pitch_hz": 132.0,
        "default_params": {"speed": 0.97, "pitch_semitones": 0.0, "emotion_intensity": 0.65, "breathiness": 0.50, "room_reverb": 0.26},
        "cloud_voice_map": {"volcengine": "zh_male_dayi_uranus_bigtts", "fish_audio": "jie_lazy_zh", "openai_compat": "fable", "gemini": "Orus"},
    },
]

_VOICE_BY_ID: dict[str, dict[str, Any]] = {v["voice_id"]: v for v in VOICE_CATALOG}


def normalize_voice_params(raw: dict[str, Any] | None) -> dict[str, Any]:
    merged = dict(DEFAULT_VOICE_PARAMS)
    if not isinstance(raw, dict):
        return merged

    def _clamp(val: Any, lo: float, hi: float, default: float) -> float:
        try:
            return round(max(lo, min(hi, float(val))), 3)
        except (TypeError, ValueError):
            return default

    merged["speed"] = _clamp(raw.get("speed"), 0.75, 1.35, 1.0)
    merged["pitch_semitones"] = _clamp(raw.get("pitch_semitones"), -4.0, 4.0, 0.0)
    merged["emotion_intensity"] = _clamp(raw.get("emotion_intensity"), 0.0, 1.0, 0.65)
    merged["breathiness"] = _clamp(raw.get("breathiness"), 0.0, 1.0, 0.5)
    merged["room_reverb"] = _clamp(raw.get("room_reverb"), 0.0, 0.8, 0.25)
    if "clone_ready" in raw:
        merged["clone_ready"] = bool(raw.get("clone_ready"))
    return merged


def get_voice_item(voice_id: str | None) -> dict[str, Any]:
    if voice_id and voice_id in _VOICE_BY_ID:
        return _VOICE_BY_ID[voice_id]
    return VOICE_CATALOG[0]


def list_voice_catalog(archetype_id: str | None = None) -> list[dict[str, Any]]:
    """返回音色目录；当传入性格原型时，将匹配音色排到前面并标明 recommended。"""
    items: list[dict[str, Any]] = []
    for raw in VOICE_CATALOG:
        item = dict(raw)
        item["recommended"] = bool(
            archetype_id and archetype_id in raw.get("recommended_archetypes", [])
        )
        items.append(item)
    if archetype_id:
        items.sort(key=lambda x: (0 if x["recommended"] else 1))
    return items


def _emotion_style_instruction(emotion: str, intensity: float) -> str:
    tone = {
        "happy": "开心轻快、带一点自然笑意",
        "annoyed": "无奈吐槽、略带夸张停顿",
        "sad": "低声疲惫、有点委屈地倾诉",
        "warm": "温柔治愈、靠近麦克风轻声说",
    }.get(emotion, "自然松弛、像日常对手机说话")
    level = "表现力充沛" if intensity >= 0.72 else ("克制平缓" if intensity <= 0.35 else "自然适中")
    return f"口语风格：{tone}；情绪起伏：{level}"


def _synthesize_mock_wav(
    *,
    text: str,
    voice_item: dict[str, Any],
    emotion: str,
    params: dict[str, Any],
) -> bytes:
    """纯 Python 合成清晰可读的韵律试音 WAV（离线即可区分音色、语速、音高与情绪）。"""
    sample_rate = 24000
    speed = float(params.get("speed", 1.0))
    semitones = float(params.get("pitch_semitones", 0.0))
    intensity = float(params.get("emotion_intensity", 0.65))
    breathiness = float(params.get("breathiness", 0.5))

    base_hz = float(voice_item.get("base_pitch_hz", 190.0)) * (2.0 ** (semitones / 12.0))
    emotion_shift = {"happy": 1.09, "annoyed": 1.03, "sad": 0.91, "warm": 0.97}.get(emotion, 1.0)
    base_hz *= emotion_shift

    syllables = max(6, min(28, len(text.strip()) or 10))
    syllable_dur = max(0.11, min(0.24, 0.17 / max(0.75, speed)))
    gap_dur = 0.035

    frames = bytearray()
    seed = int(hashlib.sha256(f"{voice_item['voice_id']}:{text}".encode("utf-8")).hexdigest()[:8], 16)

    for idx in range(syllables):
        contour = math.sin((idx / max(1, syllables - 1)) * math.pi)
        vibrato = 1.0 + (0.045 * intensity) * math.sin(idx * 1.7 + (seed % 7))
        if emotion == "happy":
            pitch = base_hz * (0.96 + 0.14 * contour) * vibrato
        elif emotion == "annoyed":
            pitch = base_hz * (1.06 - 0.12 * (idx % 2) + 0.05 * contour)
        elif emotion == "sad":
            pitch = base_hz * (1.02 - 0.13 * (idx / max(1, syllables)))
        else:
            pitch = base_hz * (0.97 + 0.06 * contour) * vibrato

        n_samples = int(sample_rate * syllable_dur)
        for n in range(n_samples):
            t = n / sample_rate
            env = math.sin(math.pi * n / max(1, n_samples - 1)) ** 0.7
            wave_val = (
                0.56 * math.sin(2.0 * math.pi * pitch * t)
                + 0.24 * math.sin(2.0 * math.pi * (pitch * 2.0) * t)
                + 0.10 * math.sin(2.0 * math.pi * (pitch * 3.0) * t)
            )
            if breathiness > 0.2:
                pseudo_noise = (((n * 1103515245 + idx * 12345) >> 16) & 0xFF) / 128.0 - 1.0
                wave_val += pseudo_noise * 0.035 * breathiness
            sample_i16 = max(-32767, min(32767, int(wave_val * env * 13000)))
            frames.extend(struct.pack("<h", sample_i16))

        gap_samples = int(sample_rate * gap_dur)
        frames.extend(b"\x00\x00" * gap_samples)

    buf = io.BytesIO()
    with wave.open(buf, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        wf.writeframes(bytes(frames))
    return buf.getvalue()


def _pcm_to_wav(pcm_bytes: bytes, sample_rate: int = 24000, channels: int = 1) -> bytes:
    buf = io.BytesIO()
    with wave.open(buf, "wb") as wf:
        wf.setnchannels(channels)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        wf.writeframes(pcm_bytes)
    return buf.getvalue()


def _apply_voice_dsp(raw_audio: bytes, input_ext: str, params: dict[str, Any]) -> bytes:
    """使用 ffmpeg 对合成音频执行统一 WAV 封装、音高微调与轻度房间混响。"""
    speed = float(params.get("speed", 1.0))
    semitones = float(params.get("pitch_semitones", 0.0))
    reverb = float(params.get("room_reverb", 0.25))

    need_dsp = (
        input_ext != ".wav"
        or abs(speed - 1.0) > 0.02
        or abs(semitones) > 0.1
        or reverb > 0.12
    )
    if not need_dsp:
        return raw_audio

    filters: list[str] = []
    sr = 24000
    pitch_ratio = 2.0 ** (semitones / 12.0)
    if abs(semitones) > 0.1:
        filters.append(f"asetrate={int(round(sr * pitch_ratio))}")
        filters.append(f"aresample={sr}")
        tempo_comp = max(0.5, min(2.0, speed / pitch_ratio))
        filters.append(f"atempo={tempo_comp:.3f}")
    elif abs(speed - 1.0) > 0.02:
        filters.append(f"atempo={max(0.5, min(2.0, speed)):.3f}")

    if reverb > 0.12:
        decay = min(0.45, round(0.15 + reverb * 0.3, 2))
        filters.append(f"aecho=0.8:0.7:28:{decay}")

    with tempfile.TemporaryDirectory(prefix=".tts-dsp-") as tmp:
        src = Path(tmp) / f"in{input_ext}"
        dst = Path(tmp) / "out.wav"
        src.write_bytes(raw_audio)
        cmd = ["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", str(src), "-ar", str(sr), "-ac", "1"]
        if filters:
            cmd.extend(["-af", ",".join(filters)])
        cmd.append(str(dst))
        try:
            proc = subprocess.run(cmd, capture_output=True, check=False)
            if proc.returncode == 0 and dst.is_file() and dst.stat().st_size > 44:
                return dst.read_bytes()
        except OSError:
            pass
    return raw_audio


def _wav_duration_sec(wav_bytes: bytes) -> float:
    try:
        with wave.open(io.BytesIO(wav_bytes), "rb") as wf:
            frames = wf.getnframes()
            rate = wf.getframerate() or 24000
            return round(frames / float(rate), 2)
    except Exception:
        return 2.0


class TTSService:
    """可插拔云端 TTS 合成器（支持 Fish Audio / OpenAI 兼容 / Gemini / Mock）。"""

    def __init__(self, settings: Settings) -> None:
        self.settings = settings

    def status_summary(self) -> dict[str, Any]:
        configured = self.settings.tts_provider == "mock" or bool(self.settings.tts_api_key.strip())
        return {
            "provider": self.settings.tts_provider,
            "cloud_configured": bool(self.settings.tts_api_key.strip())
            and self.settings.tts_provider != "mock",
            "fallback_enabled": self.settings.tts_fallback_to_mock,
            "ready": configured or self.settings.tts_fallback_to_mock,
        }

    def synthesize_preview(
        self,
        *,
        text: str,
        voice_id: str,
        emotion: str = "neutral",
        params: dict[str, Any] | None = None,
        provider_override: str | None = None,
        ref_audio_uri: str | None = None,
    ) -> dict[str, Any]:
        clean_text = (text or "").strip() or "怎么说呢，今天天气还行，对着镜头跟你打个招呼。"
        voice_item = get_voice_item(voice_id)
        norm_params = normalize_voice_params(params)
        target_provider = (provider_override or self.settings.tts_provider or "mock").strip().lower()
        if target_provider not in {"mock", "volcengine", "fish_audio", "openai_compat", "gemini"}:
            target_provider = "mock"

        ref_path = resolve_character_asset_url_to_path(self.settings.assets_dir, ref_audio_uri)
        ref_sig = storage.checksum(ref_path) if ref_path else ""

        cache_payload = json.dumps(
            {
                "text": clean_text,
                "voice_id": voice_item["voice_id"],
                "emotion": emotion,
                "params": norm_params,
                "provider": target_provider,
                "cache_version": 2,
                "ref": ref_sig,
            },
            sort_keys=True,
            ensure_ascii=False,
        )
        cache_key = hashlib.sha256(cache_payload.encode("utf-8")).hexdigest()[:16]
        previews_dir = self.settings.assets_dir / "voice_previews"
        previews_dir.mkdir(parents=True, exist_ok=True)
        out_file = previews_dir / f"vp_{cache_key}.wav"

        provider_used = target_provider
        fallback_used = False
        if not storage.fetch("assets", self.settings.assets_dir, out_file):
            audio_bytes: bytes | None = None
            audio_ext = ".wav"
            if target_provider != "mock":
                try:
                    audio_bytes, audio_ext = self._call_cloud_provider(
                        provider=target_provider,
                        text=clean_text,
                        voice_item=voice_item,
                        emotion=emotion,
                        params=norm_params,
                        ref_path=ref_path,
                    )
                except Exception:
                    if not self.settings.tts_fallback_to_mock:
                        raise
                    fallback_used = True
                    provider_used = "mock"

            if audio_bytes is None:
                audio_bytes = _synthesize_mock_wav(
                    text=clean_text,
                    voice_item=voice_item,
                    emotion=emotion,
                    params=norm_params,
                )
                audio_ext = ".wav"
                if target_provider != "mock":
                    fallback_used = True
                    provider_used = "mock"
            else:
                dsp_params = (
                    {**norm_params, "speed": 1.0}
                    if provider_used in {"volcengine", "fish_audio", "openai_compat"}
                    else norm_params
                )
                audio_bytes = _apply_voice_dsp(audio_bytes, audio_ext, dsp_params)

            if provider_used == "mock" and (
                abs(norm_params["room_reverb"]) > 0.12
            ):
                audio_bytes = _apply_voice_dsp(audio_bytes, ".wav", {**norm_params, "speed": 1.0, "pitch_semitones": 0.0})

            # A fallback must never populate the cache of a successful cloud request.
            if fallback_used:
                out_file = previews_dir / f"vp_{cache_key}_fallback.wav"
            with tempfile.TemporaryDirectory(dir=previews_dir, prefix=".vp-") as tmp:
                staged = Path(tmp) / out_file.name
                staged.write_bytes(audio_bytes)
                staged.replace(out_file)
            storage.publish("assets", self.settings.assets_dir, out_file)

        wav_bytes = out_file.read_bytes()
        return {
            "audio_url": f"{self.settings.api_v1_prefix}/voices/previews/{out_file.name}",
            "duration_sec": _wav_duration_sec(wav_bytes),
            "provider_used": provider_used,
            "fallback_used": fallback_used,
            "voice_id": voice_item["voice_id"],
            "emotion": emotion,
            "params": norm_params,
        }

    def _call_cloud_provider(
        self,
        *,
        provider: str,
        text: str,
        voice_item: dict[str, Any],
        emotion: str,
        params: dict[str, Any],
        ref_path: Path | None,
    ) -> tuple[bytes, str]:
        api_key = self.settings.tts_api_key.strip()
        if not api_key:
            raise RuntimeError("未配置云端 TTS_API_KEY")

        base = self.settings.tts_api_base_url.rstrip("/")
        cloud_voice = voice_item["cloud_voice_map"].get(provider) or voice_item["voice_id"]
        style_hint = _emotion_style_instruction(emotion, float(params.get("emotion_intensity", 0.65)))
        timeout = self.settings.tts_timeout_sec

        with httpx.Client(timeout=timeout) as client:
            if provider == "volcengine":
                volc_base = (
                    "https://openspeech.bytedance.com/api/v3"
                    if "fish.audio" in base
                    else base
                )
                headers: dict[str, str] = {
                    "Content-Type": "application/json",
                    "X-Api-Resource-Id": self.settings.volc_resource_id.strip() or "seed-tts-2.0",
                    "X-Api-Request-Id": str(uuid.uuid4()),
                }
                if self.settings.volc_app_id.strip():
                    headers["X-Api-App-Id"] = self.settings.volc_app_id.strip()
                    headers["X-Api-Access-Key"] = api_key
                else:
                    headers["X-Api-Key"] = api_key

                speech_rate = max(-50, min(100, int(round((float(params.get("speed", 1.0)) - 1.0) * 100))))
                resp = client.post(
                    f"{volc_base}/tts/unidirectional",
                    json={
                        "user": {"uid": "ai_vlog_user"},
                        "req_params": {
                            "text": text,
                            "speaker": cloud_voice,
                            "audio_params": {
                                "format": "mp3",
                                "sample_rate": 24000,
                                "speech_rate": speech_rate,
                            },
                        },
                    },
                    headers=headers,
                )
                resp.raise_for_status()
                raw_text = getattr(resp, "text", None)
                if raw_text is None:
                    raw_text = bytes(getattr(resp, "content", b"")).decode("utf-8")
                audio_buf = bytearray()
                for line in raw_text.splitlines():
                    line = line.strip()
                    if not line:
                        continue
                    chunk = json.loads(line)
                    code = chunk.get("code", 0)
                    if code not in (0, 20000000, None):
                        raise RuntimeError(f"火山引擎 TTS 错误 ({code}): {chunk.get('message', '')}")
                    if chunk.get("data"):
                        audio_buf.extend(base64.b64decode(chunk["data"]))
                if not audio_buf:
                    raise RuntimeError("火山引擎 TTS 未返回音频数据")
                return bytes(audio_buf), ".mp3"

            if provider == "fish_audio":
                body: dict[str, Any] = {
                    "text": text,
                    "format": "wav",
                    "prosody": {"speed": float(params.get("speed", 1.0))},
                }
                if ref_path is not None and ref_path.is_file():
                    body["references"] = [
                        {
                            "audio": base64.b64encode(ref_path.read_bytes()).decode("ascii"),
                            "text": style_hint,
                        }
                    ]
                else:
                    body["reference_id"] = cloud_voice
                resp = client.post(
                    f"{base}/tts",
                    json=body,
                    headers={"Authorization": f"Bearer {api_key}", "model": self.settings.tts_model},
                )
                resp.raise_for_status()
                return resp.content, ".wav"

            if provider == "openai_compat":
                resp = client.post(
                    f"{base}/audio/speech",
                    json={
                        "model": self.settings.tts_model or "gpt-4o-mini-tts",
                        "input": text,
                        "voice": cloud_voice,
                        "speed": float(params.get("speed", 1.0)),
                        "response_format": "wav",
                        "instructions": style_hint,
                    },
                    headers={"Authorization": f"Bearer {api_key}"},
                )
                resp.raise_for_status()
                return resp.content, ".wav"

            if provider == "gemini":
                model = self.settings.tts_model or "gemini-2.5-flash-preview-tts"
                endpoint = f"{base}/models/{model}:generateContent"
                resp = client.post(
                    endpoint,
                    params={"key": api_key},
                    json={
                        "contents": [{"parts": [{"text": f"({style_hint}) {text}"}]}],
                        "generationConfig": {
                            "responseModalities": ["AUDIO"],
                            "speechConfig": {
                                "voiceConfig": {
                                    "prebuiltVoiceConfig": {"voiceName": cloud_voice}
                                }
                            },
                        },
                    },
                )
                resp.raise_for_status()
                data = resp.json()
                parts = data["candidates"][0]["content"]["parts"]
                inline = next((p["inlineData"] for p in parts if "inlineData" in p), None)
                if not inline:
                    raise RuntimeError("Gemini TTS 未返回音频数据")
                raw = base64.b64decode(inline["data"])
                mime = str(inline.get("mimeType") or "").lower()
                if "wav" in mime:
                    return raw, ".wav"
                return _pcm_to_wav(raw, sample_rate=24000, channels=1), ".wav"

        raise RuntimeError(f"不支持的云端 TTS 提供商：{provider}")
