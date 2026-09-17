% =========================================
% SENTETİK DRONE VİDEOSU ÜRETİMİ (KOLAY VERSİYON)
% Egemen Tüylü - 2025 TÜBİTAK 2209-A Projesi
% =========================================

clc; clear; close all;

% Ana klasör (bu dosyanın bulunduğu yer)
root = fileparts(mfilename('fullpath'));
cd(root);

% Gerekli klasörleri oluştur
if ~exist(fullfile(root, 'data'), 'dir')
    mkdir(fullfile(root, 'data'));
end

% Çıktı dosya yolu
outFile = fullfile(root, 'data', 'test_video.mp4');

% Video parametreleri
width = 640;
height = 360;
fps = 15;
duration = 20;  % saniye
numFrames = fps * duration;

% VideoWriter nesnesi
v = VideoWriter(outFile, 'MPEG-4');
v.FrameRate = fps;
open(v);

disp('🎬 Video oluşturuluyor...');

for t = 1:numFrames
    % Boş arkaplan
    frame = uint8(zeros(height, width, 3));

    % Hareket eden dikdörtgen (drone benzetimi)
    x = round((width-100) * (0.5 + 0.4*sin(2*pi*0.02*t)));
    y = round((height-80) * (0.5 + 0.4*cos(2*pi*0.03*t)));

    frame(y:y+60, x:x+80, 2) = 200; % yeşil
    frame(y:y+60, x:x+80, 3) = 80;  % sarı ton

    % Zaman bilgisi yaz
    txt = sprintf('Frame: %d  Time: %.2fs', t, t/fps);
    frame = insertText(frame, [10, 10], txt, ...
        'FontSize', 18, 'TextColor', 'white', 'BoxOpacity', 0.5);

    % Gürültü ekle
    noise = uint8(8 * randn(size(frame)));
    frame = imadd(frame, noise, 'uint8');

    % Videoya kare yaz
    writeVideo(v, frame);
end

close(v);

fprintf('✅ Sentetik drone videosu oluşturuldu:\n%s\n', outFile);

% Videoyu aç
try
    implay(outFile);
catch
    disp('Video oynatıcı açılamadı, dosyayı manuel açabilirsin.');
end
