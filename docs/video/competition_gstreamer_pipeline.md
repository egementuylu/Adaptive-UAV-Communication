pi to gcs gstreamer pipeline:

gcs: gst-launch-1.0 udpsrc port=10029 multicast-group=235.10.10.10 auto-multicast=true multicast-iface="Ethernet" ! tsdemux ! h264parse ! d3d11h264dec ! d3d11videosink sync=false

pi: pi: gst-launch-1.0 libcamerasrc ! video/x-raw,width=1280,height=720,framerate=30/1 ! v4l2h264enc extra-controls="controls,video_bitrate=3000000,h264_i_frame_period=15" ! 'video/x-h264,level=(string)4' ! h264parse config-interval=1 ! mpegtsmux ! udpsink host=235.10.10.10 port=10029 auto-multicast=true ttl=16 multicast-iface=eth0