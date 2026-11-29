Image: `your_image.jpg` (450 x 800). Reference edge pixels: 3657

| Stage | Edge pixels | Precision | Recall | F1 |
|---|---|---|---|---|
| No processing | 32997 | 11.0 % | 89.4 % | 0.196 |
| Denoised | 3691 | 80.6 % | 80.6 % | 0.806 |
| Denoised + enhanced (full pipeline) | 3639 | 80.3 % | 79.3 % | 0.798 |

Denoising PSNR (vs noise-free low-contrast image): 22.83 dB -> 37.46 dB
