%% Digital Filter Design: Sensor Signal and 50 Hz Audio Hum
% Author: MD Shahriar Fardin Protya
% Course: Digital Signal Processing, Savonia UAS
%
% Part A: FIR vs IIR low-pass filtering of a synthetic sensor signal
% Part B: narrow band-stop (notch) filter to remove a 50 Hz hum from audio
%
% Run the whole script. Figures are saved as PNG files in the current folder.
% Set playAudio = false if you do not want sound to play.

clear; clc; close all;

playAudio = true;       % Play hum-added and filtered audio in Part B

%% Environment info (required in the report)
fprintf('MATLAB version: %s\n', version);
hasSPT = license('test', 'Signal_Toolbox') && ~isempty(ver('signal'));
fprintf('Signal Processing Toolbox available: %d\n\n', hasSPT);
if ~hasSPT
    error('This script needs the Signal Processing Toolbox (fir1, butter, freqz, filtfilt).');
end

%% =====================================================================
%  PART A - Filter a sensor signal
%  =====================================================================

Fs = 1000;                          % Sample rate (Hz)
t = (0:1/Fs:2-1/Fs)';               % 2 s, 2000 samples
rng(7);
clean = sin(2*pi*5*t) + 0.35*sin(2*pi*12*t);                     % Wanted signal
noise = 0.35*sin(2*pi*50*t) + 0.20*sin(2*pi*137*t) + 0.25*randn(size(t));
x = clean + noise;                                               % Measured signal

% ---------- Filter design ----------
fc = 20;                                        % Cutoff (Hz)
bFIR = fir1(60, fc/(Fs/2), 'low');              % FIR, order 60 = 61 taps (Hamming window)
[bIIR, aIIR] = butter(4, fc/(Fs/2), 'low');     % 4th-order Butterworth IIR

% ---------- Zero-phase filtering (offline) ----------
yFIR = filtfilt(bFIR, 1, x);
yIIR = filtfilt(bIIR, aIIR, x);

% ---------- Figure A1: time domain ----------
figA1 = figure('Name', 'A1 Sensor time domain', 'Position', [50 50 1000 700]);

subplot(2,1,1);                                 % Middle of the record
idx = (t >= 0.9) & (t < 1.1);
plot(t(idx), x(idx), 'Color', [0.7 0.7 0.7]); hold on;
plot(t(idx), clean(idx), 'k', 'LineWidth', 2);
plot(t(idx), yFIR(idx), 'b--', 'LineWidth', 1.5);
plot(t(idx), yIIR(idx), 'r-.', 'LineWidth', 1.5); hold off;
grid on; ylim([-2.5 2.5]);
xlabel('Time (s)'); ylabel('Amplitude (a.u.)');
title('Sensor signal, 0.9-1.1 s (middle of record)');
legend('Noisy input', 'Clean reference', 'FIR output', 'IIR output', 'Location', 'eastoutside');

subplot(2,1,2);                                 % Start of the record: edge effects
idx = t < 0.2;
plot(t(idx), x(idx), 'Color', [0.7 0.7 0.7]); hold on;
plot(t(idx), clean(idx), 'k', 'LineWidth', 2);
plot(t(idx), yFIR(idx), 'b--', 'LineWidth', 1.5);
plot(t(idx), yIIR(idx), 'r-.', 'LineWidth', 1.5); hold off;
grid on; ylim([-2.5 2.5]);
xlabel('Time (s)'); ylabel('Amplitude (a.u.)');
title('Sensor signal, 0-0.2 s (start of record: edge effects)');
legend('Noisy input', 'Clean reference', 'FIR output', 'IIR output', 'Location', 'eastoutside');

exportgraphics(figA1, 'A1_sensor_time_domain.png', 'Resolution', 150);

% ---------- Figure A2: magnitude responses ----------
nfft = 8192;
[HF, f] = freqz(bFIR, 1, nfft, Fs);
[HI, ~] = freqz(bIIR, aIIR, nfft, Fs);

figA2 = figure('Name', 'A2 Sensor frequency responses', 'Position', [50 50 1000 500]);
plot(f, 20*log10(abs(HF)), 'b', 'LineWidth', 1.5); hold on;
plot(f, 20*log10(abs(HI)), 'r', 'LineWidth', 1.5);
xline(fc, 'k--', '20 Hz cutoff', 'LineWidth', 1.2);
xline(50, ':', '50 Hz', 'Color', [0.4 0.4 0.4]);
xline(137, ':', '137 Hz', 'Color', [0.4 0.4 0.4]);
yline(-3, 'g:', '-3 dB'); yline(-6, 'm:', '-6 dB'); hold off;
grid on; xlim([0 200]); ylim([-100 5]);
xlabel('Frequency (Hz)'); ylabel('Magnitude (dB)');
title('Single-pass magnitude response (filtfilt applies it twice: dB values double)');
legend('FIR, order 60 (fir1)', 'IIR, 4th-order Butterworth', 'Location', 'southwest');
exportgraphics(figA2, 'A2_sensor_frequency_response.png', 'Resolution', 150);

% Response values at the important frequencies
fCheck = [5 12 20 50 137];
fprintf('PART A - Filter magnitude (single pass / after filtfilt), dB\n');
fprintf('  f (Hz)   FIR single  FIR filtfilt   IIR single  IIR filtfilt\n');
for fk = fCheck
    hF = 20*log10(abs(freqz(bFIR, 1, [fk fk], Fs)));
    hI = 20*log10(abs(freqz(bIIR, aIIR, [fk fk], Fs)));
    fprintf('  %5d   %9.2f   %11.2f   %10.2f   %11.2f\n', fk, hF(1), 2*hF(1), hI(1), 2*hI(1));
end

% ---------- Figure A3: single-sided amplitude spectra ----------
[fA, Pnoisy] = singleSided(x, Fs);
[~, PFIR]    = singleSided(yFIR, Fs);
[~, PIIR]    = singleSided(yIIR, Fs);
[~, Pclean]  = singleSided(clean, Fs);

figA3 = figure('Name', 'A3 Sensor spectra', 'Position', [50 50 1000 500]);
semilogy(fA, Pnoisy, 'Color', [0.6 0.6 0.6], 'LineWidth', 1); hold on;
semilogy(fA, PFIR, 'b', 'LineWidth', 1.2);
semilogy(fA, PIIR, 'r', 'LineWidth', 1.2);
xline([5 12 50 137], 'k:'); hold off;
grid on; xlim([0 200]); ylim([1e-5 2]);
xlabel('Frequency (Hz)'); ylabel('Amplitude (a.u., log scale)');
title('Single-sided amplitude spectrum (\Deltaf = 0.5 Hz); dotted lines at 5, 12, 50, 137 Hz');
legend('Noisy input', 'FIR output', 'IIR output', 'Location', 'northeast');
exportgraphics(figA3, 'A3_sensor_spectra.png', 'Resolution', 150);

fprintf('\nPART A - Spectrum amplitude at each component\n');
fprintf('  f (Hz)    Clean    Noisy      FIR      IIR\n');
for fk = [5 12 50 137]
    k = round(fk*numel(x)/Fs) + 1;              % FFT bin of this frequency
    fprintf('  %5d   %6.4f   %6.4f   %6.4f   %6.4f\n', fk, Pclean(k), Pnoisy(k), PFIR(k), PIIR(k));
end

% ---------- RMSE ----------
rmse = @(y, i) sqrt(mean((y(i) - clean(i)).^2));
all_ = true(size(t));
mid  = (t >= 0.1) & (t < 1.9);                  % Without the first/last 0.1 s
fprintf('\nPART A - RMSE against the clean signal\n');
fprintf('  Signal        Whole record   Without edges (0.1-1.9 s)\n');
fprintf('  Noisy input   %10.4f   %10.4f\n', rmse(x, all_),    rmse(x, mid));
fprintf('  FIR output    %10.4f   %10.4f\n', rmse(yFIR, all_), rmse(yFIR, mid));
fprintf('  IIR output    %10.4f   %10.4f\n', rmse(yIIR, all_), rmse(yIIR, mid));

% ---------- Design comparison ----------
gdF = grpdelay(bFIR, 1, [5 12], Fs);
gdI = grpdelay(bIIR, aIIR, [5 12], Fs);
fprintf('\nPART A - Design comparison\n');
fprintf('  FIR: %d coefficients (b), order %d\n', numel(bFIR), numel(bFIR)-1);
fprintf('  IIR: %d coefficients (%d b + %d a), order %d\n', ...
        numel(bIIR)+numel(aIIR), numel(bIIR), numel(aIIR), numel(aIIR)-1);
fprintf('  Group delay if used causally (filter instead of filtfilt):\n');
fprintf('    FIR: %.1f samples = %.1f ms (same at all frequencies, linear phase)\n', gdF(1), gdF(1)/Fs*1000);
fprintf('    IIR: %.1f samples at 5 Hz, %.1f samples at 12 Hz (varies: nonlinear phase)\n', gdI(1), gdI(2));

%% =====================================================================
%  PART B - Reduce a 50 Hz hum in audio
%  =====================================================================

load handel                         % Provides y (audio) and Fs (8192 Hz)
xClean = y;
FsA = Fs;
tAudio = (0:numel(xClean)-1)'/FsA;
fprintf('\nPART B - Handel: %d samples, Fs = %d Hz, duration %.2f s\n', ...
        numel(xClean), FsA, numel(xClean)/FsA);
assert(FsA > 102, 'Fs must be above 102 Hz to represent 50 Hz with margin.');

xHum = xClean + 0.15*sin(2*pi*50*tAudio);          % Add a known 50 Hz hum

% ---------- Notch (band-stop) filters ----------
edgesN = [49 51];                   % Narrow stop band
edgesW = [45 55];                   % Wide stop band (comparison)
assert(all(edgesW/(FsA/2) < 1), 'Normalized band edges must be below 1.');

[bN, aN] = butter(2, edgesN/(FsA/2), 'stop');
[bW, aW] = butter(2, edgesW/(FsA/2), 'stop');
yAudio = filtfilt(bN, aN, xHum);                   % Narrow notch result
yWide  = filtfilt(bW, aW, xHum);                   % Wide notch result

% ---------- Figure B1: waveform comparison ----------
idx = (tAudio >= 1.0) & (tAudio < 1.1);            % 0.1 s = 5 hum periods
figB1 = figure('Name', 'B1 Audio waveforms', 'Position', [50 50 1000 750]);
lims = [-1 1];
subplot(3,1,1); plot(tAudio(idx), xClean(idx), 'k');
grid on; ylim(lims); xlabel('Time (s)'); ylabel('Amplitude');
title('Clean Handel audio (1.0-1.1 s)');
subplot(3,1,2); plot(tAudio(idx), xHum(idx), 'r');
grid on; ylim(lims); xlabel('Time (s)'); ylabel('Amplitude');
title('With added 50 Hz hum (amplitude 0.15)');
subplot(3,1,3); plot(tAudio(idx), yAudio(idx), 'b'); hold on;
plot(tAudio(idx), xClean(idx), 'k:'); hold off;
grid on; ylim(lims); xlabel('Time (s)'); ylabel('Amplitude');
title('After narrow 49-51 Hz band-stop (dotted = clean reference)');
legend('Filtered', 'Clean', 'Location', 'eastoutside');
exportgraphics(figB1, 'B1_audio_waveforms.png', 'Resolution', 150);

% ---------- Figure B2: spectra around 50 Hz ----------
[fB, Sc] = singleSided(xClean, FsA);
[~,  Sh] = singleSided(xHum,   FsA);
[~,  Sn] = singleSided(yAudio, FsA);
[~,  Sw] = singleSided(yWide,  FsA);

figB2 = figure('Name', 'B2 Audio spectra', 'Position', [50 50 1000 500]);
semilogy(fB, Sh, 'r', 'LineWidth', 1); hold on;
semilogy(fB, Sc, 'k', 'LineWidth', 1.2);
semilogy(fB, Sn, 'b', 'LineWidth', 1);
semilogy(fB, Sw, 'g', 'LineWidth', 1);
xline(50, 'k--', '50 Hz hum'); hold off;
grid on; xlim([0 150]);
xlabel('Frequency (Hz)'); ylabel('Amplitude (log scale)');
title(sprintf('Single-sided amplitude spectrum, 0-150 Hz (\\Deltaf = %.3f Hz)', FsA/numel(xClean)));
legend('Hum added', 'Clean', 'Narrow stop 49-51 Hz', 'Wide stop 45-55 Hz', 'Location', 'northeast');
exportgraphics(figB2, 'B2_audio_spectrum.png', 'Resolution', 150);

% ---------- Figure B3: spectrograms ----------
win = 4096; ovl = 3072; nf = 8192;              % 0.5 s window -> about 2 Hz resolution
figB3 = figure('Name', 'B3 Audio spectrograms', 'Position', [50 50 1100 450]);
sigs = {xClean, xHum, yAudio};
names = {'Clean', 'Hum added', 'Narrow band-stop'};
for k = 1:3
    [S, F, T] = spectrogram(sigs{k}, hann(win), ovl, nf, FsA);
    subplot(1,3,k);
    SdB = 20*log10(abs(S) + eps);
    if k == 1, topdB = max(SdB(:)); end         % Same colour scale for all three
    imagesc(T, F, SdB); axis xy;
    ylim([0 300]); caxis([topdB-80 topdB]); colorbar;
    xlabel('Time (s)'); ylabel('Frequency (Hz)');
    title(names{k});
end
sgtitle('Spectrograms, 0-300 Hz (0.5 s Hann window, magnitude in dB)');
exportgraphics(figB3, 'B3_audio_spectrogram.png', 'Resolution', 150);

% ---------- Figure B4: notch responses ----------
[HN, fN] = freqz(bN, aN, 2^16, FsA);
[HW, ~]  = freqz(bW, aW, 2^16, FsA);
figB4 = figure('Name', 'B4 Notch responses', 'Position', [50 50 1000 450]);
plot(fN, 20*log10(abs(HN)), 'b', 'LineWidth', 1.5); hold on;
plot(fN, 20*log10(abs(HW)), 'g', 'LineWidth', 1.5);
xline(50, 'k--', '50 Hz'); yline(-3, 'm:', '-3 dB'); hold off;
grid on; xlim([30 70]); ylim([-80 5]);
xlabel('Frequency (Hz)'); ylabel('Magnitude (dB)');
title('Band-stop magnitude response (single pass)');
legend('Narrow 49-51 Hz', 'Wide 45-55 Hz', 'Location', 'southwest');
exportgraphics(figB4, 'B4_notch_response.png', 'Resolution', 150);

% ---------- 50 Hz measurement ----------
% Method: project each signal onto a 50 Hz complex exponential over the
% whole recording (a single-frequency DFT). This gives the amplitude of the
% 50 Hz component even though 50 Hz does not fall exactly on an FFT bin.
amp50 = @(s) 2*abs(mean(s .* exp(-1j*2*pi*50*tAudio)));
a50 = [amp50(xClean) amp50(xHum) amp50(yAudio) amp50(yWide)];
fprintf('\nPART B - 50 Hz amplitude (single-frequency DFT over the whole recording)\n');
fprintf('  Clean            : %.5f\n', a50(1));
fprintf('  Hum added        : %.5f\n', a50(2));
fprintf('  Narrow 49-51 Hz  : %.5f  (reduction %.1f dB)\n', a50(3), 20*log10(a50(2)/a50(3)));
fprintf('  Wide 45-55 Hz    : %.5f  (reduction %.1f dB)\n', a50(4), 20*log10(a50(2)/a50(4)));

% Attenuation from the filter response (filtfilt = squared magnitude)
hN50 = abs(freqz(bN, aN, [50 50], FsA)); hW50 = abs(freqz(bW, aW, [50 50], FsA));
fprintf('  Filter response at 50 Hz after filtfilt: narrow %.1f dB, wide %.1f dB\n', ...
        40*log10(hN50(1)+eps), 40*log10(hW50(1)+eps));

% How much the output differs from the clean audio
err = @(s, i) sqrt(mean((s(i) - xClean(i)).^2));
allA = true(size(tAudio));
midA = (tAudio >= 1) & (tAudio < tAudio(end) - 1);    % Without the first/last 1 s
fprintf('\nPART B - RMSE vs clean audio          Whole     Middle (1 s to end-1 s)\n');
fprintf('  Hum added                         %.5f   %.5f\n', err(xHum, allA),   err(xHum, midA));
fprintf('  Narrow 49-51 Hz                   %.5f   %.5f\n', err(yAudio, allA), err(yAudio, midA));
fprintf('  Wide 45-55 Hz                     %.5f   %.5f\n', err(yWide, allA),  err(yWide, midA));

% The filters are linear, so music and hum can be filtered SEPARATELY:
%   output = filter(clean music) + filter(hum)
% -> useful audio change = filter(clean) - clean   (what the filter took from the music)
% -> residual hum        = filter(hum)             (what is left of the hum)
humOnly = 0.15*sin(2*pi*50*tAudio);
resN = filtfilt(bN, aN, humOnly);   resW = filtfilt(bW, aW, humOnly);
musN = filtfilt(bN, aN, xClean) - xClean;
musW = filtfilt(bW, aW, xClean) - xClean;
rmsI = @(s, i) sqrt(mean(s(i).^2));
fprintf('\nPART B - Separated effects (RMS)        Whole      Middle\n');
fprintf('  Residual hum, narrow              %.6f   %.6f\n', rmsI(resN, allA), rmsI(resN, midA));
fprintf('  Residual hum, wide                %.6f   %.6f\n', rmsI(resW, allA), rmsI(resW, midA));
fprintf('  Music removed, narrow             %.6f   %.6f\n', rmsI(musN, allA), rmsI(musN, midA));
fprintf('  Music removed, wide               %.6f   %.6f\n', rmsI(musW, allA), rmsI(musW, midA));
fprintf('  (Clean music RMS = %.4f, hum RMS before filtering = %.4f)\n', rmsI(xClean, allA), rmsI(humOnly, allA));

fprintf('\nPART B - 50 Hz amplitude in the middle section only\n');
amp50m = @(s) 2*abs(mean(s(midA) .* exp(-1j*2*pi*50*tAudio(midA))));
fprintf('  Hum added %.5f, narrow %.6f (%.1f dB), wide %.6f (%.1f dB)\n', ...
        amp50m(xHum), amp50m(yAudio), 20*log10(amp50m(xHum)/amp50m(yAudio)), ...
        amp50m(yWide), 20*log10(amp50m(xHum)/amp50m(yWide)));

% ---------- Figure B5: residual hum over time (edge effects) ----------
figB5 = figure('Name', 'B5 Residual hum over time', 'Position', [50 50 1000 450]);
plot(tAudio, resN, 'b'); hold on;
plot(tAudio, resW, 'g'); hold off;
grid on; xlim([0 tAudio(end)]);
xlabel('Time (s)'); ylabel('Amplitude');
title('Residual hum after filtering (hum filtered alone): edge transients at start and end');
legend('Narrow 49-51 Hz', 'Wide 45-55 Hz', 'Location', 'north');
exportgraphics(figB5, 'B5_residual_hum.png', 'Resolution', 150);

% ---------- Listening test (same playback gain) ----------
g = 0.9 / max(abs(xHum));           % One common gain for both, so no clipping
if playAudio
    fprintf('\nPlaying: hum added ...\n');
    sound(g*xHum, FsA);   pause(numel(xHum)/FsA + 1);
    fprintf('Playing: narrow band-stop filtered ...\n');
    sound(g*yAudio, FsA); pause(numel(yAudio)/FsA + 1);
    fprintf('Playing: wide band-stop filtered ...\n');
    sound(g*yWide, FsA);
end

%% Local function
function [f, P1] = singleSided(s, Fs)
    % Single-sided amplitude spectrum (amplitude of each sine component)
    N = numel(s);
    Y = fft(s);
    P2 = abs(Y/N);
    P1 = P2(1:floor(N/2)+1);
    P1(2:end-1) = 2*P1(2:end-1);
    f = Fs*(0:floor(N/2))'/N;
end
