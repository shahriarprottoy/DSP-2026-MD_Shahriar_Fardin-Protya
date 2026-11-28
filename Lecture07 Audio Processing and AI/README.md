# Audio Experiment – Option C: Analyse an Environmental Sound

**Author:** MD Shahriar Fardin Protya · Digital Signal Processing, Savonia UAS

## Selected option
**Option C – Analyse an environmental sound.** One supplied dog recording is analysed with its waveform, frequency spectrum and two spectrograms (window 512 vs 2048 samples).

## Audio file
| | |
|---|---|
| File | `classification/1-100032-A-0.wav` (from `Audio_Course_Student_Package.zip`) |
| Label | dog (from `manifest.csv`, split: train) |
| Format | 5.00 s, 44.1 kHz, mono, 16-bit PCM |
| Source | ESC-50 dataset, K. J. Piczak, CC BY-NC 3.0 – https://github.com/karoldvl/ESC-50 (doi:10.7910/DVN/YDEPUT) |
| Original clip | "rose_bark.wav" by nfrae, Freesound sound 100032, CC0 – http://www.freesound.org/people/nfrae/sounds/100032/ |

The audio file itself is not included in this repository. It is identified by filename and is part of the course ZIP.

## Settings
| Setting | Value |
|---|---|
| Analysis sample rate | 16 kHz, mono (resampled with `librosa.load`) |
| Spectrogram windows | 512 samples (32 ms) and 2048 samples (128 ms), Hann |
| Hop length | 160 samples (10 ms), same for both |
| Colour scale | dB relative to maximum, −80 to 0 dB, same for both |
| Region of interest | 2.2–2.6 s, 500–3000 Hz |

## Repository contents
```
analysis.ipynb                     executed notebook with outputs and explanations
results/waveform.png               waveform + RMS envelope
results/spectrum.png               magnitude spectrum of the whole clip
results/spectrogram_comparison.png 512 vs 2048 window, full clip
results/spectrogram_roi.png        same, with the region of interest marked
results/spectrogram_roi_zoom.png   zoom on the region of interest
README.md
```

## How to run
1. Download `Audio_Course_Student_Package.zip` from Moodle (keep it unchanged).
2. Open `analysis.ipynb` in Google Colab (**File → Upload notebook**), runtime Python 3, CPU.
3. Run the cells from top to bottom, one at a time. In section 1, choose the course ZIP in the upload dialog; it is extracted to `data/`.
4. The figures are saved to `results/`, and the last cell downloads them as `results.zip`.

Libraries: numpy, matplotlib, librosa, soundfile (all preinstalled in Colab). To run locally, put the ZIP next to the notebook and set `ZIP_FILE` in section 1.

## Main conclusion
The clip contains a single dog bark from about 2.25 to 2.55 s, with 90 % of its energy between 800 and 2400 Hz and three main bands near 800, 1650 and 2300 Hz. The **512-sample window** shows *when* the bark starts and how it rises and decays (good time resolution, 32 ms). The **2048-sample window** shows *which* frequencies are present much more precisely (7.8 Hz bins), but smears the bark in time, so it appears to start about 60 ms early. For a short event like a bark, the shorter window describes the event better, and the longer window is better for its pitch and harmonics.

## Limitation
The results describe one 0.3 s bark from one dog and do not generalise to all dog barks. Resampling to 16 kHz removes content above 8 kHz (about 0.14 % of the energy in this clip). Levels are relative dB, not calibrated, and the region of interest was chosen by eye.

## Use of AI
I used Claude (Anthropic) to help me choose the option, write the notebook code (based on the lecture's approach with librosa), and draft the explanations. I ran the notebook myself in Google Colab with the course ZIP, listened to the clip, checked the figures and numbers against the text, and I can explain each step.
