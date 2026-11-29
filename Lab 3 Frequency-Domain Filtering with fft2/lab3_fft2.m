%% Lab 3: Frequency-Domain Filtering with fft2
% Author: MD Shahriar Fardin Protya
% Course: Digital Signal Processing, Savonia UAS
%
% Based on the lab template. Additions: every figure is saved to results/,
% the filter masks and a zoom on the ringing are shown, and Section 5 adds a
% correctly MATCHED comparison: the template's frequency Gaussian
% (sigma = 20 frequency bins) is not the same filter as the spatial Gaussian
% (sigma = 1.2 pixels), so the template's two images are not expected to match.

close all; clear; clc;
if ~exist('results', 'dir'), mkdir('results'); end
fprintf('MATLAB version: %s\n', version);

if exist('peppers.png','file')
    I0 = imread('peppers.png');
else
    I0 = repmat(imread('cameraman.tif'),1,1,3);
end
I = im2double(rgb2gray(I0));
[M,N] = size(I);
fprintf('Image size: %d x %d\n', M, N);

%% 1) Magnitude spectrum (log-scale)
F = fft2(I);
Fshift = fftshift(F);
S = log(1 + abs(Fshift));
f = figure('Position', [50 50 1100 400]);
subplot(1,3,1); imshow(I,[]); title('Image');
subplot(1,3,2); imshow(log(1 + abs(F)),[]); title('Log-magnitude, NOT shifted (DC in corners)');
subplot(1,3,3); imshow(S,[]); title('Log-magnitude spectrum (centered)');
exportgraphics(f, 'results/1_spectrum.png');

%% 2) Ideal & Gaussian Low-pass in frequency
[u,v] = meshgrid( (-floor(N/2)) : (ceil(N/2)-1), (-floor(M/2)) : (ceil(M/2)-1) );
D = sqrt(u.^2 + v.^2);
D0 = 40;                          % cutoff radius (frequency bins)
H_ideal_LP = double(D <= D0);     % ideal circular LP
sigma = 20;
H_gauss_LP = exp(-(D.^2) / (2*sigma^2));

f = figure('Position', [50 50 1100 380]);
subplot(1,3,1); imshow(H_ideal_LP, []); title('Ideal LP mask (D_0 = 40)');
subplot(1,3,2); imshow(H_gauss_LP, []); title('Gaussian LP mask (\sigma = 20)');
subplot(1,3,3);
plot(u(floor(M/2)+1,:), H_ideal_LP(floor(M/2)+1,:), 'r', u(floor(M/2)+1,:), H_gauss_LP(floor(M/2)+1,:), 'b', 'LineWidth', 1.5);
grid on; xlim([-120 120]); ylim([-0.05 1.1]); xlabel('u (frequency bins)'); ylabel('H');
legend('Ideal', 'Gaussian'); title('Profile through the centre');
exportgraphics(f, 'results/2_filter_masks.png');

%% 3) Apply LP filters in frequency domain
G_ideal = ifft2( ifftshift( H_ideal_LP .* Fshift ) );
G_gauss = ifft2( ifftshift( H_gauss_LP .* Fshift ) );
fprintf('\nLargest imaginary part after ifft2: ideal %.2g, Gaussian %.2g (rounding only)\n', ...
        max(abs(imag(G_ideal(:)))), max(abs(imag(G_gauss(:)))));
f = figure('Position', [50 50 1300 380]);
montage({I, real(G_ideal), real(G_gauss)}, 'Size', [1 3]);
title('Original | Ideal LP | Gaussian LP (ringing vs smooth)');
exportgraphics(f, 'results/3_lowpass.png');

r = 120:219; c = 230:329;          % zoom where strong edges are
f = figure('Position', [50 50 1300 400]);
montage({I(r,c), real(G_ideal(r,c)), real(G_gauss(r,c))}, 'Size', [1 3]);
title('Zoom: original | ideal LP (ripples next to edges) | Gaussian LP');
exportgraphics(f, 'results/3_lowpass_zoom.png');

% Impulse response of the ideal LP: shows the ripples that cause ringing
h_ideal = real(fftshift(ifft2(ifftshift(H_ideal_LP))));
h_gauss = real(fftshift(ifft2(ifftshift(H_gauss_LP))));
row = floor(M/2)+1; cc = floor(N/2)+1 + (-30:30);
f = figure('Position', [50 50 800 380]);
plot(-30:30, h_ideal(row,cc)/max(h_ideal(:)), 'r.-', -30:30, h_gauss(row,cc)/max(h_gauss(:)), 'b.-');
grid on; yline(0, 'k:'); xlabel('Pixel offset'); ylabel('Normalized impulse response');
legend('Ideal LP (oscillating side lobes)', 'Gaussian LP (no side lobes)');
title('Spatial impulse response through the centre');
exportgraphics(f, 'results/3_impulse_responses.png');
fprintf('Ideal LP impulse response: first negative lobe = %.3f of the peak\n', min(h_ideal(row,cc))/max(h_ideal(:)));

%% 4) High-pass via complement
H_gauss_HP = 1 - H_gauss_LP;
G_hp = real( ifft2( ifftshift( H_gauss_HP .* Fshift ) ) );
G_hp = mat2gray(G_hp);
f = figure('Position', [50 50 1000 380]);
montage({I, G_hp}, 'Size', [1 2]);
title('Original | Gaussian High-pass result');
exportgraphics(f, 'results/4_highpass.png');

%% 5) Compare spatial vs frequency-domain Gaussian LP
g1d = fspecial('gaussian',[1 7], 1.2);
I_spatial_gauss = imfilter(I, g1d'*g1d, 'replicate');
f = figure('Position', [50 50 1000 380]);
montage({I_spatial_gauss, real(G_gauss)}, 'Size', [1 2]);
title('Spatial Gaussian LP (\sigma = 1.2 px) | Frequency-domain Gaussian LP (\sigma = 20 bins)');
exportgraphics(f, 'results/5_spatial_vs_freq_template.png');

% Equivalent sigma: a Gaussian with sigma_f bins in frequency is a Gaussian
% with sigma_s = N/(2*pi*sigma_f) pixels in space (different for M and N).
fprintf('\nTemplate frequency Gaussian (sigma = 20 bins) = spatial sigma %.2f px (horizontal), %.2f px (vertical)\n', ...
        N/(2*pi*sigma), M/(2*pi*sigma));
fprintf('Spatial filter used in the template: sigma = 1.2 px -> the two are different filters\n');

% Matched comparison: build the frequency response of the SAME 7x7 spatial kernel
h7 = g1d'*g1d;
H7 = fft2(h7, M, N);                                   % zero-padded kernel, its DFT
G_matched = real(ifft2(F .* H7));
G_matched = circshift(G_matched, [-3 -3]);             % undo the 3-pixel kernel offset
I_spatial_circ = imfilter(I, h7, 'circular');          % FFT filtering is circular
dMatch = abs(G_matched - I_spatial_circ);
dRep   = abs(G_matched - I_spatial_gauss);
fprintf('Matched (same kernel): max |freq - spatial circular| = %.2g\n', max(dMatch(:)));
fprintf('Matched vs spatial replicate: interior max %.2g, border max %.3f\n', ...
        max(max(dRep(4:end-3,4:end-3))), max(dRep(:)));

f = figure('Position', [50 50 1300 380]);
montage({I_spatial_gauss, G_matched, mat2gray(dRep)}, 'Size', [1 3]);
title('Spatial Gaussian | Same kernel via fft2 | |difference| (only at the borders)');
exportgraphics(f, 'results/5_spatial_vs_freq_matched.png');

% Speed: when is FFT filtering faster?
fprintf('\nTiming, box kernel of size k x k on a %d x %d image:\n', M, N);
for k = [7 31 101]
    h = ones(k)/k^2;
    tSp = timeit(@() imfilter(I, h, 'circular'));
    tFr = timeit(@() real(ifft2(F .* fft2(h, M, N))));
    fprintf('  k = %3d: spatial %7.2f ms | frequency %6.2f ms\n', k, 1000*tSp, 1000*tFr);
end

%% 6) Reflections
% See README.md.
