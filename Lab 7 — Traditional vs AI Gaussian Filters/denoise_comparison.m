%% Denoising comparison: traditional filters vs AI (DnCNN)
% Author: MD Shahriar Fardin Protya
% Course: Digital Signal Processing, Savonia UAS
%
% Based on the given code. Additions: fixed random seed; the Mean, Median and
% Gaussian filters from the learning outcomes; MSE next to PSNR and SSIM; a
% results table (results/metrics.md + .csv); zoomed crops, error images and
% run times; all figures saved to results/.
% DnCNN needs the Deep Learning Toolbox; if it is missing, the script still
% runs the traditional filters and says so.

close all; clear; clc;
if ~exist('results', 'dir'), mkdir('results'); end
fprintf('MATLAB version: %s\n', version);
fprintf('Deep Learning Toolbox: %d\n', license('test', 'Neural_Network_Toolbox'));

%% 1. Setup: load an image and add Gaussian noise
originalImage = im2double(imread('cameraman.tif'));     % 256 x 256 grayscale
noiseSigma = 0.04;                                       % noise standard deviation
rng(0);                                                  % same noise on every run
noisyImage = imnoise(originalImage, 'gaussian', 0, noiseSigma^2);

%% 2. Traditional filters
tic; meanFiltered   = imfilter(noisyImage, fspecial('average', 3), 'replicate'); tMean = toc;
tic; medianFiltered = medfilt2(noisyImage, [3 3], 'symmetric');                   tMed  = toc;
tic; gaussFiltered  = imgaussfilt(noisyImage, 1);                                 tGau  = toc;
% Adaptive Wiener: smooths strongly where local variance is close to the
% noise variance (flat areas), weakly where it is higher (edges)
tic; traditionalFiltered = wiener2(noisyImage, [5 5], noiseSigma^2);             tWie  = toc;

%% 3. AI filter (pre-trained DnCNN)
haveAI = true;
try
    net = denoisingNetwork('DnCNN');
    tic; aiFiltered = denoiseImage(noisyImage, net); tAI = toc;
catch err
    haveAI = false;
    warning('DnCNN not available (%s). Only traditional filters are compared.', err.message);
end

%% 4. Quantitative evaluation: MSE, PSNR, SSIM
names = ["Noisy image"; "Mean 3x3"; "Median 3x3"; "Gaussian blur sigma 1"; "Adaptive Wiener 5x5"];
imgs  = {noisyImage, meanFiltered, medianFiltered, gaussFiltered, traditionalFiltered};
times = [0; tMean; tMed; tGau; tWie];
if haveAI
    names(end+1) = "AI (DnCNN)"; imgs{end+1} = aiFiltered; times(end+1) = tAI;
end

n = numel(imgs);
MSE = zeros(n,1); PSNR = zeros(n,1); SSIM = zeros(n,1);
for k = 1:n
    MSE(k)  = immse(imgs{k}, originalImage);
    PSNR(k) = psnr(imgs{k}, originalImage);
    SSIM(k) = ssim(imgs{k}, originalImage);
end
T = table(names, MSE, PSNR, SSIM, 1000*times, ...
    'VariableNames', {'Method', 'MSE', 'PSNR_dB', 'SSIM', 'Time_ms'});
fprintf('\n--- Image Quality Metrics Comparison (noise sigma = %.2f) ---\n', noiseSigma);
disp(T);
writetable(T, 'results/metrics.csv');

fid = fopen('results/metrics.md', 'w');
fprintf(fid, '| Method | MSE | PSNR (dB) | SSIM | Time (ms) |\n|---|---|---|---|---|\n');
for k = 1:n
    fprintf(fid, '| %s | %.5f | %.2f | %.4f | %.1f |\n', names(k), MSE(k), PSNR(k), SSIM(k), 1000*times(k));
end
fclose(fid);

%% 5. Visual comparison
allImgs  = [{originalImage}, imgs];
allNames = ["Original"; names];
f = figure('Name', 'Gaussian Noise Denoising Comparison', 'Position', [50 50 1400 700]);
tiledlayout(2, 4, 'TileSpacing', 'compact', 'Padding', 'compact');
for k = 1:numel(allImgs)
    nexttile; imshow(allImgs{k});
    if k > 1, title(sprintf('%s\nPSNR %.2f dB, SSIM %.3f', allNames(k), PSNR(k-1), SSIM(k-1)), 'FontSize', 9);
    else, title('Original', 'FontSize', 9); end
end
exportgraphics(f, 'results/1_full_comparison.png', 'Resolution', 150);

% Zoom on the face and camera (fine detail and edges)
r = 31:130; c = 61:160;
f = figure('Name', 'Zoom', 'Position', [50 50 1400 700]);
tiledlayout(2, 4, 'TileSpacing', 'compact', 'Padding', 'compact');
for k = 1:numel(allImgs)
    nexttile; imshow(allImgs{k}(r, c), 'InitialMagnification', 'fit');
    title(allNames(k), 'FontSize', 9);
end
exportgraphics(f, 'results/2_zoom_face_camera.png', 'Resolution', 150);

% Error images: |result - original|, black = perfect, white = error >= 0.15
f = figure('Name', 'Errors', 'Position', [50 50 1400 380]);
tiledlayout(1, n, 'TileSpacing', 'compact', 'Padding', 'compact');
for k = 1:n
    nexttile; imshow(abs(imgs{k} - originalImage), [0 0.15]);
    title(names(k), 'FontSize', 9);
end
cb = colorbar; cb.Label.String = '|error|';
exportgraphics(f, 'results/3_error_images.png', 'Resolution', 150);
