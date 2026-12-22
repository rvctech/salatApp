"""Builds Salat's bundled alert sounds.

  assets/sounds/ping.wav          gentle two-note chime (A5 -> D6): Qibla
                                  alignment ping and the default reminder sound
  assets/sounds/chime.wav         three-note chime (E5 -> A5 -> E6): dhikr
                                  target reached
  assets/sounds/adhan_short.mp3   the opening takbir only ("Allahu akbar,
                                  Allahu akbar"), trimmed from the recording
  assets/sounds/adhan_full.mp3    the complete adhan (1 min 26 s)
  android/app/src/main/res/raw/   ping.wav, adhan_short.mp3, adhan_full.mp3
  ios/Runner/                     ping.wav, adhan_short.caf, adhan_full.caf
                                  (CAF/IMA4 for iOS notification sounds)

The ping and chime match the reference site's WebAudio tones: sine waves with a
fast attack and exponential decay, notes 0.28 s (ping) / 0.16 s (chime) apart.
The adhan recordings come from the reference site's adhan.mp3.

Usage:
  python tool/build_sounds.py [path-to-adhan.mp3]

Converting the adhan clips (short trim + CAF export) uses ffmpeg; if the
imageio_ffmpeg package is installed its bundled binary is used automatically.
"""

from __future__ import annotations

import math
import os
import shutil
import struct
import subprocess
import sys
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOUNDS = os.path.join(ROOT, "assets", "sounds")
RAW = os.path.join(ROOT, "android", "app", "src", "main", "res", "raw")
IOS_RUNNER = os.path.join(ROOT, "ios", "Runner")

SAMPLE_RATE = 44100

# Opening takbir of the adhan recording: the first two phrases sit at
# 0.6-5.3 s and 6.1-11.1 s, followed by a short pause before "Ash-hadu...".
SHORT_ADHAN_START = 0.55
SHORT_ADHAN_END = 11.6


def synth_chime(notes: list[float], spacing: float, decay: float, peak: float) -> bytes:
    """Sine notes with a 20 ms attack and exponential decay, mixed to 16-bit PCM."""
    total = spacing * (len(notes) - 1) + decay + 0.25
    frames = int(total * SAMPLE_RATE)
    buf = [0.0] * frames
    for i, freq in enumerate(notes):
        start = 0.05 + i * spacing
        start_i = int(start * SAMPLE_RATE)
        length = int((decay + 0.12) * SAMPLE_RATE)
        for n in range(length):
            idx = start_i + n
            if idx >= frames:
                break
            t = n / SAMPLE_RATE
            attack = min(1.0, t / 0.02)
            env = attack * math.exp(-t / (decay / 3.2))
            buf[idx] += peak * env * math.sin(2 * math.pi * freq * t)
    # Normalise gently to avoid clipping when notes overlap, and fade out the tail.
    peak_abs = max(1e-9, max(abs(v) for v in buf))
    scale = min(1.0, 0.9 / peak_abs)
    pcm = bytearray()
    for i, v in enumerate(buf):
        remaining = frames - i
        fade = min(1.0, remaining / (0.03 * SAMPLE_RATE))
        pcm += struct.pack("<h", int(max(-1.0, min(1.0, v * scale * fade)) * 32767))
    return bytes(pcm)


def write_wav(path: str, pcm: bytes):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SAMPLE_RATE)
        w.writeframes(pcm)


def find_ffmpeg() -> str | None:
    try:
        import imageio_ffmpeg  # type: ignore

        return imageio_ffmpeg.get_ffmpeg_exe()
    except Exception:
        return shutil.which("ffmpeg")


def run_ffmpeg(ffmpeg: str, args: list[str]):
    result = subprocess.run(
        [ffmpeg, "-y", "-hide_banner", "-loglevel", "error", *args],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    if result.returncode != 0:
        raise RuntimeError(f"ffmpeg failed: {result.stderr[-400:]}")


def build_adhan(source: str):
    os.makedirs(SOUNDS, exist_ok=True)
    os.makedirs(RAW, exist_ok=True)
    os.makedirs(IOS_RUNNER, exist_ok=True)

    full_mp3 = os.path.join(SOUNDS, "adhan_full.mp3")
    shutil.copyfile(source, full_mp3)
    shutil.copyfile(source, os.path.join(RAW, "adhan_full.mp3"))

    ffmpeg = find_ffmpeg()
    if not ffmpeg:
        print("ffmpeg not found: skipping adhan_short and iOS CAF conversions")
        return

    # Short adhan: opening takbir only, with a short faded tail.
    short_mp3 = os.path.join(SOUNDS, "adhan_short.mp3")
    run_ffmpeg(
        ffmpeg,
        [
            "-i", source,
            "-ss", str(SHORT_ADHAN_START),
            "-to", str(SHORT_ADHAN_END),
            "-af", "afade=t=out:st=10.9:d=0.6",
            "-ac", "1",
            "-ar", "44100",
            "-codec:a", "libmp3lame",
            "-b:a", "96k",
            short_mp3,
        ],
    )
    shutil.copyfile(short_mp3, os.path.join(RAW, "adhan_short.mp3"))

    # iOS local-notification sounds must be CAF/AIFF/WAV; IMA4 keeps them small.
    for name, src in (("adhan_full.caf", full_mp3), ("adhan_short.caf", short_mp3)):
        run_ffmpeg(
            ffmpeg,
            [
                "-i", src,
                "-ar", "22050",
                "-ac", "1",
                "-codec:a", "adpcm_ima_qt",
                os.path.join(IOS_RUNNER, name),
            ],
        )


def main():
    os.makedirs(SOUNDS, exist_ok=True)
    os.makedirs(RAW, exist_ok=True)
    os.makedirs(IOS_RUNNER, exist_ok=True)

    # Same note frequencies and timing as the reference site's tones.
    ping = synth_chime([880.0, 1174.66], spacing=0.28, decay=0.24, peak=0.42)
    chime = synth_chime([659.25, 880.0, 1318.51], spacing=0.16, decay=0.30, peak=0.42)
    write_wav(os.path.join(SOUNDS, "ping.wav"), ping)
    write_wav(os.path.join(SOUNDS, "chime.wav"), chime)
    write_wav(os.path.join(RAW, "ping.wav"), ping)
    write_wav(os.path.join(IOS_RUNNER, "ping.wav"), ping)

    if len(sys.argv) > 1 and os.path.exists(sys.argv[1]):
        build_adhan(sys.argv[1])

    for folder in (SOUNDS, RAW, IOS_RUNNER):
        for name in sorted(os.listdir(folder)):
            if name.lower().endswith((".wav", ".mp3", ".caf")):
                print(folder.replace(ROOT + os.sep, ""), name, os.path.getsize(os.path.join(folder, name)))


if __name__ == "__main__":
    main()
