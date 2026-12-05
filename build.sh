#!/usr/bin/env bash
# 小米手环 11 视频转 .rpk（云端编译版）
# 用法: build.sh <视频文件> [fps=12] [目标MB=5] [起始秒=0] [时长秒=全部] [应用名=视频播放]
set -euo pipefail
PROJ="${PROJ:-./vela-template}"
OUTDIR="${OUTDIR:-./out}"
VIDEO="$1"; FPS="${2:-12}"; TARGET_MB="${3:-5}"; START="${4:-0}"; DUR="${5:-}"; APPNAME="${6:-视频播放}"
FRAMES_DIR="$PROJ/src/common/frames"
mkdir -p "$OUTDIR"

TARGET_BYTES=$(awk "BEGIN{print int($TARGET_MB * 1048576)}")

extract() { # $1=q:v 质量(2~31 越大越小)  $2=fps
  rm -f "$FRAMES_DIR"/*.jpg
  local args=(-loglevel error -ss "$START")
  [ -n "$DUR" ] && args+=(-t "$DUR")
  args+=(-i "$VIDEO" -vf "fps=$2,scale=212:520:force_original_aspect_ratio=increase,crop=212:520" -q:v "$1" -start_number 0 "$FRAMES_DIR/f%04d.jpg")
  ffmpeg "${args[@]}"
}
frames_bytes() { find "$FRAMES_DIR" -name '*.jpg' -printf '%s\n' | awk '{s+=$1} END {print s+0}'; }
frames_count() { find "$FRAMES_DIR" -name '*.jpg' | wc -l; }

Q=5; CUR_FPS=$FPS
extract $Q $CUR_FPS
while [ "$(frames_bytes)" -gt "$TARGET_BYTES" ] && [ "$Q" -lt 20 ]; do
  Q=$((Q+3)); extract $Q $CUR_FPS
done
while [ "$(frames_bytes)" -gt "$TARGET_BYTES" ] && [ "$CUR_FPS" -gt 4 ]; do
  CUR_FPS=$((CUR_FPS/2)); Q=8; extract $Q $CUR_FPS
  while [ "$(frames_bytes)" -gt "$TARGET_BYTES" ] && [ "$Q" -lt 20 ]; do
    Q=$((Q+3)); extract $Q $CUR_FPS
  done
done

N=$(frames_count)
BYTES=$(frames_bytes)
[ "$N" -gt 0 ] || { echo "抽帧失败：0 帧"; exit 1; }

# 图标：第一帧中心裁方
ffmpeg -loglevel error -y -i "$FRAMES_DIR/f0000.jpg" -vf "crop=212:212:0:154" "$PROJ/src/common/logo.png"

# 写入帧数/帧率/应用名
python3 - "$PROJ" "$N" "$CUR_FPS" "$APPNAME" <<'PYEOF'
import json, re, sys
proj, n, fps, appname = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
ux = open(proj + "/src/pages/index/index.ux", encoding="utf-8").read()
ux = re.sub(r"total: \d+", "total: " + n, ux)
ux = re.sub(r"fps: \d+", "fps: " + fps, ux)
open(proj + "/src/pages/index/index.ux", "w", encoding="utf-8").write(ux)
mf = json.load(open(proj + "/src/manifest.json", encoding="utf-8"))
mf["name"] = appname
json.dump(mf, open(proj + "/src/manifest.json", "w", encoding="utf-8"), ensure_ascii=False)
PYEOF

cd "$PROJ"
rm -f dist/*.rpk
npx aiot release >/dev/null 2>&1
RPK=$(ls dist/*.release.*.rpk | head -1)
DEST="$OUTDIR/band11-video.rpk"
cp "$RPK" "$DEST"
echo "完成: $DEST"
echo "帧数 $N · ${CUR_FPS}fps · 帧图 $((BYTES/1024)) KB · rpk $(( $(stat -c%s "$DEST") / 1024 )) KB · 时长约 $(awk "BEGIN{printf \"%.1f\", $N/$CUR_FPS}") 秒"
