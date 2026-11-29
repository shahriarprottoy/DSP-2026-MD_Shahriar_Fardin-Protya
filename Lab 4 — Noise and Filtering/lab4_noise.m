%% Lab 4: Noise and Filtering
% Author: MD Shahriar Fardin Protya
% Course: Digital Signal Processing, Savonia UAS
%
% Based on the lab template. Additions: fixed random seed (reproducible),
% SNR and PSNR next to MSE (learning outcome), all three filters on both
% noise types in one table (saved as results/metrics.md and .csv), a zoom,
% and an adaptive Wiener filter (wiener2) for reflection 3.

close all; clear; clc;
if ~exist('results', 'dir'), mkdir('results'); end
fprintf('MATLAB version: %s\n', version);
rng(0);                                   % same noise on every run

I = im2double(rgb2gray(imread('peppers.png')));

% Quality metrics against the clean image
snr_dB = @(X) 10*log10(sum(I(:).^2) / sum((X(:) - I(:)).^2));   % signal power / error power

%% 1) Add different noise types
I_gauss = imnoise(I,'gaussian',0,0.01);       % std 0.1 on every pixel
I_sp    = imnoise(I,'salt & pepper',0.05);    % 5 % of pixels set to 0 or 1
f = figure('Position', [50 50 1300 380]);
montage({I, I_gauss, I_sp},'Size',[1 3]);
title('Original | Gaussian noise | Salt & pepper noise');
exportgraphics(f, 'results/1_noise_types.png');

%% 2) Compute simple quality metrics
MSE_gauss = immse(I_gauss, I);
MSE_sp    = immse(I_sp, I);
fprintf('MSE Gaussian: %.4f | MSE S&P: %.4f\n', MSE_gauss, MSE_sp);
fprintf('SNR Gaussian: %.2f dB | SNR S&P: %.2f dB\n', snr_dB(I_gauss), snr_dB(I_sp));

%% 3) Linear filtering (mean, Gaussian)
h_avg = fspecial('average',3);
I_avg_gauss = imfilter(I_gauss,h_avg,'replicate');
I_avg_sp    = imfilter(I_sp,h_avg,'replicate');
h_gauss = fspecial('gaussian',[3 3],0.7);
I_gauss_gauss = imfilter(I_gauss,h_gauss,'replicate');
I_gauss_sp    = imfilter(I_sp,h_gauss,'replicate');      % added: Gaussian filter on S&P too

%% 4) Non-linear filtering (median)
I_med_gauss = medfilt2(I_gauss,[3 3]);
I_med_sp    = medfilt2(I_sp,[3 3]);
f = figure('Position', [50 50 1000 800]);
montage({I_avg_sp, I_med_sp, I_avg_gauss, I_med_gauss},'Size',[2 2]);
title('Top: Avg vs Median (S&P) | Bottom: Avg vs Median (Gaussian)');
exportgraphics(f, 'results/4_avg_vs_median.png');

% Zoom: details and edges
r = 150:249; c = 200:299;
f = figure('Position', [50 50 1400 650]);
montage({I(r,c), I_sp(r,c), I_avg_sp(r,c), I_med_sp(r,c), ...
         I(r,c), I_gauss(r,c), I_avg_gauss(r,c), I_med_gauss(r,c)}, 'Size', [2 4]);
title('Zoom. Top (S&P): clean | noisy | average | median.   Bottom (Gaussian): clean | noisy | average | median');
exportgraphics(f, 'results/4_zoom.png');

%% 5) Compare metrics after filtering
fprintf('After filtering, MSE S&P avg=%.4f, med=%.4f\n', immse(I_avg_sp,I), immse(I_med_sp,I));

% Adaptive filter (for reflection 3): wiener2 smooths strongly where the local
% variance is low (flat areas) and weakly where it is high (edges)
I_wien_gauss = wiener2(I_gauss, [5 5]);
I_wien_sp    = wiener2(I_sp, [5 5]);

names  = ["Noisy (no filter)"; "Mean 3x3"; "Gaussian 3x3, sigma 0.7"; "Median 3x3"; "Adaptive Wiener 5x5"];
outG   = {I_gauss, I_avg_gauss, I_gauss_gauss, I_med_gauss, I_wien_gauss};
outSP  = {I_sp, I_avg_sp, I_gauss_sp, I_med_sp, I_wien_sp};
MSE_G  = cellfun(@(X) immse(X, I), outG)';   MSE_SP  = cellfun(@(X) immse(X, I), outSP)';
SNR_G  = cellfun(snr_dB, outG)';             SNR_SP  = cellfun(snr_dB, outSP)';
PSNR_G = cellfun(@(X) psnr(X, I), outG)';    PSNR_SP = cellfun(@(X) psnr(X, I), outSP)';

T = table(names, MSE_G, SNR_G, PSNR_G, MSE_SP, SNR_SP, PSNR_SP, ...
    'VariableNames', {'Filter', 'MSE_Gaussian', 'SNR_Gaussian_dB', 'PSNR_Gaussian_dB', ...
                      'MSE_SaltPepper', 'SNR_SaltPepper_dB', 'PSNR_SaltPepper_dB'});
disp(T);
writetable(T, 'results/metrics.csv');

% Same table as Markdown, so it shows on GitHub
fid = fopen('results/metrics.md', 'w');
fprintf(fid, '| Filter | MSE (Gaussian) | SNR (Gaussian) | MSE (S&P) | SNR (S&P) |\n|---|---|---|---|---|\n');
for k = 1:numel(names)
    fprintf(fid, '| %s | %.4f | %.2f dB | %.4f | %.2f dB |\n', names(k), MSE_G(k), SNR_G(k), MSE_SP(k), SNR_SP(k));
end
fclose(fid);

f = figure('Position', [50 50 1300 380]);
montage({I_avg_gauss(r,c), I_wien_gauss(r,c), I_med_gauss(r,c)}, 'Size', [1 3]);
title('Gaussian noise, zoom: mean 3x3 | adaptive Wiener 5x5 | median 3x3');
exportgraphics(f, 'results/5_adaptive_wiener.png');

%% 6) Reflections
% See README.md.
