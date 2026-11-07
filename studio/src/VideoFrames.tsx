import {useEffect,useState} from 'react';
export default function VideoFrames({files}:{files:{name:string;url:string}[]}) {
 const frames=files.filter(f=>/^frame-\d{3}\.jpg$/.test(f.name)).sort((a,b)=>a.name.localeCompare(b.name));
 const [index,setIndex]=useState(0),[playing,setPlaying]=useState(false);
 useEffect(()=>{if(!playing)return;const t=setInterval(()=>setIndex(i=>(i+1)%frames.length),1000/15);return()=>clearInterval(t)},[playing,frames.length]);
 if(!frames.length)return null;
 return <section className="panel" style={{padding:12,maxWidth:520}}><h3>Synthetic video / JPEG round-trip</h3><p>Generated rectangle · 15 frame/s · independent of flight timeline and RF model</p><img src={frames[index]?.url} alt={'MATLAB synthetic frame '+(index+1)} style={{width:'100%',imageRendering:'auto'}}/><div className="playback"><button onClick={()=>setPlaying(!playing)}>{playing?'Pause frames':'Play frames'}</button><span>Frame {index+1} / {frames.length} · {(index/15).toFixed(2)} s</span></div><input aria-label="Synthetic video frame" type="range" min={0} max={frames.length-1} value={index} onChange={e=>setIndex(Number(e.target.value))}/><p>JPEG metrics: frame-metrics.csv and video-metadata.json. Frame loss not simulated.</p></section>
}
