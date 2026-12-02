#!/usr/bin/env bash
# Turns the PixelLab sound downloads (docs/art.md lists the ids) into the
# small MP3s the app bundles: leading silence trimmed so a tap sounds at
# once, each clip brought to the same peak, mono.
#
#   tool/audio/convert.sh <raw dir>
#
# The raw dir holds tap, card_flip, sheet, correct, wrong, near_miss,
# start_shift, pager and talk as .wav, and office_night.mp3.
set -euo pipefail
raw=$1
out="$(dirname "$0")/../../app/assets/audio"
mkdir -p "$out"
for name in tap card_flip sheet correct wrong near_miss start_shift pager talk; do
  peak=$(ffmpeg -hide_banner -i "$raw/$name.wav" -af volumedetect -f null - 2>&1 |
    sed -n 's/.*max_volume: \(-\{0,1\}[0-9.]*\) dB/\1/p')
  gain=$(awk -v p="$peak" 'BEGIN { printf "%.1f", -3 - p }')
  ffmpeg -hide_banner -loglevel error -y -i "$raw/$name.wav" \
    -af "silenceremove=start_periods=1:start_threshold=-45dB,volume=${gain}dB,afade=t=in:d=0.004,areverse,afade=t=in:d=0.03,areverse" \
    -ac 1 -ar 44100 -b:a 96k "$out/$name.mp3"
done
# The office music loops as a whole: a short fade at each end hides the seam.
ffmpeg -hide_banner -loglevel error -y -i "$raw/office_night.mp3" \
  -af "afade=t=in:d=0.5,areverse,afade=t=in:d=2.5,areverse" \
  -ac 2 -ar 44100 -b:a 112k "$out/office_night.mp3"
ls -la "$out"
