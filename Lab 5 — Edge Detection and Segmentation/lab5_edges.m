%% Lab 5: Edge Detection and Segmentation
% Author: MD Shahriar Fardin Protya
% Course: Digital Signal Processing, Savonia UAS
%
% Based on the lab template. Additions: every figure is saved to results/,
% edge-pixel counts and thresholds are printed, a zoom compares all four
% detectors, a high-pass (FFT) image shows that edges are high frequencies,
% and the Otsu threshold is drawn on the histogram.

close all; clear; clc;
if ~exist('results', 'dir'), mkdir('results'); end
fprintf('MATLAB version: %s\n', version);

I = im2double(rgb2gray(imread('peppers.png')));

%% 0) Edges = high frequencies
% Remove the low frequencies with a Gaussian high-pass in the frequency
% domain: what is left is concentrated on the edges.
[M, N] = size(I);
[u, v] = meshgrid(-floor(N/2):ceil(N/2)-1, -floor(M/2):ceil(M/2)-1);
H_hp = 1 - exp(-(u.^2 + v.^2) / (2*15^2));
I_hp = real(ifft2(ifftshift(H_hp .* fftshift(fft2(I)))));
f = figure('Position', [50 50 1300 380]);
montage({I, mat2gray(abs(I_hp)), edge(I, 'Canny', [0.05 0.2])}, 'Size', [1 3]);
title('Original | |High-pass (FFT)| | Canny edges');
exportgraphics(f, 'results/0_edges_high_frequency.png');

%% 1) Basic derivative filters (Sobel, Prewitt)
[edges_sobel, tS]   = edge(I,'Sobel');
[edges_prewitt, tP] = edge(I,'Prewitt');
f = figure('Position', [50 50 1100 420]);
montage({edges_sobel, edges_prewitt},'Size',[1 2]);
title('Sobel | Prewitt edges');
exportgraphics(f, 'results/1_sobel_prewitt.png');

%% 2) Canny detector (multi-stage)
edges_canny = edge(I,'Canny',[0.05 0.2]);
f = figure; imshow(edges_canny); title('Canny edges, thresholds [0.05 0.2]');
exportgraphics(f, 'results/2_canny.png');

%% 3) Laplacian of Gaussian (LoG)
[edges_log, tL] = edge(I,'log');
f = figure; imshow(edges_log); title('Laplacian of Gaussian edges');
exportgraphics(f, 'results/3_log.png');

fprintf('\nEdge pixels (nnz) and automatic thresholds:\n');
fprintf('  Sobel   : %6d  (threshold %.4f)\n', nnz(edges_sobel), tS);
fprintf('  Prewitt : %6d  (threshold %.4f)\n', nnz(edges_prewitt), tP);
fprintf('  Canny   : %6d  (thresholds 0.05 / 0.20)\n', nnz(edges_canny));
fprintf('  LoG     : %6d  (threshold %.4f)\n', nnz(edges_log), tL);

% Connected edge segments: fewer, longer segments = more continuous edges
cnt = @(E) max(bwlabel(E, 8), [], 'all');
fprintf('Number of separate edge segments: Sobel %d | Prewitt %d | Canny %d | LoG %d\n', ...
        cnt(edges_sobel), cnt(edges_prewitt), cnt(edges_canny), cnt(edges_log));

% Zoom: same region for all four detectors
r = 150:269; c = 200:319;
f = figure('Position', [50 50 1400 400]);
montage({I(r,c), edges_sobel(r,c), edges_prewitt(r,c), edges_canny(r,c), edges_log(r,c)}, 'Size', [1 5]);
title('Zoom: original | Sobel | Prewitt | Canny | LoG');
exportgraphics(f, 'results/3_zoom_all_detectors.png');

%% 4) Edge map -> segmentation (Otsu threshold)
level = graythresh(I);          % Otsu method
BW = imbinarize(I,level);
f = figure('Position', [50 50 1100 420]);
montage({I,BW},'Size',[1 2]);
title('Original | Otsu threshold binary mask');
exportgraphics(f, 'results/4_otsu_mask.png');

f = figure('Position', [50 50 700 400]);
imhist(I); hold on;
xline(level, 'r', sprintf('Otsu = %.3f (%d/255)', level, round(255*level)), 'LineWidth', 2);
hold off; title('Histogram with Otsu threshold');
exportgraphics(f, 'results/4_otsu_histogram.png');
fprintf('\nOtsu level: %.4f (= %d on 0-255); %.1f %% of pixels above it\n', level, round(255*level), 100*mean(BW(:)));
[~, em] = graythresh(I);
fprintf('Otsu effectiveness metric: %.3f (1 = perfectly two-class histogram)\n', em);

%% 5) Label and visualize regions
[L,num] = bwlabel(BW);
RGB = label2rgb(L, 'jet', 'k', 'shuffle');
f = figure; imshow(RGB); title(['Labeled regions: ',num2str(num)]);
exportgraphics(f, 'results/5_labels.png');

% Many labels are tiny specks: clean them for comparison
BWc = bwareaopen(BW, 100);
[Lc, numc] = bwlabel(BWc);
st = regionprops(L, 'Area'); areas = [st.Area];
fprintf('\nRegions: %d in total, %d smaller than 100 px; after bwareaopen(BW,100): %d\n', ...
        num, nnz(areas < 100), numc);
f = figure; imshow(label2rgb(Lc, 'jet', 'k', 'shuffle'));
title(sprintf('Labeled regions after removing < 100 px: %d', numc));
exportgraphics(f, 'results/5_labels_cleaned.png');

%% 6) Reflections
% See README.md.
