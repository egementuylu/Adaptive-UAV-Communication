# Competition Video Baseline

This is a competition-used configuration recorded by the team. It is not assumed to be the final adaptive-video architecture.

## UAV / Raspberry Pi GStreamer pipeline

```bash
gst-launch-1.0 libcamerasrc ! video/x-raw,width=1280,height=720,framerate=30/1 ! v4l2h264enc extra-controls="controls,video_bitrate=3000000,h264_i_frame_period=15" ! 'video/x-h264,level=(string)4' ! h264parse config-interval=1 ! mpegtsmux ! udpsink host=235.10.10.10 port=10029 auto-multicast=true ttl=16 multicast-iface=eth0
```

## Ground-station playback pipeline

```bash
gst-launch-1.0 udpsrc port=10029 multicast-group=235.10.10.10 auto-multicast=true multicast-iface="Ethernet" ! tsdemux ! h264parse ! d3d11h264dec ! d3d11videosink sync=false
```

## Recorded parameters
- Resolution: 1280x720 — USER_RECORDED
- Frame rate: 30 fps — USER_RECORDED
- H.264 target bitrate: 3,000,000 bit/s — USER_RECORDED
- I-frame period: 15 frames — USER_RECORDED
- Container: MPEG-TS — USER_RECORDED
- Transport: UDP multicast — USER_RECORDED
- Multicast address: 235.10.10.10 — USER_RECORDED
- Port: 10029 — USER_RECORDED

## Competition operational requirement
The video delivered to the competition server had to be in a form playable/decodable with VLC or FFplay. This was learned during competition operations and is treated as USER_RECORDED field knowledge unless an official written source is later located.

## Later set-up

The November 2026 set-up of the same hardware (1080p, 4 Mbit/s, intra 30, Pi → Jetson bridge → Bullet, plus an optional QR stream) is recorded separately in [OLD_SYSTEM_PIPELINE_20261119.md](OLD_SYSTEM_PIPELINE_20261119.md). It does not replace this baseline.
