"""Transcode VO OGG files to lean 32 kHz mono Vorbis (-q:a 2) for fast Web/Mobile loading.

Preserves exact -16.0 LUFS / -17.2 LUFS mastering and character timbre.
Uses atomic temp-file replacement across 4 worker threads.
"""
from __future__ import annotations

import concurrent.futures
import os
import subprocess
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent.parent


def _transcode(p: Path) -> tuple[int, int]:
    old_sz = p.stat().st_size
    tmp = p.with_suffix(".ogg.webtmp")
    try:
        subprocess.run(
            [
                "ffmpeg", "-y", "-v", "error", "-i", str(p),
                "-ar", "32000", "-ac", "1", "-c:a", "libvorbis", "-q:a", "2",
                "-f", "ogg", str(tmp),
            ],
            check=True,
        )
        new_sz = tmp.stat().st_size
        if new_sz < 512:
            raise RuntimeError(f"Tiny transcoded output: {p}")
        os.replace(tmp, p)
        return old_sz, new_sz
    finally:
        if tmp.exists():
            tmp.unlink()


def main() -> None:
    files = sorted(list((REPO_ROOT / "vo/th").glob("*.ogg")) + list((REPO_ROOT / "vo/en").glob("*.ogg")))
    print(f"Transcoding {len(files)} VO clips to 32 kHz mono Vorbis q2...", flush=True)
    before = 0
    after = 0
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as ex:
        for o, n in ex.map(_transcode, files):
            before += o
            after += n
    print(f"VO Web Optimization complete: {before/1048576:.2f} MB -> {after/1048576:.2f} MB (saved {(before-after)/1048576:.2f} MB, {100.0*(1-after/max(1,before)):.1f}%)")


if __name__ == "__main__":
    main()
