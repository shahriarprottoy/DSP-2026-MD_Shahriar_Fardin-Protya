%% Lab 1: Image as a 2D Signal (Sampling, Quantization, Histograms, Enhancement)
% Author: MD Shahriar Fardin Protya
% Course: Digital Signal Processing, Savonia UAS
%
% Based on the lab template. Changes: fixed the fprintf line (min/max),
% added saving of every figure to results/, a few printed numbers, and the
% optional moire demo (Section 5) with a synthetic test pattern.

close all; clear; clc;
if ~exist('results', 'dir'), mkdir('results'); end
fprintf('MATLAB version: %s\n', version);

%% 0) Load and inspect an image
if exist('peppers.png','file')
    I_rgb = imread('peppers.png'); imgName = 'peppers.png';
else
    I_rgb = repmat(imread('cameraman.tif'),1,1,3); imgName = 'cameraman.tif';  % fallback
end
f = figure; imshow(I_rgb); title(['Original RGB: ' imgName], 'Interpreter', 'none');
exportgraphics(f, 'results/0_original_rgb.png');

% Convert to grayscale (luminance)
if size(I_rgb,3)==3
    I = rgb2gray(I_rgb);
else
    I = I_rgb;
end
f = figure; imshow(I); title('Grayscale');
exportgraphics(f, 'results/0_grayscale.png');

% Basic info  (fixed: min(I(:)) and max(I(:)))
fprintf('Image: %s\n', imgName);
fprintf('Class: %s | Range: [%g, %g] | Size: %d x %d\n', class(I), ...
        double(min(I(:))), double(max(I(:))), size(I,1), size(I,2));

%% 1) Quantization and dynamic range
I8 = I;                                 % 8-bit (0..255)
I6 = uint8(floor(double(I)/4)*4);       % ~6 bits (step 4)
I4 = uint8(floor(double(I)/16)*16);     % ~4 bits (step 16)
f = figure('Position', [50 50 1200 380]);
montage({I8,I6,I4},'Size',[1 3]);
title('Quantization: 8-bit vs ~6-bit vs ~4-bit');
exportgraphics(f, 'results/1_quantization.png');

fprintf('\nQuantization: unique grey levels  8-bit: %d | 6-bit: %d | 4-bit: %d\n', ...
        numel(unique(I8)), numel(unique(I6)), numel(unique(I4)));
fprintf('Max quantization error: 6-bit %d, 4-bit %d grey levels\n', ...
        max(abs(double(I(:))-double(I6(:)))), max(abs(double(I(:))-double(I4(:)))));

% Zoom on a smooth area, where banding is easiest to see
rows = round(size(I,1)*0.05) + (1:120); cols = round(size(I,2)*0.05) + (1:120);
f = figure('Position', [50 50 1200 380]);
montage({I8(rows,cols), I6(rows,cols), I4(rows,cols)}, 'Size', [1 3]);
title('Zoom: 8-bit vs ~6-bit vs ~4-bit (banding / posterization)');
exportgraphics(f, 'results/1_quantization_zoom.png');

%% 2) Histogram and contrast stretching
f = figure('Position', [50 50 1000 380]);
subplot(1,2,1); imhist(I); title('Histogram (original)');
I_norm = mat2gray(I);                       % scales to [0,1]
I_stretch = imadjust(I,[0.2 0.8],[0 1]);    % stretch mid-range
subplot(1,2,2); imhist(I_stretch); title('Histogram (stretched)');
exportgraphics(f, 'results/2_histograms.png');

f = figure('Position', [50 50 1200 380]);
montage({I, im2uint8(I_norm), im2uint8(I_stretch)},'Size',[1 3]);
title('Original | Normalized | Contrast-stretched');
exportgraphics(f, 'results/2_contrast_stretching.png');

fprintf('\nContrast: std original %.1f | stretched %.1f grey levels\n', std(double(I(:))), std(double(I_stretch(:))));
fprintf('Pixels clipped by stretching: %.1f %% to 0, %.1f %% to 255\n', ...
        100*mean(I(:) <= 0.2*255), 100*mean(I(:) >= 0.8*255));

%% 3) Gamma correction (nonlinear amplitude scaling)
I_gamma_low  = imadjust(I,[],[],0.6);   % gamma < 1 brightens
I_gamma_high = imadjust(I,[],[],1.6);   % gamma > 1 darkens
f = figure('Position', [50 50 1200 380]);
montage({I,I_gamma_low,I_gamma_high},'Size',[1 3]);
title('Gamma: original | gamma=0.6 | gamma=1.6');
exportgraphics(f, 'results/3_gamma.png');

% Transfer curves: linear stretching vs nonlinear gamma
x = linspace(0,1,256);
f = figure('Position', [50 50 600 450]);
plot(x, x, 'k--', x, x.^0.6, 'b', x, x.^1.6, 'r', ...
     x, min(max((x-0.2)/0.6,0),1), 'g', 'LineWidth', 1.5);
grid on; axis square; xlabel('Input intensity'); ylabel('Output intensity');
legend('Identity','Gamma 0.6 (brightens)','Gamma 1.6 (darkens)','Linear stretch [0.2 0.8]','Location','southeast');
title('Intensity mapping curves');
exportgraphics(f, 'results/3_mapping_curves.png');

fprintf('\nMean intensity: original %.1f | gamma 0.6 %.1f | gamma 1.6 %.1f\n', ...
        mean(double(I(:))), mean(double(I_gamma_low(:))), mean(double(I_gamma_high(:))));

%% 4) Sampling and aliasing (downsample then upsample)
scale = 0.1;                                        % 10% of size
I_small = imresize(I, scale, 'nearest');            % naive sampling
I_back  = imresize(I_small, size(I), 'nearest');
f = figure('Position', [50 50 1200 380]);
montage({I, I_small, I_back}, 'Size', [1 3]);
title('Original | Aggressively downsampled | Upscaled back (aliasing artifacts)');
exportgraphics(f, 'results/4_sampling.png');
fprintf('\nDownsampled size: %d x %d (from %d x %d)\n', size(I_small,1), size(I_small,2), size(I,1), size(I,2));

%% 5) OPTIONAL: Moire demo
% Synthetic zone plate: rings whose spatial frequency increases towards the
% edges. Downsampling by 4 with 'nearest' (no filter) vs with MATLAB's
% default anti-aliasing filter ('bicubic' with Antialiasing on).
N = 512; [X, Y] = meshgrid(linspace(-1, 1, N));
Z = uint8(255 * (0.5 + 0.5*cos(120*pi*(X.^2 + Y.^2))));
Z_naive = imresize(Z, 0.25, 'nearest');
Z_aa    = imresize(Z, 0.25);                     % low-pass filtered before sampling
f = figure('Position', [50 50 1200 400]);
montage({Z, imresize(Z_naive, [N N], 'nearest'), imresize(Z_aa, [N N], 'nearest')}, 'Size', [1 3]);
title('Zone plate | 1/4 nearest (moire) | 1/4 with anti-aliasing');
exportgraphics(f, 'results/5_moire_zoneplate.png');

%% 6) Short reflections
% See README.md.
