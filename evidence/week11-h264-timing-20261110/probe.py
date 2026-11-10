from pathlib import Path
import subprocess,json,hashlib,re
import imageio_ffmpeg
b=Path(__file__).resolve().parent;p=Path('C:/Users/Egemen/Desktop/testvideo.h264');ff=imageio_ffmpeg.get_ffmpeg_exe()
r=subprocess.run([ff,'-hide_banner','-i',str(p),'-map','0:v:0','-c:v','copy','-bsf:v','trace_headers','-f','null','-'],capture_output=True,text=True)
out=b/'week11-h264-timing-probe';out.mkdir(exist_ok=False)
text=r.stderr.replace(str(p),'[USER_VIDEO]/testvideo.h264');(out/'trace.log').write_bytes((text.replace('\r\n','\n')+'\n').encode())
fields=['timing_info_present_flag','num_units_in_tick','time_scale','fixed_frame_rate_flag','pic_struct_present_flag']
observed={key:sorted(set(int(x) for x in re.findall(r'\b'+key+r'\s+\S+\s+=\s+(\d+)',text))) for key in fields}
result=dict(file=p.name,sha256=hashlib.sha256(p.read_bytes()).hexdigest(),ffmpegVersion=imageio_ffmpeg.get_ffmpeg_version(),exitCode=r.returncode,observed=observed,scope='Read-only elementary stream header trace;not capture timestamps,measured network bitrate or RF validation')
(out/'result.json').write_bytes((json.dumps(result,indent=2)+'\n').encode());print(json.dumps(result))
