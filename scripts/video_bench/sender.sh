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
set -euo pipefail
OUT=${1:?session directory}; SECS=${2:-60}; shift 2 || true
RATES=("$@"); [ ${#RATES[@]} -gt 0 ] || RATES=(500000 1000000 2000000 3000000)
GROUP=${GROUP:-235.10.10.10}; PORT=${PORT:-10029}; IFACE=${IFACE:-eth0}
mkdir -p "$OUT/sender"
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
  echo "  \"group\": \"$GROUP\", \"port\": $PORT, \"iface\": \"$IFACE\", \"seconds\": $SECS"
  echo "}"
} > "$OUT/sender/session.json"

run() {  # label bitrate seconds
  local label=$1 rate=$2 secs=$3
  local before; before=$(counters)
  log "RUN $label rate=$rate start_utc=$(date -u +%s.%N) tx_before=$before"
  timeout -s INT "$secs" gst-launch-1.0 -e \
    libcamerasrc ! video/x-raw,width=1280,height=720,framerate=30/1 ! \
    v4l2h264enc extra-controls="controls,video_bitrate=$rate,h264_i_frame_period=15" ! \
    'video/x-h264,level=(string)4' ! h264parse config-interval=1 ! mpegtsmux ! tee name=t \
    t. ! queue ! udpsink host="$GROUP" port="$PORT" auto-multicast=true ttl=16 multicast-iface="$IFACE" \
    t. ! queue ! filesink location="$OUT/sender/ref_${label}.ts" >> "$OUT/sender/gst_${label}.log" 2>&1 || true
  log "END $label end_utc=$(date -u +%s.%N) tx_after=$(counters)"
}

for r in "${RATES[@]}"; do run "r${r}" "$r" "$SECS"; sleep 3; done
# bitrate switch: the receiver keeps recording across the restart
run switch_a 3000000 $((SECS / 2)); run switch_b 1000000 $((SECS / 2))
log "DONE $(date -u +%s.%N)"
echo "Sender finished: $OUT/sender"
