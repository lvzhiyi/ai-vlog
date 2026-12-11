"""Mock keyframe image generation used by render and expression workers."""
import struct
import subprocess
import tempfile
import zlib
from pathlib import Path


def _fallback_solid_png_bytes(rgb: tuple[int, int, int]) -> bytes:
    """纯 Python 标准库生成 1x1 合法 PNG（当 ffmpeg 不可用时兜底）。"""
    r, g, b = rgb
    ihdr = struct.pack(">IIBBBBB", 1, 1, 8, 2, 0, 0, 0)
    raw = b"\x00" + bytes([r, g, b])
    idat = zlib.compress(raw)

    def chunk(tag: bytes, payload: bytes) -> bytes:
        crc = zlib.crc32(tag + payload) & 0xFFFFFFFF
        return struct.pack(">I", len(payload)) + tag + payload + struct.pack(">I", crc)

    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")


def _write_mock_keyframe_png(dst: Path, shot_index: int) -> None:
    palette = [
        ("0xD9E6F2", (217, 230, 242)),
        ("0xE2E8DF", (226, 232, 223)),
        ("0xEFE4D8", (239, 228, 216)),
        ("0xDCE4EC", (220, 228, 236)),
    ]
    hex_color, rgb = palette[(max(1, shot_index) - 1) % len(palette)]
    dst.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=dst.parent, prefix=".kf-") as tmp:
        staged = Path(tmp) / dst.name
        try:
            proc = subprocess.run(
                [
                    "ffmpeg",
                    "-nostdin",
                    "-v",
                    "error",
                    "-y",
                    "-f",
                    "lavfi",
                    "-i",
                    f"color=c={hex_color}:s=360x640:d=1",
                    "-frames:v",
                    "1",
                    str(staged),
                ],
                capture_output=True,
                check=False,
            )
            if proc.returncode == 0 and staged.is_file() and staged.stat().st_size > 0:
                staged.replace(dst)
                return
        except OSError:
            pass
        staged.write_bytes(_fallback_solid_png_bytes(rgb))
        staged.replace(dst)
