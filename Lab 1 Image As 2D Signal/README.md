# Lab 1 – Image as a 2D Signal

**Author:** MD Shahriar Fardin Protya · Digital Signal Processing, Savonia UAS

An image is a 2D signal: a grid of samples (pixels) whose values are quantized brightness levels. This lab looks at quantization, histograms, contrast stretching, gamma correction and sampling/aliasing.

- **Script:** `lab1_image_signal.m`. Run it in MATLAB (Image Processing Toolbox); all figures are saved to `results/`.
- **Image:** `peppers.png` (MATLAB sample image), converted to grayscale with `rgb2gray`.
- **Fix to the template:** the line `double(min(I()), double(max(I())` does not run (missing `:` and brackets); I changed it to `double(min(I(:))), double(max(I(:)))`.

<!-- Paste the Command Window output here if you want the exact numbers -->

## 0. Load and inspect

![Original](results/0_original_rgb.png)
![Grayscale](results/0_grayscale.png)

The RGB image is converted to one luminance channel (`rgb2gray` weights R, G and B by how bright they look to the eye). The result is a `uint8` image: each pixel is an integer from 0 (black) to 255 (white).

## 1. Quantization and dynamic range

![Quantization](results/1_quantization.png)
![Quantization zoom](results/1_quantization_zoom.png)

Dividing by a step size and rounding down reduces the number of grey levels: from 256 (8-bit), to at most 64 (step 4, about 6-bit), to at most 16 (step 16, about 4-bit). The 6-bit image looks almost the same as the original, because steps of 4 grey levels are hard to see. The 4-bit image shows clear **banding (posterization)**: smooth gradients, such as the shading on the peppers, turn into flat patches with visible edges between them, and fine detail in dark and bright areas is lost. The maximum error grows with the step size (up to 3 levels for 6-bit and up to 15 for 4-bit).

## 2. Histogram and contrast stretching

![Histograms](results/2_histograms.png)
![Contrast stretching](results/2_contrast_stretching.png)

The histogram shows how many pixels have each grey level. `mat2gray` scales the image linearly so its minimum becomes 0 and its maximum 1. If the image already uses almost the full range, this changes little. `imadjust(I,[0.2 0.8],[0 1])` is a **linear stretch**: input levels between 0.2 and 0.8 (51–204) are spread over the full range 0–255, and everything below 51 or above 204 is clipped to pure black or white. In the stretched histogram the values are spread wider, with spikes at 0 and 255 from the clipped pixels, and small gaps because 154 input levels are spread over 256 output levels. The image has **more contrast**: mid-tone details are easier to see, but detail in the darkest and brightest areas is lost to the clipping.

## 3. Gamma correction (nonlinear)

![Gamma](results/3_gamma.png)
![Mapping curves](results/3_mapping_curves.png)

Gamma maps each normalized intensity x to x^γ. **γ = 0.6 < 1** lifts the dark and mid tones and brightens the image, which shows detail in shadows. **γ = 1.6 > 1** pushes mid tones down and darkens the image, which adds contrast in bright areas. Black (0) and white (1) stay fixed. The curves show the difference from contrast stretching: stretching is a **straight line** (linear, with clipping), while gamma is a **curve** (nonlinear), so it changes dark and bright tones by different amounts without clipping anything.

## 4. Sampling and aliasing

![Sampling](results/4_sampling.png)

`imresize(I, 0.1, 'nearest')` keeps only every 10th pixel in each direction, without any filtering first. Upscaling it back with `nearest` gives large blocks (pixelation), jagged staircase edges, and lost or distorted fine texture.

## 5. Moiré demo (optional)

![Moire](results/5_moire_zoneplate.png)

A zone plate (rings that get finer towards the edges) makes aliasing obvious. Downsampled by 4 with `nearest`, the fine outer rings turn into **false patterns** (moiré): new, coarser rings that are not in the original. With MATLAB's default `imresize` (which low-pass filters before sampling), the fine rings become smooth grey instead of false patterns.

## 6. Reflections

**1. Bit-depth and banding.** Fewer bits mean fewer grey levels and bigger steps between them. At about 6 bits (64 levels, step 4) the steps are too small to see. At about 4 bits (16 levels, step 16) smooth gradients break into visible bands: posterization. Banding appears first in smooth, slowly changing areas, because there a gradual change is replaced by a few flat steps; in busy, textured areas it is less visible.

**2. Contrast stretching and the histogram.** Stretching spreads the histogram over a wider range, so neighbouring grey levels end up further apart and mid-tone details become easier to see. The price: the histogram gets gaps (no new levels are created, existing ones are spread out), and all pixels below 0.2 or above 0.8 are clipped to black or white, so detail there is lost.

**3. Why aggressive downsampling causes aliasing (Nyquist).** Pixels are samples in space. By Nyquist, a sampling grid can only represent spatial frequencies below half its sampling rate. Keeping every 10th pixel lowers the sampling rate 10 times, so all detail finer than about 20 original pixels per cycle is above the new Nyquist limit. With `nearest` and no low-pass filter first, that fine detail does not disappear: it folds back as false, coarser patterns (aliasing, moiré), just like a 10 Hz sine sampled at 15 Hz looks like 5 Hz. The fix is the same as for audio: low-pass filter (blur) before downsampling, which is what `imresize` does by default.

## Use of AI
I used Claude (Anthropic) to fix the template error, add figure saving and the moiré demo, and draft the explanations. I ran the script in MATLAB myself and checked the figures against the text.
