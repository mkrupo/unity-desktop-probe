#!/usr/bin/env bash
set -euo pipefail

if (( $# < 2 || $# > 3 )); then
    echo "Usage: bash tools/encode-frames.sh FRAME_DIRECTORY OUTPUT.mp4 [FRAME_RATE]" >&2
    exit 2
fi

frame_directory=$1
output=$2
frame_rate=${3:-15}

if [[ ! -f "$frame_directory/frame-0000.png" ]]; then
    echo "Expected the first frame at $frame_directory/frame-0000.png" >&2
    exit 1
fi

mkdir -p "$(dirname -- "$output")"
ffmpeg -hide_banner -loglevel error -n -framerate "$frame_rate" -start_number 0 \
    -i "$frame_directory/frame-%04d.png" -c:v libx264 -crf 20 -pix_fmt yuv420p \
    -movflags +faststart -an -f mp4 "$output"
