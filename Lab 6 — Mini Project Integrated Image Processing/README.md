# Lab 6 – Mini Project: Image Pipeline

**Author:** MD Shahriar Fardin Protya · Digital Signal Processing, Savonia UAS

## Problem
A photo taken in poor conditions has **low contrast** and **sensor noise**: random grain plus a few dead or hot pixels. Edge detection on such a photo gives broken outlines and many false edges. **Goal:** design a DSP pipeline that recovers clean object outlines, and measure how close they get to the outlines of a good photo.

**Image:** `your_image.jpg`, my own webcam self-portrait (1280 × 720) in front of a white wall. The main edges are the hair, glasses frame, beard, the knitted pattern of the sweater, and the shadow on the wall. It is converted to grayscale and resized to 450 × 800 for speed. (If the file is missing, the script falls back to `peppers.png`.)

To make success measurable, the clean photo is degraded in a known way (contrast squeezed to 0.3–0.7, Gaussian noise σ = 0.05, 1% salt & pepper, `rng(1)`). The edges of the **clean** photo serve as the reference ("ground truth").

## Pipeline

```
clean photo → [degrade] → median 3×3 → Gaussian σ=1 → contrast stretch → Canny edges
                                                          └→ FFT → low-pass (ideal vs Gaussian)
```

| Stage | Operation | DSP concept (lab) |
|---|---|---|
| Resize | `imresize` to ≤ 800 px | Sampling; `imresize` low-pass filters first to avoid aliasing (Lab 1) |
| Denoise 1 | `medfilt2` 3×3 | Non-linear filter, removes impulse noise (Lab 4) |
| Denoise 2 | `imgaussfilt` σ = 1 | Linear FIR low-pass = 2D convolution with a Gaussian kernel (Lab 2) |
| Enhance | `imadjust` with `stretchlim` (1–99%) | Linear intensity mapping, histogram stretching (Lab 1) |
| Features | `edge(...,'Canny')` | Gradient + non-max suppression + hysteresis, edges = high frequencies (Lab 5) |
| Frequency | `fft2`, ideal vs Gaussian mask | Convolution theorem, ringing (Gibbs) of the ideal filter (Lab 3) |
| Evaluation | Edge precision / recall / F1, PSNR | Comparison against a known reference |

## Results

![Problem](results/1_problem.png)
![Pipeline](results/6_pipeline.png)
![Histograms](results/3_histograms.png)
![Edges by stage](results/6_edges_by_stage.png)
![Frequency](results/5_frequency.png)

**Edge accuracy against the clean photo's edges** (reference: 3,657 edge pixels, 2-pixel tolerance):

| Stage | Edge pixels | Precision | Recall | F1 |
|---|---|---|---|---|
| No processing (degraded image) | 32,997 | 11.0 % | 89.4 % | 0.196 |
| Denoised (median + Gaussian) | 3,691 | 80.6 % | 80.6 % | **0.806** |
| Denoised + enhanced (full pipeline) | 3,639 | 80.3 % | 79.3 % | 0.798 |

**Denoising PSNR** (against the noise-free low-contrast image): 22.83 dB → **37.46 dB** (+14.6 dB).

Contrast stretch limits found by `stretchlim`: [0.351, 0.715], which matches the simulated squeeze to about 0.3–0.7. The same results are saved in [results/metrics.md](results/metrics.md).

- **Precision:** the share of detected edge pixels that are real edges (within 2 px of a reference edge). False edges from noise lower it.
- **Recall:** the share of real edges that were found. Broken or missing outlines lower it.
- **F1:** combines both (1 = perfect).

## Discussion

**Denoising** is the stage that matters most for the edges. Without it, Canny reacts to the noise: it marks 32,997 edge pixels, about 9 times more than the 3,657 real ones, so only 11% of them are correct (precision 11%), and F1 is just 0.196. The high recall (89%) is misleading: almost every true edge is "found" only because the noise puts edge pixels everywhere. After the median (which removes the salt & pepper dots that a linear filter would only smear) and the small Gaussian (which smooths the remaining grain), the edge count drops to 3,691, almost exactly the reference count. Precision and recall are both 80.6%, and **F1 rises to 0.806, four times higher**. The PSNR improves by 14.6 dB. Recall drops a little (89% → 81%) because smoothing also removes some fine true edges, such as single hairs and the finest sweater texture.

**Contrast stretching** makes the image look much better: the squeezed histogram is spread over the full range again. But it does **not** improve the edges: F1 goes from 0.806 to 0.798, a tiny decrease. MATLAB's Canny thresholds are **relative to the strongest gradient** in the image, and a linear stretch multiplies all gradients by the same factor, so the same edges are found. The small change comes from the 1% of pixels clipped at each end of the stretch, mostly in the bright wall and the darkest hair and beard areas, where clipping flattens a little detail. So in this pipeline, the stretch is for a human viewer, not for the edge detector.

**Frequency domain:** the spectrum shows most energy at low frequencies. The ideal low-pass (hard cutoff at 60) produces ringing ripples next to strong edges, while a Gaussian mask of similar width blurs smoothly. This is why the pipeline uses a Gaussian for smoothing, not an ideal cutoff.

## Limitations and improvements
- **Synthetic degradation:** the noise and contrast loss are simulated, so the clean reference is known. Real low-light noise is not exactly Gaussian, and it is stronger in dark areas.
- **Reference edges are not ground truth:** the "true" edges come from Canny on the clean photo, which itself includes texture edges and misses some soft outlines. A hand-drawn outline would be a better reference.
- **Fixed parameters:** the filter sizes and Canny thresholds were not tuned for this photo; another image might need different values.
- **Improvements:** an edge-preserving denoiser (`imbilatfilt`, `imnlmfilt` or the adaptive `wiener2` from Lab 4) to keep edges sharper; adaptive thresholds; morphological closing to join broken outlines; or `adapthisteq` (local contrast enhancement) for photos with uneven lighting.

## How to run
Put your photo in the same folder as `lab6_pipeline.m`, set `MY_IMAGE` at the top of the script, and click **Run** in MATLAB (Image Processing Toolbox). All figures and the metrics are saved to `results/`.

## Use of AI
I used Claude (Anthropic) to help define a measurable problem, write the pipeline script (based on the lab template, with fixes for odd image sizes and the ideal-filter ringing) and draft the report. I chose and photographed the image, ran the script in MATLAB myself, and checked the results against the text.
