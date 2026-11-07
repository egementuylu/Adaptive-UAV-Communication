function studioVideoFrames(out)
% Bounded adaptation of legacy gen_drone_video / compression_experiment.
% Synthetic moving rectangle only. No RF loss, camera or physical scene claim.
rng(42,'twister');fps=15;n=45;w=320;h=180;q=70;
rows=zeros(n,5);v=VideoWriter(fullfile(out,'synthetic-jpeg.avi'),'Motion JPEG AVI');
v.FrameRate=fps;v.Quality=q;open(v);cleanup=onCleanup(@()close(v));
for k=1:n
 frame=zeros(h,w,3,'uint8');
 x=round((w-100)*(0.5+0.4*sin(2*pi*0.02*k)));
 y=round((h-80)*(0.5+0.4*cos(2*pi*0.03*k)));
 frame(y:y+60,x:x+80,2)=200;frame(y:y+60,x:x+80,3)=80;
 frame=uint8(max(0,min(255,double(frame)+8*randn(size(frame)))));
 file=fullfile(out,sprintf('frame-%03d.jpg',k));imwrite(frame,file,'Quality',q);
 decoded=imread(file);delta=double(decoded)-double(frame);mse=mean(delta(:).^2);
 info=dir(file);psnrValue=10*log10(255^2/mse);
 rows(k,:)=[k,(k-1)/fps,info.bytes,mse,psnrValue];writeVideo(v,decoded);
end
T=array2table(rows,'VariableNames',{'frame','time_s','jpeg_bytes','mse','psnr_dB'});
writetable(T,fullfile(out,'frame-metrics.csv'));
meta=struct('kind','SYNTHETIC_JPEG_ROUND_TRIP','frames',n,'fps',fps,'quality',q, ...
 'width',w,'height',h,'seed',42,'sourceSHA',getenv('STUDIO_SOURCE_SHA'), ...
 'meanPsnr_dB',mean(rows(:,5)),'jpegPayload_kbps',mean(rows(:,3))*fps*8/1000, ...
 'rfCoupling',false,'frameLoss','NOT_SIMULATED','ssim','NOT_COMPUTED', ...
 'scope','Synthetic rectangle; JPEG payload estimate excludes transport/container overhead');
f=fopen(fullfile(out,'video-metadata.json'),'w');fwrite(f,jsonencode(meta),'char');fclose(f);
end
