%% Hybrid Traditional + AI Pipeline
% Author: MD Shahriar Fardin Protya
% Course: Digital Signal Processing, Savonia UAS
%
% Based on the given code. Changes and additions:
% - The AI classifies BOTH the original image and the segmented versions, so
%   the hybrid pipeline can actually be compared with "AI only".
% - K-Means cluster numbers are arbitrary, so BOTH clusters are tested
%   (instead of assuming the object is cluster 2), plus a cropped version.
% - Uses imagePretrainedNetwork/minibatchpredict (current MATLAB) and falls
%   back to squeezenet/classify on older versions.
% - Top-5 predictions, fixed random seed, all figures saved to results/.

close all; clear; clc;
if ~exist('results', 'dir'), mkdir('results'); end
fprintf('MATLAB version: %s\n', version);
rng(0);                                     % K-Means uses random starts

%% Section 1: Load image and AI network
targetImage = imread('peppers.png');
disp('Loading pre-trained AI network (SqueezeNet)...');
try
    [net, classNames] = imagePretrainedNetwork("squeezenet");   % R2024a and newer
    useNewAPI = true;
catch
    net = squeezenet;                                             % older releases
    classNames = net.Layers(end).Classes;
    useNewAPI = false;
end
inputSize = net.Layers(1).InputSize;
fprintf('Network loaded (%s API). Input size: %d x %d x %d, %d classes\n', ...
        string(ifelse(useNewAPI, "new", "old")), inputSize(1), inputSize(2), inputSize(3), numel(classNames));

%% Section 2: Traditional method (colour segmentation using K-Means)
disp('Applying traditional color segmentation (K-Means)...');
imgLab = rgb2lab(targetImage);
ab = im2single(imgLab(:,:,2:3));            % colour only (a*, b*), not brightness
pixelLabels = imsegkmeans(ab, 2);           % cluster into 2 colour groups

masks = cell(1,2); isolated = cell(1,2);
[H, W] = size(pixelLabels);
border = false(H, W); border([1 end], :) = true; border(:, [1 end]) = true;
borderFrac = zeros(1,2);
for k = 1:2
    m = bwareaopen(pixelLabels == k, 200);   % small clean-up: drop specks under 200 px
    masks{k} = m;
    iso = targetImage; iso(repmat(~m, 1, 1, 3)) = 0;
    isolated{k} = iso;
    borderFrac(k) = mean(m(border));
    fprintf('Cluster %d: %.1f %% of the image, touches %.0f %% of the image border\n', ...
            k, 100*mean(m(:)), 100*borderFrac(k));
end
% The "object" cluster is the one that touches the image border least
% (the background runs to the edges); K-Means numbers clusters arbitrarily
[~, obj] = min(borderFrac);
fprintf('Object cluster chosen automatically: %d\n', obj);

% Largest single object in that cluster (connected components) and its box
objMask = bwareafilt(masks{obj}, 1);
st = regionprops(objMask, 'BoundingBox');
bb = st.BoundingBox;
pad = 0.15 * max(bb(3:4));                    % small margin around the object
bbPad = [bb(1:2) - pad, bb(3:4) + 2*pad];
cropMasked = imcrop(isolated{obj}, bb);       % object only, black background
cropPhoto  = imcrop(targetImage, bbPad);      % same place, real photo (no masking)

f = figure('Name', 'Hybrid Pipeline Images', 'Position', [50 50 1300 650]);
tiledlayout(2, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
nexttile; imshow(targetImage); title('Original image');
nexttile; imshow(labeloverlay(targetImage, pixelLabels)); title('K-Means clusters (a*b* colour)');
nexttile; imshow(targetImage); hold on;
visboundaries(objMask, 'Color', 'y'); rectangle('Position', bbPad, 'EdgeColor', 'c', 'LineWidth', 2); hold off;
title('Largest object + crop box');
nexttile; imshow(isolated{1}); title('Isolated: cluster 1');
nexttile; imshow(isolated{2}); title('Isolated: cluster 2');
nexttile; imshow(cropPhoto); title('Crop of the real photo around the object');
exportgraphics(f, 'results/1_segmentation.png', 'Resolution', 150);

%% Section 3: AI method (classification of each input)
disp('Running AI classification...');
inputs = {targetImage, isolated{1}, isolated{2}, cropMasked, cropPhoto};
labels = ["Original (AI only)"; "Cluster 1 on black (hybrid)"; "Cluster 2 on black (hybrid)"; ...
          "Largest object on black, cropped (hybrid)"; "Real photo cropped around object (hybrid)"];

rows = strings(0,1); fid = fopen('results/predictions.md', 'w');
fprintf(fid, '| Input | Top-1 class | Confidence | Top-5 (confidence) | "bell pepper" score |\n|---|---|---|---|---|\n');
f = figure('Name', 'AI inputs', 'Position', [50 50 1400 420]);
tiledlayout(1, numel(inputs), 'TileSpacing', 'compact', 'Padding', 'compact');
fprintf('\n--- Hybrid Pipeline Results ---\n');
for k = 1:numel(inputs)
    X = imresize(inputs{k}, inputSize(1:2));      % 227 x 227 x 3
    p = getScores(net, X, useNewAPI);
    [ps, idx] = sort(p, 'descend');
    top5 = strjoin(arrayfun(@(j) sprintf('%s (%.1f%%)', string(classNames(idx(j))), 100*ps(j)), 1:5, 'UniformOutput', false), ', ');
    bp = find(string(classNames) == "bell pepper");
    bpScore = 0; if ~isempty(bp), bpScore = p(bp); end
    fprintf('%-32s -> %-20s %6.2f %%   | bell pepper %.2f %%\n', labels(k), string(classNames(idx(1))), 100*ps(1), 100*bpScore);
    fprintf('    top-5: %s\n', top5);
    fprintf(fid, '| %s | %s | %.1f %% | %s | %.1f %% |\n', labels(k), string(classNames(idx(1))), 100*ps(1), top5, 100*bpScore);
    nexttile; imshow(X);
    title(sprintf('%s\n%s (%.1f%%)', labels(k), string(classNames(idx(1))), 100*ps(1)), 'FontSize', 9);
end
fclose(fid);
exportgraphics(f, 'results/2_ai_inputs_and_predictions.png', 'Resolution', 150);

%% Local functions
function p = getScores(net, X, useNewAPI)
    if useNewAPI
        p = minibatchpredict(net, single(X));    % softmax probabilities, 1 x 1000
    else
        [~, p] = classify(net, X);
    end
    p = double(p(:))';
end

function out = ifelse(c, a, b)
    if c, out = a; else, out = b; end
end
