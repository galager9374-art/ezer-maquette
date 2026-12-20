#!/usr/bin/env bash
# Usage: bash scripts/import-video.sh matcha/hero video.mp4 [--mobile-x 0.5]
# Découpe une vidéo en 150 images WebP 1920x1080 (desktop) et 75 images 864x1080 (mobile),
# puis met à jour sequences/manifest.json.
set -euo pipefail
SEQ="$1"; VID="$2"; MX=0.5
[ "${3:-}" = "--mobile-x" ] && MX="${4:-0.5}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; OUT="$ROOT/sequences/$SEQ"
rm -rf "$OUT/desktop" "$OUT/mobile"; mkdir -p "$OUT/desktop" "$OUT/mobile"
DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$VID")
fps_d=$(awk "BEGIN{print 120/$DUR}"); fps_m=$(awk "BEGIN{print 75/$DUR}")
ffmpeg -loglevel error -y -i "$VID" -vf "fps=$fps_d,scale=1440:810:force_original_aspect_ratio=increase,crop=1440:810" -frames:v 120 -c:v libwebp -quality 74 "$OUT/desktop/%04d.webp"
ffmpeg -loglevel error -y -i "$VID" -vf "fps=$fps_m,scale=-2:1080,crop=864:1080:(iw-864)*$MX:0" -frames:v 75 -c:v libwebp -quality 70 "$OUT/mobile/%04d.webp"
cd "$ROOT" && node -e "
const fs=require('fs'),p='sequences/manifest.json',m=JSON.parse(fs.readFileSync(p));
m['$SEQ']={desktop:fs.readdirSync('sequences/$SEQ/desktop').length,mobile:fs.readdirSync('sequences/$SEQ/mobile').length,placeholder:false};
fs.writeFileSync(p,JSON.stringify(m,null,2));"
echo "OK $SEQ : $(ls "$OUT/desktop" | wc -l) desktop, $(ls "$OUT/mobile" | wc -l) mobile"
