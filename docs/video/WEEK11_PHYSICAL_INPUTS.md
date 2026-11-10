# Week11 owner-supplied video and radio settings

2026-11-10 Codex AI;USER_RECORDED inputs,not calibrated measurements.
Owner supplied Desktop/testvideo.h264 as a very short aircraft video and four
screenshots,then explicitly confirmed the LAST TWO settings images with
"asıl ayarlar bunlar". Original inputs read-only;original video not uploaded
or committed. Hash/size and actual decoder output in
[inputs](../../evidence/week11-physical-inputs-20261110/inputs.json) and
[decoder log](../../evidence/week11-physical-inputs-20261110/ffmpeg-decode.log).

Confirmed configuration: LiteBeam AP/PtP15dBm,Bullet station/PtP21dBm,
5735MHz,10MHz,Bullet configured custom antenna3dBi/cable loss2dB,
automatic distance adjustment ON. LiteBeam screenshot shows23dBi and
Flexible(legacy). This resolves owner-stated configuration,not RF calibration.
UI entries do not prove actual antenna model,pattern,gain,feed attenuation or
power at the connector. LED thresholds -94/-80/-73/-65dBm are LED settings,
not receiver sensitivity or validated LQE thresholds. No hardware margin set.

Earlier dashboard snapshot is SEPARATE:TX7/10dBm,reported300m,display capacity
32.37/30.81Mbps,signal-46/-49dBm and noise-95/-94dBm. Do not combine with the
confirmed15/21dBm configuration. Device clock NOT SYNCED;date and configuration
association with aircraft video/competition session NOT_ESTABLISHED.
UI capacity is vendor-displayed estimate,not an iperf/UDP goodput measurement.
Raw H.264 elementary stream does not carry measured network transport counters.
MATLAB VideoReader failed required-codec detection;FFmpeg diagnostic retained
separately. Decode success does not establish source-reference PSNR/SSIM,
transport packet loss,playability at the competition server or RF capacity.

Physical model/fitting still BLOCKED:historical868 data cannot calibrate900
or5GHz;no synchronized distance/orientation/config/time/throughput data and
held-out physical validation set admitted. Existing RSSI RELATIVE_RAW_ONLY
policy unchanged. Optional human review is not a substitute for those missing
scientific prerequisites. No model fitted and no hardware PASS invented.

Next physical capture:retain both radio config exports with timestamp/session
identity,actual antenna/feed identity;paired local encoded and received stream,
sender/receiver byte/packet counters and resets with synchronized clocks,
range/orientation,channel/noise/load and explicit transport accounting layer.
Use separate calibration and held-out sessions;do not infer loss from video
decode artifacts or assign nominal3Mbps as actual bitrate. This is a capture
specification,not a claim that capture has occurred.

Actual FFmpeg decode exit0,130frames,1280x720 H264 High/yuv420p. Input probe
reports25fps/60tbr,output null timeline30fps and4.33s. Raw duration/bitrate
N/A;these inconsistent timebase hints do not establish acquisition FPS or
measured bitrate. No source/received video pair,PSNR or network loss derived.

## Review follow-up and shareable records

F-05: owner-confirmed Bullet21dBm/3dBi/2dB UI entries now have append-only
USER_RECORDED registry rows and a hashed source. They remain configuration,
not measurements. FPS-01 OPEN/TO_BE_VERIFIED: aircraft raw H264 probe reports
25fps/60tbr while competition target is30fps;output decoder timeline30fps is
not capture-clock evidence. Obtain original recording command/configuration,
SPS/VUI timing and capture timestamps before resolving acquisition FPS.
Do not overwrite P-00230fps baseline or calculate measured bitrate from this
raw file. Reviewer's earlier video access was NOT RUN (file local only).

F-02: source screenshots contain network/browser identifiers. Use newly
created [shareable configuration transcription](WEEK11_SHAREABLE_CONFIGURATION.md)
for reports/presentations. It omits identifiers and desktop chrome;it is NOT
a redacted pixel copy or primary evidence. Originals and prior manifests/history
unchanged. Do not export original evidence screenshots as presentation assets.

## FPS-01 header timing follow-up 2026-11-10

PARTIALLY RESOLVED:actual read-only FFmpeg trace_headers on the same raw file
SHA25648b953faee75b4af959a1034a274934c2ab1c88c943c9a5650d19f96bebe55ce
reports timing_info_present_flag1,num_units_in_tick1,time_scale60,
fixed_frame_rate_flag1,frame_mbs_only_flag1. Progressive nominal header rate
60/(2*1)=30fps,consistent with competition30fps TARGET. Previous initial
demux summary25fps is not accepted as camera-rate evidence. Frame/field timing
interpretation follows [FFmpeg timing documentation](https://ffmpeg.org/doxygen/6.0/structAVCodecContext.html).

[Trace/result](../../evidence/week11-h264-timing-20261110/result.json) and hashed
source/DERIVED registry row preserve observed fields. No raw file modified or
uploaded. Header declaration is not capture-clock measurement;actual cadence,
drop/duplication,camera command and timestamps remain UNVERIFIED. FPS-01 stays
OPEN for those acquisition questions;do not infer network bitrate from duration,
claim physical calibration or change P-002 competition target. No new model,
RF measurement,video QoE score or weekly closure is introduced.
