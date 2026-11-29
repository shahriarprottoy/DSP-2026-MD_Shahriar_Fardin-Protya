%% Lab 2: 2D Convolution & FIR Filters (Blur, Sharpen, Edges)
% Author: MD Shahriar Fardin Protya
% Course: Digital Signal Processing, Savonia UAS
%
% Based on the lab template. Additions: every figure is saved to results/,
% the high-frequency mask is shifted by +0.5 so negative values are visible,
% and extra evidence for the reflections: frequency responses (box vs
% Gaussian), a timing test (separable vs full 2D), a non-symmetric kernel
% for the correlation/convolution test, and zoomed boundary comparisons.

close all; clear; clc;
if ~exist('results', 'dir'), mkdir('results'); end
fprintf('MATLAB version: %s\n', version);

if exist('peppers.png','file')
    I0 = imread('peppers.png');
else
    I0 = repmat(imread('cameraman.tif'),1,1,3);
end
I = im2double(rgb2gray(I0));
fprintf('Image size: %d x %d\n', size(I,1), size(I,2));

%% 1) Delta image & impulse response
delta = zeros(101,101); delta(51,51) = 1;
h_avg = ones(3,3)/9;
H_vis = conv2(delta, h_avg, 'same');
f = figure; imagesc(H_vis(46:56, 46:56)); axis image off; colorbar;
title('Impulse response of 3x3 average (zoom on centre)');
exportgraphics(f, 'results/1_impulse_response.png');
fprintf('Impulse response: %d non-zero pixels, each = %.4f (1/9), sum = %.2f\n', ...
        nnz(H_vis), max(H_vis(:)), sum(H_vis(:)));

%% 2) Low-pass: box vs Gaussian, separability
h_box3 = ones(3,3)/9;
h_box7 = ones(7,7)/49;
sigma = 1.2;
g1d = fspecial('gaussian',[1 7], sigma);
h_gauss = g1d'*g1d;     % separable: outer product of two 1D kernels
I_box3  = imfilter(I, h_box3,  'replicate');
I_box7  = imfilter(I, h_box7,  'replicate');
I_gauss = imfilter(I, h_gauss, 'replicate');
f = figure('Position', [50 50 1400 330]);
montage({I, I_box3, I_box7, I_gauss},'Size',[1 4]);
title('Original | Box 3x3 | Box 7x7 | Gaussian (separable)');
exportgraphics(f, 'results/2_lowpass.png');

% Frequency response: box 7x7 vs Gaussian 7x7 (horizontal slice through the centre)
[Hb, fx, fy] = freqz2(h_box7, 64, 64);
Hg = freqz2(h_gauss, 64, 64);
mid = 33;   % row where fy = 0
f = figure('Position', [50 50 1100 400]);
subplot(1,2,1);
plot(fx(mid:end), 20*log10(abs(Hb(mid, mid:end)) + 1e-6), 'r', 'LineWidth', 1.5); hold on;
plot(fx(mid:end), 20*log10(abs(Hg(mid, mid:end)) + 1e-6), 'b', 'LineWidth', 1.5); hold off;
grid on; ylim([-80 5]);
xlabel('Normalized horizontal frequency (1 = Nyquist)'); ylabel('Magnitude (dB)');
title('Frequency response (slice at f_y = 0)'); legend('Box 7x7', 'Gaussian 7x7, \sigma = 1.2', 'Location', 'southwest');
subplot(1,2,2);
imagesc(fx, fy, 20*log10(abs(Hb) + 1e-6), [-60 0]); axis image; colorbar;
xlabel('f_x'); ylabel('f_y'); title('Box 7x7: 2D magnitude (dB), note the side lobes');
exportgraphics(f, 'results/2_frequency_response.png');

% Separability: same result, fewer operations
I_sep = imfilter(imfilter(I, g1d, 'replicate'), g1d', 'replicate');
fprintf('\nSeparable vs 2D Gaussian: max difference %.2g\n', max(abs(I_sep(:) - I_gauss(:))));
gBig = fspecial('gaussian', [1 31], 5); hBig = gBig' * gBig;            % bigger kernel for a clear timing
t2D  = timeit(@() imfilter(I, hBig, 'replicate'));
tSep = timeit(@() imfilter(imfilter(I, gBig, 'replicate'), gBig', 'replicate'));
fprintf('31x31 Gaussian: full 2D %.2f ms, separable %.2f ms (%.1fx faster)\n', 1000*t2D, 1000*tSep, t2D/tSep);
fprintf('Multiplications per pixel: 7x7 -> 49 vs 2x7 = 14; 31x31 -> 961 vs 62\n');

%% 3) Unsharp masking (sharpen)
I_blur = imfilter(I, h_gauss, 'replicate');
mask = I - I_blur;     % high-frequency
gain = 1.0;
I_sharp = max(min(I + gain*mask,1),0);
f = figure('Position', [50 50 1400 330]);
montage({I, I_blur, mask + 0.5, I_sharp},'Size',[1 4]);   % +0.5 so negative mask values are visible
title('Original | Blur | High-freq mask (+0.5) | Sharpened');
exportgraphics(f, 'results/3_unsharp.png');

r = 150:249; c = 200:299;    % zoom for a closer look
f = figure('Position', [50 50 900 330]);
montage({I(r,c), I_sharp(r,c)}, 'Size', [1 2]);
title('Zoom: original | sharpened');
exportgraphics(f, 'results/3_unsharp_zoom.png');
fprintf('\nUnsharp: mask range [%.2f, %.2f]; %.2f %% of pixels clipped\n', ...
        min(mask(:)), max(mask(:)), 100*mean(I(:)+mask(:) < 0 | I(:)+mask(:) > 1));

%% 4) Edges: Sobel & Laplacian
h_sobel_x = fspecial('sobel');
h_sobel_y = h_sobel_x';
Gx = imfilter(I, h_sobel_x, 'replicate');
Gy = imfilter(I, h_sobel_y, 'replicate');
Gmag = hypot(Gx, Gy);
h_lap = fspecial('laplacian', 0.2);
I_lap = imfilter(I, h_lap, 'replicate');
f = figure('Position', [50 50 1400 330]);
montage({mat2gray(Gx), mat2gray(Gy), mat2gray(Gmag), mat2gray(I_lap)},'Size',[1 4]);
title('Sobel Gx | Sobel Gy | Gradient magnitude | Laplacian');
exportgraphics(f, 'results/4_edges.png');
disp('Sobel kernel (fspecial):'); disp(h_sobel_x);

%% 5) Correlation vs convolution (kernel flip)
C1 = conv2(I, h_box3, 'same');
C2 = imfilter(I, h_box3, 'conv', 'same');   % 'conv' flips internally
diff_val = max(abs(C1(:)-C2(:)));
fprintf('\nMax difference (conv2 vs imfilter with conv), box 3x3: %g\n', diff_val);

% The box is symmetric, so flipping changes nothing. A Sobel kernel is not:
S_conv = conv2(I, h_sobel_x, 'same');              % convolution (flipped kernel)
S_corr = imfilter(I, h_sobel_x, 'corr', 'same');   % correlation (imfilter default)
fprintf('Sobel: max |conv - corr| = %.3f, and conv = -corr: max |conv + corr| = %.2g\n', ...
        max(abs(S_conv(:) - S_corr(:))), max(abs(S_conv(:) + S_corr(:))));

%% 6) Boundary handling
I_rep = imfilter(I, h_box7, 'replicate');
I_sym = imfilter(I, h_box7, 'symmetric');
I_cir = imfilter(I, h_box7, 'circular');
I_zero = imfilter(I, h_box7, 0);      % zero padding (imfilter default), for comparison
f = figure('Position', [50 50 1200 330]);
montage({I_rep, I_sym, I_cir},'Size',[1 3]);
title('Boundary: replicate | symmetric | circular');
exportgraphics(f, 'results/6_boundary.png');

% With a 7x7 kernel only a 3-pixel border changes, so zoom on the top-left
% corner and use a large 31x31 box to make the effect clearly visible
h_box31 = ones(31)/31^2; z = 1:60;
B = {imfilter(I,h_box31,0), imfilter(I,h_box31,'replicate'), imfilter(I,h_box31,'symmetric'), imfilter(I,h_box31,'circular')};
f = figure('Position', [50 50 1300 340]);
montage(cellfun(@(x) x(z,z), B, 'UniformOutput', false), 'Size', [1 4]);
title('Top-left corner, 31x31 box: zero | replicate | symmetric | circular');
exportgraphics(f, 'results/6_boundary_corner_zoom.png');

modes = {'zero', 'replicate', 'symmetric', 'circular'};
fprintf('\nBoundary modes (7x7 box): mean |difference from replicate| in the 3-pixel border\n');
Bs = {I_zero, I_rep, I_sym, I_cir};
border = true(size(I)); border(4:end-3, 4:end-3) = false;
for k = 1:4
    d = abs(Bs{k} - I_rep);
    fprintf('  %-9s border %.4f | interior max %.2g\n', modes{k}, mean(d(border)), max(max(d(~border))));
end

%% 7) Reflections
% See README.md.
