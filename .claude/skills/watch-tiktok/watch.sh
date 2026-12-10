#!/usr/bin/env bash
# Download a TikTok (or YouTube Short / Reel) and turn it into things Claude can read:
# info.txt (caption, creator, stats), transcript.txt (speech with timestamps), frames/sheetNN.jpg (picture grids).
# Usage: watch.sh <url> [out_dir]
set -euo pipefail
URL="${1:?usage: watch.sh <url> [out_dir]}"
OUT="${2:-$(mktemp -d)/tiktok}"
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$OUT/frames"

# Tools: ffmpeg is usually there; yt-dlp and faster-whisper may need installing in a fresh container.
command -v ffmpeg >/dev/null || { echo "ffmpeg missing: apt-get install -y ffmpeg" >&2; exit 1; }
command -v yt-dlp >/dev/null && python3 -c "import faster_whisper" 2>/dev/null \
  || pip install -q yt-dlp faster-whisper >/dev/null 2>&1 \
  || { echo "could not install yt-dlp / faster-whisper" >&2; exit 1; }

# Download into its own folder (untrusted files). Photo slideshows come down as images + audio.
( cd "$OUT" && yt-dlp -q --no-warnings --no-playlist -o 'media.%(ext)s' --write-info-json "$URL" ) || {
  echo "download failed (private, deleted or region-locked video?)" >&2; exit 2; }

python3 -I - "$OUT/media.info.json" > "$OUT/info.txt" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
keys = ["webpage_url", "uploader", "channel", "title", "description", "duration", "view_count",
        "like_count", "comment_count", "repost_count", "upload_date", "track", "artist"]
for k in keys:
    if d.get(k) not in (None, ""): print(f"{k}: {d[k]}")
PY

VID="$(ls "$OUT"/media.* | grep -vE '\.info\.json$|\.(jpg|jpeg|png|webp)$' | head -1 || true)"
if [ -n "$VID" ]; then
  DUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$VID" | cut -d. -f1)"; DUR="${DUR:-30}"
  # Audio -> raw 16 kHz mono, fed to whisper as numbers (avoids a PyAV version clash in faster-whisper).
  ffmpeg -v error -y -i "$VID" -vn -ac 1 -ar 16000 -f s16le "$OUT/audio.raw" 2>/dev/null \
    && python3 -I "$HERE/transcribe.py" "$OUT/audio.raw" > "$OUT/transcript.txt" 2>/dev/null \
    || echo "(no speech track)" > "$OUT/transcript.txt"
  # About 16 frames spread over the video, 8 per grid image, so 2 pictures cover the whole thing.
  STEP=$(( DUR / 16 )); [ "$STEP" -lt 1 ] && STEP=1
  ffmpeg -v error -y -i "$VID" -vf "fps=1/$STEP,scale=360:-1,drawtext=text='%{pts\:hms}':x=8:y=8:fontsize=22:fontcolor=white:box=1:boxcolor=black@0.6,tile=4x2" \
    "$OUT/frames/sheet%02d.jpg" 2>/dev/null \
    || ffmpeg -v error -y -i "$VID" -vf "fps=1/$STEP,scale=360:-1,tile=4x2" "$OUT/frames/sheet%02d.jpg"
  rm -f "$OUT/audio.raw"
else
  echo "(no video: photo post)" > "$OUT/transcript.txt"
  for f in "$OUT"/media.*; do case "$f" in *.jpg|*.jpeg|*.png|*.webp) cp "$f" "$OUT/frames/";; esac; done
fi

echo "OUT=$OUT"
echo "--- info ---"; cat "$OUT/info.txt"
echo "--- transcript ---"; cat "$OUT/transcript.txt"
echo "--- frames (open these with Read) ---"; ls "$OUT"/frames/*
