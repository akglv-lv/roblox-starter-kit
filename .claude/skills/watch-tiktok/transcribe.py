# Speech-to-text with timestamps. Input: raw 16 kHz mono 16-bit audio. Output: "[  12.3] words" lines.
import sys

import numpy as np
from faster_whisper import WhisperModel

audio = np.fromfile(sys.argv[1], dtype=np.int16).astype(np.float32) / 32768
model = WhisperModel("small", device="cpu", compute_type="int8")  # "small": good accuracy, ~20 s for a 1-minute clip
segments, info = model.transcribe(audio)
print(f"(language: {info.language})")
for s in segments:
    print(f"[{s.start:6.1f}] {s.text.strip()}")
