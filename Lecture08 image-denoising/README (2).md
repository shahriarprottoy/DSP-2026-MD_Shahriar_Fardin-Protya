# Image Processing Experiment – Option A: Comparing Denoising Filters

**Author:** MD Shahriar Fardin Protya · Digital Signal Processing, Savonia UAS

## Selected option
**Option A – Compare denoising filters.** A degraded version of `rice.png` is restored with three filters, and each result is compared with the original using PSNR and SSIM, zoomed crops and error images.

## Image
`rice.png`: a 256 × 256, 8-bit grayscale sample image that ships with the MATLAB Image Processing Toolbox. It is not included in this repository.

## Settings
| Step | Setting |
|---|---|
| Degradation | `rng(42); Id = imnoise(imnoise(Iref,'gaussian',0,0.01),'salt & pepper',0.02);` |
| Filter 1 | `medfilt2(Id,[3 3])` – 3×3 median |
| Filter 2 | `imgaussfilt(Id,1.5)` – Gaussian, sigma 1.5 |
| Filter 3 | `imgaussfilt(medfilt2(Id,[3 3]),1)` – 3×3 median, then Gaussian sigma 1 |
| Metrics | `psnr` and `ssim` against `Iref`; plus impulses left (error > 100 grey levels) and edge contrast kept (mean gradient on the reference's Canny edges) |
| Zoom region | rows 101–180, columns 101–180 (80 × 80 pixels) |

**MATLAB version:** R2026b Update 2 (26.2.0.3468271), Image Processing Toolbox.

## Results
| Image | PSNR (dB) | SSIM | Impulses left | Edge contrast kept |
|---|---|---|---|---|
| Degraded (no filter) | 18.09 | 0.370 | 910 | 105.3 % |
| Median 3×3 | 25.37 | 0.623 | 1 | 77.8 % |
| Gaussian σ = 1.5 | 25.76 | 0.692 | 0 | 49.1 % |
| **Median 3×3 + Gaussian σ = 1** | **26.37** | **0.705** | 0 | 57.2 % |

## Repository contents
```
analysis.mlx                               executed Live Script with outputs and explanations
analysis.pdf                               PDF export of the executed Live Script
results/rice_median3x3.png                 processed image, median 3x3
results/rice_gaussian_sigma1p5.png         processed image, Gaussian sigma 1.5
results/rice_median3x3_gaussian_sigma1.png processed image, median + Gaussian sigma 1
results/metrics.csv                        PSNR / SSIM table
results/full_images.png                    all images with the zoom region marked
results/zoom_80x80.png                     80 x 80 zoom of all results
results/error_images.png                   absolute error against the reference
README.md
```

## How to run
1. Open MATLAB (desktop or MATLAB Online) with the Image Processing Toolbox installed.
2. Set the current folder to this repository and open `analysis.mlx`.
3. Click **Run**. `rice.png` is loaded from the toolbox, so no image files are needed. The figures, the table and the processed images are saved to `results/`.

## Main conclusion
The **3×3 median followed by a Gaussian with σ = 1** gives the best result for this image (PSNR 26.37 dB, SSIM 0.705). The median removes the salt & pepper noise (910 → 0 impulses) and the small Gaussian smooths the remaining Gaussian noise. The median alone keeps the sharpest edges (77.8 %) but leaves grainy noise. The Gaussian alone blurs the grain edges most (49.1 %) and only spreads the salt & pepper dots into faint blobs instead of removing them.

## Limitation
PSNR and SSIM need a clean reference, which a real noisy photo never has, and each summarises the whole image in one number without showing where the errors are (edges vs background). The test uses one noise realisation (`rng(42)`) and fixed settings, so close results (Gaussian 25.76 dB vs median 25.37 dB) could swap order with another seed. `medfilt2` also pads borders with zeros, which slightly darkens the edge pixels of the median-based results.

## Use of AI
I used Claude (Anthropic) to help write the MATLAB script (based on the lecture approach and the exact settings in the assignment) and to draft the explanations from my results. I ran the Live Script myself in MATLAB Online, checked the table and figures, and verified that the written explanation matches my outputs. I can explain every step.
