#!/usr/bin/env bash
# Linux port of export.ps1: platform-specific FFmpeg encoding for rendered shorts.
# Usage: bash export.sh INPUT_DIR [youtube|tiktok|instagram|all] [OUTPUT_DIR]
set -euo pipefail
IN="${1:?input dir}"; PLAT="${2:-all}"; OUT="${3:-./shorts}"
mkdir -p "$OUT"
COMMON=(-af "loudnorm=I=-14:TP=-1:LRA=11" -pix_fmt yuv420p -movflags +faststart)
args_for() {
  case "$1" in
    youtube)   echo "-c:v libx264 -preset slow -b:v 12M -maxrate 14M -bufsize 24M -profile:v high -level 4.2 -c:a aac -b:a 192k -ar 48000" ;;
    tiktok)    echo "-c:v libx264 -preset slow -crf 18 -maxrate 10M -bufsize 20M -c:a aac -b:a 128k -ar 44100" ;;
    instagram) echo "-c:v libx264 -preset slow -b:v 4500k -maxrate 5000k -bufsize 10M -profile:v high -level 4.2 -c:a aac -b:a 128k -ar 44100" ;;
    *) echo "Unknown platform: $1" >&2; return 1 ;;
  esac
}
declare -A SUF=([youtube]=_yt [tiktok]=_tt [instagram]=_ig)
if [ "$PLAT" = all ]; then PLATS=(youtube tiktok instagram); else PLATS=("$PLAT"); fi
shopt -s nullglob
for f in "$IN"/short_*.mp4; do
  base=$(basename "$f" .mp4); num=${base#short_}
  for p in "${PLATS[@]}"; do
    o="$OUT/short_${num}${SUF[$p]}.mp4"
    # shellcheck disable=SC2046
    ffmpeg -y -hide_banner -loglevel error -i "$f" $(args_for "$p") "${COMMON[@]}" "$o"
    d=$(ffprobe -v quiet -show_entries format=duration -of csv=p=0 "$o")
    s=$(du -m "$o" | cut -f1)
    printf '%s  %s  %.0fs  %sMB\n' "$o" "$p" "$d" "$s"
  done
done
