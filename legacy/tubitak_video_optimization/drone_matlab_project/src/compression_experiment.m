% compression_experiment.m
% JPEG kalite vs frame boyutu, PSNR, SSIM ölçümü
% Kaynak video: data/test_video.mp4
% Çalıştırmadan önce Current Folder'ı proje köküne ayarlayın.

clc; clear; close all;

% ---------------- CONFIG ----------------
root = pwd;                     % proje kökü (MATLAB'de buradan çalıştırın)
dataDir = fullfile(root,'data');
resultsDir = fullfile(root,'results');
if ~exist(resultsDir,'dir'), mkdir(resultsDir); end
videoCandidates = dir(fullfile(dataDir,'*.mp4'));
if isempty(videoCandidates)
    error('data klasöründe .mp4 bulunamadı. Önce gen_drone_video çalıştırın veya gerçek bir mp4 koyun.');
end
videoFile = fullfile(dataDir, videoCandidates(1).name); % ilk mp4'i kullan

QUALITIES = [30, 50, 70, 90];   % JPEG kalite parametreleri
fps_override = [];              % [] = videonun fps'ini kullan, yoksa sayı girin
PACKET_SIZE = 1400;             % bytes (ileride paket tabanlı simülasyon için)
tempDir = fullfile(dataDir,'temp_jpgs'); 
if ~exist(tempDir,'dir'), mkdir(tempDir); end

% ----------------------------------------

v = VideoReader(videoFile);
if ~isempty(fps_override)
    fps = fps_override;
else
    fps = v.FrameRate;
end

fprintf('Video bulundu: %s (fps=%.2f, duration=%.1fs)\n', videoFile, fps, v.Duration);

% Read all frames into memory (küçük video için uygun)
frames = {};
cnt = 0;
while hasFrame(v)
    cnt = cnt + 1;
    frames{cnt} = readFrame(v); % uint8 RGB
end
nFrames = numel(frames);
fprintf('Frame sayısı: %d\n', nFrames);

% Prepare accumulators
res = struct('quality',[],'avg_frame_bytes',[],'est_kbps',[],'avg_psnr',[],'avg_ssim',[],'frames_count',[]);
resIdx = 0;

% Main loop: quality bazlı test
rng(42); % reproducible (randomness yok şu anda ama olsun)
for q = QUALITIES
    fprintf('=== Calisiyor: Quality = %d ===\n', q);
    total_bytes = 0;
    psnr_sum = 0;
    ssim_sum = 0;
    frames_received = 0;
    
    % make a subfolder for this quality to avoid collisions (auto cleaned)
    qtemp = fullfile(tempDir, sprintf('q%03d', q));
    if ~exist(qtemp,'dir'), mkdir(qtemp); end
    
    try
        for i = 1:nFrames
            frame = frames{i};
            % Ensure uint8
            if ~isa(frame,'uint8'), frame = im2uint8(frame); end
            
            % Write to temporary JPEG
            outname = fullfile(qtemp, sprintf('f%04d_q%03d.jpg', i, q));
            imwrite(frame, outname, 'jpg', 'Quality', q);
            
            % get file size
            fi = dir(outname);
            b = fi.bytes;
            total_bytes = total_bytes + b;
            
            % read-back and compute PSNR/SSIM
            recv = imread(outname);
            % ensure same size/type
            if size(recv,3) ~= 3
                recv = repmat(recv, [1 1 3]);
            end
            % PSNR and SSIM (Image Processing Toolbox)
            try
                p = psnr(recv, frame);
                s = ssim(recv, frame);
            catch ME
                warning('PSNR/SSIM hesaplanamadi: %s', ME.message);
                p = NaN; s = NaN;
            end
            psnr_sum = psnr_sum + p;
            ssim_sum = ssim_sum + s;
            frames_received = frames_received + 1;
            
            % Progress simple print per 50 frames
            if mod(i,50)==0
                fprintf('  frame %d/%d\n', i, nFrames);
            end
        end
    catch ME
        % cleanup partial files in qtemp if exception
        fprintf('Hata: %s\n', ME.message);
        % delete temp files for this quality
        delete(fullfile(qtemp,'*'));
        rmdir(qtemp);
        rethrow(ME);
    end
    
    % compute averages
    avg_bytes = total_bytes / frames_received;
    est_kbps = (avg_bytes * fps * 8) / 1000; % kbps
    avg_psnr = psnr_sum / frames_received;
    avg_ssim = ssim_sum / frames_received;
    
    resIdx = resIdx + 1;
    res(resIdx).quality = q;
    res(resIdx).avg_frame_bytes = avg_bytes;
    res(resIdx).est_kbps = est_kbps;
    res(resIdx).avg_psnr = avg_psnr;
    res(resIdx).avg_ssim = avg_ssim;
    res(resIdx).frames_count = frames_received;
    
    fprintf('Quality=%d -> avg bytes/frame=%.0f B, est bitrate=%.1f kbps, PSNR=%.2f dB, SSIM=%.4f\n', ...
        q, avg_bytes, est_kbps, avg_psnr, avg_ssim);
end

% Save results to table & CSV
qualities = [res.quality]';
avg_bytes = [res.avg_frame_bytes]';
est_kbps = [res.est_kbps]';
avg_psnr = [res.avg_psnr]';
avg_ssim = [res.avg_ssim]';
frames_count = [res.frames_count]';

T = table(qualities, avg_bytes, est_kbps, avg_psnr, avg_ssim, frames_count, ...
    'VariableNames', {'quality','avg_frame_bytes','est_kbps_kbps','avg_psnr_dB','avg_ssim','frames_count'});

outCSV = fullfile(resultsDir,'compression_results.csv');
writetable(T,outCSV);
fprintf('Results written: %s\n', outCSV);

% Plots
figure('Visible','off');
plot(T.quality, T.avg_psnr_dB, '-o','LineWidth',1.6);
xlabel('JPEG Quality'); ylabel('Avg PSNR (dB)'); grid on; title('PSNR vs JPEG Quality');
saveas(gcf, fullfile(resultsDir,'psnr_vs_quality.png'));

figure('Visible','off');
plot(T.quality, T.est_kbps_kbps, '-s','LineWidth',1.6);
xlabel('JPEG Quality'); ylabel('Estimated Bitrate (kbps)'); grid on; title('Bitrate vs JPEG Quality');
saveas(gcf, fullfile(resultsDir,'kbps_vs_quality.png'));

fprintf('Grafikler olusturuldu: %s, %s\n', ...
    fullfile(resultsDir,'psnr_vs_quality.png'), fullfile(resultsDir,'kbps_vs_quality.png'));

% Cleanup: remove tempDir (diger opsiyon: tutmak istersen yorum satirini kaldir)
try
    % remove temp files
    delete(fullfile(tempDir,'**','*.jpg'));
    rmdir(tempDir,'s');
catch
    % ignore cleanup failures
end

fprintf('Tamamlandi.\n');
