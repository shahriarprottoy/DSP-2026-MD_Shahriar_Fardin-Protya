%% Tire Stud Detector
% Author: MD Shahriar Fardin Protya
% Course: Digital Signal Processing, Savonia UAS
%
% Detects metal studs on a tire using image preprocessing and
% connected-component analysis, then classifies the tire as
% STUDDED or NON-STUDDED.
%
% Idea: the tire is dark on a light background. Studs are small, bright,
% round spots INSIDE the dark tire area.

clear; clc; close all;

imageFiles = {'studded_tire.jpeg', 'summer_tire.jpg'};

for i = 1:numel(imageFiles)

    % ---------- 1) Read & resize ----------
    if ~isfile(imageFiles{i})
        error('File "%s" not found. Check the file name and current folder.', imageFiles{i});
    end
    I = imread(imageFiles{i});
    I = imresize(I, [NaN 800]);     % Same width (800 px) for both images,
                                    % so the stud size limits work for both

    % ---------- 2) Convert to grayscale ----------
    if size(I, 3) == 3
        Igray = rgb2gray(I);
    else
        Igray = I;
    end
    Igray = im2double(Igray);       % Values from 0 (black) to 1 (white)

    % ---------- 3) Create tire mask ----------
    % The tire is darker than the white background. Otsu's method
    % (graythresh) picks the threshold between dark and bright automatically.
    tireThr  = graythresh(Igray);
    tireMask = Igray < tireThr;
    tireMask = imfill(tireMask, 'holes');           % Studs are holes -> fill them
    tireMask = bwareaopen(tireMask, 500);           % Remove small dark objects
    tireMask = bwareafilt(tireMask, 1);             % Keep only the largest object (the tire)
    tireMask = imerode(tireMask, strel('disk', 12)); % Shrink to ignore the bright
                                                     % edge at the tire border
    tireArea = nnz(tireMask);

    % ---------- 4) Candidate studs ----------
    % Smooth first to reduce pixel noise
    Ismooth = imgaussfilt(Igray, 1);

    % Top-hat filter: keeps small bright details and removes the slowly
    % changing tire brightness. Studs become bright dots on a dark background.
    Itop = imtophat(Ismooth, strel('disk', 7));

    % Bright threshold chosen from the tire itself:
    % pixels much brighter than normal tire pixels = possible studs
    vals = Itop(tireMask);
    brightThr = mean(vals) + 4*std(vals);

    % Metal studs are also almost white in the original image,
    % while reflections on rubber are only light grey
    minBrightness = 0.5;

    cand = (Itop > brightThr) & (Ismooth > minBrightness) & tireMask;
    cand = bwareaopen(cand, 3);                 % Remove tiny noise (1-2 pixels)
    cand = imopen(cand, strel('disk', 1));      % Remove thin lines / sharp noise
    cand = imfill(cand, 'holes');               % Make studs solid

    % ---------- 5) Connected components ----------
    CC = bwconncomp(cand);
    stats = regionprops(CC, 'Area', 'Perimeter', 'Eccentricity');

    % ---------- 6) Filter candidates ----------
    studMask = false(size(cand));
    studCount = 0;

    % Limits for one stud (image width = 800 px):
    minA = 8;      % min area of a stud (pixels) - smaller blobs are noise
    maxA = 120;    % max area of a stud (pixels)
    minCirc = 0.6; % minimum circularity (1 = perfect circle)
    maxEcc = 0.85; % maximum eccentricity (0 = circle, 1 = line)

    for k = 1:numel(stats)
        A = stats(k).Area;
        P = stats(k).Perimeter;
        circ = 4*pi*A / max(P, eps)^2;          % Circularity = 4*pi*Area/Perimeter^2
        ecc = stats(k).Eccentricity;

        if A >= minA && A <= maxA && circ >= minCirc && ecc <= maxEcc
            studCount = studCount + 1;
            studMask(CC.PixelIdxList{k}) = true;   % Add this blob to the result
        end
    end

    % ---------- 7) Decision rule ----------
    density = studCount / tireArea * 1e5;       % Studs per 100 000 tire pixels
    % A real studded tire shows many studs (100+ visible here). Reflections
    % on a normal tire can still create a few false dots, so the limit is
    % set well above that.
    minStuds = 40;
    isStudded = (studCount > minStuds);

    fprintf('%s\n', imageFiles{i});
    fprintf('  Tire area       : %d pixels\n', tireArea);
    fprintf('  Tire threshold  : %.3f\n', tireThr);
    fprintf('  Bright threshold: %.3f\n', brightThr);
    fprintf('  Candidates      : %d\n', CC.NumObjects);
    fprintf('  Valid studs     : %d\n', studCount);
    fprintf('  Density         : %.1f studs per 100 000 px\n', density);
    if isStudded
        fprintf('  Result          : STUDDED TIRE\n\n');
    else
        fprintf('  Result          : NON-STUDDED TIRE\n\n');
    end

    % ---------- 8) Visualization ----------
    figure('Name', imageFiles{i}, 'Position', [100 100 1400 500]);
    subplot(1,3,1);
    imshow(I); title(sprintf('Input: %s', imageFiles{i}), 'Interpreter','none');

    subplot(1,3,2);
    imshow(cand); title(sprintf('Candidate studs (binary): %d', CC.NumObjects));

    subplot(1,3,3);
    imshow(I); hold on;
    visboundaries(studMask, 'LineWidth', 0.7);
    visboundaries(tireMask, 'Color', 'y', 'LineWidth', 0.5);   % Tire area outline

    if isStudded
        title(sprintf('STUDDED TIRE (studs: %d)', studCount));
    else
        title(sprintf('NON-STUDDED TIRE (studs: %d)', studCount));
    end
    hold off;

end
