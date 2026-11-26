#!/usr/bin/env bash
# Bench sender for issue #109 (run on the UAV's onboard computer, Raspberry Pi).
#
# Streams the competition pipeline (1280x720, 30 fps, H.264, I-frame period 15,
# MPEG-TS, UDP multicast) at several bitrates and, for every run, saves the
# exact transport stream that was sent (tee after mpegtsmux) as the reference.
# Nothing here changes the competition pipeline except the extra file branch.
#
# Usage:  ./sender.sh SESSION_DIR [SECONDS] [BITRATES...]
#   e.g.  ./sender.sh ~/bench/2026-12-01-fit 60 500000 1000000 2000000 3000000
# Then the bitrate-switch run: 3 Mbit/s for SECONDS/2, restart at 1 Mbit/s.
#
# Two capture profiles (environment variable SOURCE):
#   libcamerasrc (default)  the competition baseline: 1280x720, 30 fps, I-frame 15
#   rpicam                  the November 2026 set-up (docs/video/OLD_SYSTEM_PIPELINE_20261119.md):
#                           rpicam-vid, sensor mode 1920:1200:10:P, 1920x1080,
#                           30 fps, intra 30, mpegtsmux alignment=7
# WIDTH, HEIGHT, FPS, INTRA, ALIGN override a profile's values.
# Stop the field stream first (the camera can only be opened once):
#   sudo systemctl stop gokcen-yayin   ...   sudo systemctl start gokcen-yayin
set -euo pipefail
OUT=${1:?session directory}; SECS=${2:-60}; shift 2 || true
RATES=("$@"); [ ${#RATES[@]} -gt 0 ] || RATES=(500000 1000000 2000000 3000000)
GROUP=${GROUP:-235.10.10.10}; PORT=${PORT:-10029}; IFACE=${IFACE:-eth0}
SOURCE=${SOURCE:-libcamerasrc}
case "$SOURCE" in
  libcamerasrc) WIDTH=${WIDTH:-1280}; HEIGHT=${HEIGHT:-720}; FPS=${FPS:-30}; INTRA=${INTRA:-15}; ALIGN=${ALIGN:--1} ;;
  rpicam)       WIDTH=${WIDTH:-1920}; HEIGHT=${HEIGHT:-1080}; FPS=${FPS:-30}; INTRA=${INTRA:-30}; ALIGN=${ALIGN:-7} ;;
  *) echo "SOURCE must be libcamerasrc or rpicam" >&2; exit 2 ;;
esac
mkdir -p "$OUT/sender"
# the exact field command, if this Pi has one, goes on record with the session
[ -f "$HOME/yayin.sh" ] && cp "$HOME/yayin.sh" "$OUT/sender/yayin.sh.txt"
log() { printf '%s\n' "$*" >> "$OUT/sender/session.log"; }
counters() { awk -v i="$IFACE:" '$1==i{print $10, $11}' /proc/net/dev; }  # tx bytes, tx packets

{
  echo "{"
  echo "  \"tool\": \"scripts/video_bench/sender.sh\","
  echo "  \"started_utc\": \"$(date -u +%Y-%m-%dT%H:%M:%S.%3NZ)\","
  echo "  \"host\": \"$(uname -a)\","
  echo "  \"gstreamer\": \"$(gst-launch-1.0 --version | head -1)\","
  echo "  \"encoder\": \"$(gst-inspect-1.0 v4l2h264enc 2>/dev/null | grep -m1 -E 'Long-name|Version' | sed 's/  */ /g')\","
  echo "  \"clock\": \"$( (chronyc tracking 2>/dev/null || timedatectl show 2>/dev/null) | tr '\n' ';' | sed 's/\"//g')\","
  echo "  \"source\": \"$SOURCE\", \"width\": $WIDTH, \"height\": $HEIGHT, \"fps\": $FPS, \"intra\": $INTRA, \"tsAlignment\": $ALIGN,"
  echo "  \"group\": \"$GROUP\", \"port\": $PORT, \"iface\": \"$IFACE\", \"seconds\": $SECS"
  echo "}"
} > "$OUT/sender/session.json"

stream() {  # seconds logfile command: run in its own process group, then stop all of it
  setsid bash -c "$3" >> "$2" 2>&1 &
  local pid=$!
  sleep "$1"
  # INT lets gst-launch -e and rpicam-vid stop cleanly; TERM/KILL if they do not
  for sig in INT TERM KILL; do
    kill -"$sig" -- "-$pid" 2>/dev/null || break
    for _ in 1 2 3 4; do kill -0 "$pid" 2>/dev/null || break 2; sleep 0.5; done
  done
  wait "$pid" 2>/dev/null || true
}

run() {  # label bitrate seconds
  local label=$1 rate=$2 secs=$3
  local before; before=$(counters)
  log "RUN $label rate=$rate start_utc=$(date -u +%s.%N) tx_before=$before"
  local mux="mpegtsmux"; [ "$ALIGN" -gt 0 ] && mux="mpegtsmux alignment=$ALIGN"
  local sink="$mux ! tee name=t \
    t. ! queue ! udpsink host=$GROUP port=$PORT auto-multicast=true ttl=16 multicast-iface=$IFACE \
    t. ! queue ! filesink location=$OUT/sender/ref_${label}.ts"
  if [ "$SOURCE" = rpicam ]; then
    # rpicam-vid writes raw H.264; GStreamer muxes and timestamps it at FPS
    stream "$secs" "$OUT/sender/gst_${label}.log" "rpicam-vid -t 0 -n --mode 1920:1200:10:P --width $WIDTH --height $HEIGHT \
      --framerate $FPS --codec h264 --bitrate $rate --intra $INTRA --inline --flush -o - 2>>'$OUT/sender/rpicam_${label}.log' | \
      gst-launch-1.0 -e fdsrc fd=0 ! 'video/x-h264,stream-format=byte-stream,framerate=$FPS/1' ! \
      h264parse config-interval=1 ! $sink"
  else
    stream "$secs" "$OUT/sender/gst_${label}.log" "gst-launch-1.0 -e libcamerasrc ! video/x-raw,width=$WIDTH,height=$HEIGHT,framerate=$FPS/1 ! \
      v4l2h264enc extra-controls=\"controls,video_bitrate=$rate,h264_i_frame_period=$INTRA\" ! \
      'video/x-h264,level=(string)4' ! h264parse config-interval=1 ! $sink"
  fi
  log "END $label end_utc=$(date -u +%s.%N) tx_after=$(counters)"
}

for r in "${RATES[@]}"; do run "r${r}" "$r" "$SECS"; sleep 3; done
# bitrate switch: the receiver keeps recording across the restart
run switch_a 3000000 $((SECS / 2)); run switch_b 1000000 $((SECS / 2))
log "DONE $(date -u +%s.%N)"
echo "Sender finished: $OUT/sender"
