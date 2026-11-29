%% Lab 6: Mini Project – Your Image Pipeline
% Author: MD Shahriar Fardin Protya
% Course: Digital Signal Processing, Savonia UAS
%
% PROBLEM: A photo taken in poor conditions has low contrast and sensor
% noise (random grain + a few dead/hot pixels). Goal: recover clean object
% outlines (an edge map) that match the outlines in a good-quality photo.
%
% To be able to MEASURE success, the clean photo is degraded in a known way
% (Section 1), the pipeline is run on the degraded image, and the edges at
% each stage are compared with the edges of the clean photo (Section 6).
%
% Pipeline: degrade -> denoise (median + Gaussian) -> contrast stretch ->
% Canny edges, plus a frequency-domain low-pass comparison (ideal vs Gaussian).

close all; clear; clc;
if ~exist('results', 'dir'), mkdir('results'); end
fprintf('MATLAB version: %s\n', version);

MY_IMAGE = 'your_image.jpg';    % <-- your own photo (same folder as this script)

%% 0) Load your own image
if exist(MY_IMAGE, 'file')
    I0 = imread(MY_IMAGE);
else
    warning('%s not found, using peppers.png instead', MY_IMAGE);
    I0 = imread('peppers.png'); MY_IMAGE = 'peppers.png';
end
if size(I0,3) == 3, I0 = rgb2gray(I0); end
I = im2double(I0);
if max(size(I)) > 800                       % phone photos are large: resize for speed
    I = imresize(I, 800 / max(size(I)));     % imresize low-pass filters first (no aliasing)
end
[M, N] = size(I);
fprintf('Image: %s, analysed at %d x %d\n', MY_IMAGE, M, N);

%% 1) The problem: simulate a poor-quality photo
% Low contrast (range squeezed to 0.3-0.7), Gaussian sensor noise (std 0.05)
% and 1 % salt & pepper (dead/hot pixels). Fixed seed = same result every run.
rng(1);
I_lowc = 0.3 + 0.4 * I;                                   % low contrast, no noise
I_deg  = imnoise(imnoise(I_lowc, 'gaussian', 0, 0.05^2), 'salt & pepper', 0.01);

f = figure('Position', [50 50 1100 400]);
montage({I, I_deg}, 'Size', [1 2]); title('Clean photo | Degraded input (low contrast + noise)');
exportgraphics(f, 'results/1_problem.png');

%% 2) Pre-process: noise removal (spatial filtering)
% Median 3x3 removes the impulse noise (non-linear); a small Gaussian
% (sigma 1, linear low-pass) then smooths the remaining Gaussian noise.
I_med  = medfilt2(I_deg, [3 3], 'symmetric');
I_filt = imgaussfilt(I_med, 1);

%% 3) Enhance contrast (intensity mapping)
% stretchlim finds the 1st and 99th percentiles automatically, so the stretch
% adapts to the image (the template's fixed [0.2 0.8] would clip this image).
lims  = stretchlim(I_filt, [0.01 0.99]);
I_enh = imadjust(I_filt, lims, [0 1]);
fprintf('Contrast stretch input limits: [%.3f %.3f]\n', lims(1), lims(2));

f = figure('Position', [50 50 1000 380]);
subplot(1,2,1); imhist(I_filt); title('Histogram after denoising (squeezed)');
subplot(1,2,2); imhist(I_enh);  title('Histogram after contrast stretch');
exportgraphics(f, 'results/3_histograms.png');

%% 4) Extract features: Canny edges
th = [0.1 0.25];                                   % same thresholds as the template
E_ref = edge(I, 'Canny', th);                      % reference: edges of the clean photo
E_deg = edge(mat2gray(I_deg), 'Canny', th);        % no processing
E_den = edge(mat2gray(I_filt), 'Canny', th);       % denoised only
E_enh = edge(I_enh, 'Canny', th);                  % full pipeline

%% 5) Frequency domain: spectrum and low-pass (ideal vs Gaussian)
F = fftshift(fft2(I_enh));
[u, v] = meshgrid(-floor(N/2):ceil(N/2)-1, -floor(M/2):ceil(M/2)-1);   % works for odd sizes too
D = sqrt(u.^2 + v.^2);
H_ideal = double(D < 60);                          % template's ideal mask
H_gauss = exp(-D.^2 / (2*40^2));                   % smooth mask, similar bandwidth
I_lp_ideal = real(ifft2(ifftshift(F .* H_ideal)));
I_lp_gauss = real(ifft2(ifftshift(F .* H_gauss)));

f = figure('Position', [50 50 1300 380]);
subplot(1,3,1); imshow(log(1 + abs(F)), []); title('Log spectrum (centred)');
subplot(1,3,2); imshow(I_lp_ideal, []); title('Ideal LP, D_0 = 60 (ringing)');
subplot(1,3,3); imshow(I_lp_gauss, []); title('Gaussian LP, \sigma = 40 (smooth)');
exportgraphics(f, 'results/5_frequency.png');

%% 6) Visualization and evaluation
f = figure('Position', [50 50 1500 360]);
montage({I_deg, I_filt, I_enh, E_enh, mat2gray(I_lp_gauss)}, 'Size', [1 5]);
title('Degraded input | Denoised | Enhanced | Canny edges | Gaussian LP');
exportgraphics(f, 'results/6_pipeline.png');

f = figure('Position', [50 50 1300 360]);
montage({E_ref, E_deg, E_den, E_enh}, 'Size', [1 4]);
title('Edges: clean photo (reference) | degraded, no processing | after denoising | full pipeline');
exportgraphics(f, 'results/6_edges_by_stage.png');

% Edge accuracy against the reference, allowing 2 pixels of position error
stages = ["No processing"; "Denoised"; "Denoised + enhanced (full pipeline)"];
Es = {E_deg, E_den, E_enh};
P = zeros(3,1); R = P; F1 = P; nE = P;
for k = 1:3
    [P(k), R(k), F1(k)] = edgeScore(Es{k}, E_ref, 2);
    nE(k) = nnz(Es{k});
end
T = table(stages, nE, round(100*P,1), round(100*R,1), round(F1,3), ...
    'VariableNames', {'Stage', 'EdgePixels', 'Precision_pct', 'Recall_pct', 'F1'});
fprintf('\nReference edge pixels (clean photo): %d\n', nnz(E_ref));
disp(T);
writetable(T, 'results/edge_scores.csv');

psnr_deg = psnr(I_deg, I_lowc);  psnr_den = psnr(I_filt, I_lowc);
fprintf('Denoising, PSNR vs noise-free low-contrast image: %.2f dB -> %.2f dB\n', psnr_deg, psnr_den);

fid = fopen('results/metrics.md', 'w');
fprintf(fid, 'Image: `%s` (%d x %d). Reference edge pixels: %d\n\n', MY_IMAGE, M, N, nnz(E_ref));
fprintf(fid, '| Stage | Edge pixels | Precision | Recall | F1 |\n|---|---|---|---|---|\n');
for k = 1:3
    fprintf(fid, '| %s | %d | %.1f %% | %.1f %% | %.3f |\n', stages(k), nE(k), 100*P(k), 100*R(k), F1(k));
end
fprintf(fid, '\nDenoising PSNR (vs noise-free low-contrast image): %.2f dB -> %.2f dB\n', psnr_deg, psnr_den);
fclose(fid);

%% 7) Report
% See README.md.

%% Local function
function [P, R, F1] = edgeScore(E, Eref, tol)
    % Precision: share of detected edge pixels that lie within tol px of a true edge
    % Recall:    share of true edge pixels that have a detected edge within tol px
    se = strel('disk', tol);
    P = nnz(E & imdilate(Eref, se)) / max(nnz(E), 1);
    R = nnz(Eref & imdilate(E, se)) / max(nnz(Eref), 1);
    F1 = 2*P*R / max(P + R, eps);
end
