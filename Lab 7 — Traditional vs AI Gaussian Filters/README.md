# Denoising Comparison: Traditional Filters vs AI (DnCNN)

**Author:** MD Shahriar Fardin Protya · Digital Signal Processing, Savonia UAS

Gaussian noise is added to an image, and five denoisers are compared with MSE, PSNR and SSIM: three simple filters (mean, median, Gaussian blur), the adaptive Wiener filter, and the pre-trained deep-learning denoiser DnCNN.

- **Script:** `denoise_comparison.m`. Run it in MATLAB; all figures and the results table are saved to `results/`.
- **Software:** MATLAB R2026b Update 2, Image Processing Toolbox, Deep Learning Toolbox (for DnCNN).
- **Image:** `cameraman.tif` (MATLAB sample image, 256 × 256 grayscale).
- **Additions to the given code:** `rng(0)` for reproducible noise; the mean, median and Gaussian filters from the learning outcomes; MSE; a results table; run times; a zoom and error images.

## 1. Noise model

```
noisyImage = imnoise(originalImage, 'gaussian', 0, 0.04^2)
```

Additive white Gaussian noise: every pixel gets an independent random value with mean 0 and standard deviation 0.04 (about 10 grey levels out of 255). This is a simple model of sensor and electronic noise. The noise is the same on every pixel and has no structure, so it covers all spatial frequencies.

## 2. Quality metrics

| Metric | Formula / idea | Better |
|---|---|---|
| **MSE** | mean of (result − original)² | lower |
| **PSNR** | 10·log₁₀(1² / MSE) dB, the same information as MSE on a log scale | higher |
| **SSIM** | compares local brightness, contrast and structure in small windows, from 0 to 1 | higher, 1 = identical |

MSE and PSNR count pixel errors equally everywhere. SSIM tries to measure whether the *structure* looks the same to a person. All three need the clean original, so they only work in experiments like this one.

## 3. Results

| Method | MSE | PSNR (dB) | SSIM | Time (ms) |
|---|---|---|---|---|
| Noisy image | 0.00154 | 28.14 | 0.632 | – |
| Mean 3×3 | 0.00268 | 25.71 | 0.783 | 31 |
| Median 3×3 | 0.00219 | 26.60 | 0.766 | 91 |
| Gaussian blur σ = 1 | 0.00254 | 25.95 | 0.812 | 44 |
| Adaptive Wiener 5×5 | 0.00061 | 32.14 | 0.883 | 21 |
| **AI (DnCNN)** | **0.00054** | **32.65** | **0.900** | 889 |

![Full comparison](results/1_full_comparison.png)
![Zoom on face and camera](results/2_zoom_face_camera.png)
![Error images](results/3_error_images.png)

## 4. Discussion

**Simple filters: better SSIM, but worse PSNR than doing nothing.** The mean, median and Gaussian filters all *lowered* PSNR, from 28.14 dB to 25.7–26.6 dB, while SSIM rose from 0.63 to 0.77–0.81. The noise here is fairly weak (σ = 0.04), and cameraman has many sharp edges and fine details (the camera, the tripod, the face, the grass). These filters blur everything equally, so the error they add at edges is larger than the noise they remove in flat areas. The error images show this: bright outlines along every edge. SSIM still improves because the flat areas (sky, coat) become much smoother, and SSIM rewards clean local structure more than exact pixel values. So **the two metrics disagree**, and each tells only part of the story. Among the three, the median gives the best PSNR (it keeps edges sharper) and the Gaussian blur the best SSIM (the smoothest result).

**Adaptive Wiener: a large step up.** Wiener reached 32.14 dB and SSIM 0.883, 4 dB better than the noisy image and about 6 dB better than the simple filters. It uses the known noise variance to decide how much to smooth in each 5×5 window: strongly in flat areas, where the local variance is close to the noise variance, and hardly at all on edges. So it removes noise without the edge blur that hurt the simple filters. It was also the fastest method (21 ms).

**AI (DnCNN): best, but only by a small margin.** DnCNN gave the best result on all three metrics: PSNR 32.65 dB (+0.51 dB over Wiener), SSIM 0.900 (+0.017) and the lowest MSE. In the zoom, it keeps fine detail such as the face and camera edges slightly cleaner, with less leftover grain. DnCNN is a 20-layer convolutional network trained on many images to predict the *noise* (residual learning), which is then subtracted, so it has learned what natural image structure looks like. The cost: it took **about 40 times longer** than Wiener (889 ms vs 21 ms), and it needs the Deep Learning Toolbox and a pre-trained model. The given code says DnCNN "typically yields higher PSNR and SSIM", and that is confirmed here, but at this noise level the improvement over a well-tuned traditional adaptive filter is small.

**Conclusion.** For this image and this noise level, the **adaptive Wiener filter** gives almost the same quality as DnCNN at a fraction of the cost, and it would be the practical choice for real-time or low-power use. **DnCNN** is worth it when the best quality matters more than speed. Simple non-adaptive filters are not suitable here: they blur more than they help.

## 5. Limitations
- **One image, one noise level, one seed (`rng(0)`).** With stronger noise, the simple filters would help PSNR too, and DnCNN's advantage would likely grow. With other images the ranking could change. DnCNN is trained for a range of Gaussian noise levels; noise outside that range, or a different type such as salt & pepper, could make it perform worse.
- **Wiener was given the true noise variance** (`noiseSigma^2`), which is not known for a real photo and has to be estimated. This gives Wiener a small advantage.
- **Timing:** measured once with `tic`/`toc`. The DnCNN time includes one-time start-up overhead and depends on the computer (CPU vs GPU), so the factor of about 40 is only a rough comparison.
- **Metrics need a clean reference**, and PSNR and SSIM do not fully match human perception, as their disagreement for the simple filters shows.

## Use of AI
I used Claude (Anthropic) to extend the given code (seed, extra filters, MSE, table, figures) and to draft this README from my results. I ran the script in MATLAB myself, checked the table and figures, and verified that the discussion matches my numbers.
