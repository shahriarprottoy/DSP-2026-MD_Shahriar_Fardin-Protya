# Lab 2 – 2D Convolution & FIR Filters (Blur, Sharpen, Edges)

**Author:** MD Shahriar Fardin Protya · Digital Signal Processing, Savonia UAS

Every filter in this lab is a 2D FIR filter: a small kernel h[m,n] (its impulse response) is slid over the image, and each output pixel is a weighted sum of its neighbours.

- **Script:** `lab2_convolution.m`. Run it in MATLAB (Image Processing Toolbox); all figures are saved to `results/`.
- **Image:** `peppers.png` (MATLAB sample image), converted to grayscale double in [0, 1].
- **Additions to the template:** figures are saved; the high-frequency mask is shown +0.5 so its negative values are visible; extra checks support the reflections (frequency responses, timing, a non-symmetric kernel, zoomed boundary comparison).

<!-- Paste the Command Window output here if you want the exact numbers -->

## 1. Delta image and impulse response

![Impulse response](results/1_impulse_response.png)

Convolving a single 1 (a 2D delta) with the 3×3 average gives back the kernel itself: a 3×3 square of 1/9 values that sum to 1. This is why the kernel *is* the impulse response h[m,n]: the output for any image is the sum of shifted, scaled copies of this response, one per input pixel.

## 2. Low-pass: box vs Gaussian, separability

![Low-pass](results/2_lowpass.png)
![Frequency response](results/2_frequency_response.png)

All three filters blur: they are low-pass filters. The 3×3 box blurs a little, the 7×7 box a lot, and the Gaussian (7×7, σ = 1.2) sits in between, with a softer, more natural-looking blur. The frequency responses show why. The box filter's response has **side lobes**: it falls to zero at some frequencies and then lets higher frequencies through again, sometimes with inverted sign, which can create ringing or small blocky artefacts. The Gaussian's response falls smoothly, with no side lobes, because the Fourier transform of a Gaussian is again a Gaussian.

The Gaussian kernel is built as `g1d' * g1d`, so it is **separable**: filtering with the 1D kernel along rows and then along columns gives the same result as the full 2D kernel (the difference printed by the script is at rounding-error level).

## 3. Unsharp masking

![Unsharp](results/3_unsharp.png)
![Unsharp zoom](results/3_unsharp_zoom.png)

Blurring removes the high frequencies, so `mask = I − blur` contains only the high frequencies: edges and fine texture. It is shown shifted by +0.5, because it has both positive and negative values. Adding it back (`I + gain·mask`) boosts the edges, and the image looks sharper. The cost is that noise is boosted too, and strong edges can get light/dark halos; a few pixels are clipped to 0 or 1.

## 4. Edges: Sobel and Laplacian

![Edges](results/4_edges.png)

Sobel kernels approximate the first derivative (the slope of the brightness) in one direction, combined with a little smoothing in the other direction. Note that `fspecial('sobel')` responds to **horizontal** edges (brightness changing from top to bottom), so the template's "Gx" image highlights horizontal edges and "Gy" vertical ones. The gradient magnitude `hypot(Gx, Gy)` shows edges in every direction. The Laplacian is a second derivative: it responds to edges as a thin double line (positive on one side, negative on the other), works in every direction, and is more sensitive to noise.

## 5. Correlation vs convolution

`conv2` and `imfilter(..., 'conv')` give identical results (max difference printed as 0 or about 1e-16). Convolution flips the kernel by 180° before sliding it; correlation (the `imfilter` default) does not flip. For the **symmetric** box kernel this makes no difference. For the **non-symmetric** Sobel kernel it does: the convolution result is exactly the negative of the correlation result, because a 180° flip of the Sobel kernel negates it. So for asymmetric kernels (derivatives, motion blur) you must know which operation a function uses.

## 6. Boundary handling

![Boundary](results/6_boundary.png)
![Boundary corner zoom](results/6_boundary_corner_zoom.png)

Near the border, the kernel needs pixels that do not exist, so the image is padded:

| Mode | Padding | Effect at edges and corners |
| --- | --- | --- |
| zero (default) | zeros | dark band along the border |
| replicate | repeats the edge pixel | edge colour smeared outwards; natural-looking |
| symmetric | mirrors the image | smooth, natural continuation |
| circular | wraps around (opposite side) | pixels from the opposite edge bleed in, wrong colours in corners |

With a 7×7 box only a 3-pixel border is affected, which is why the full-size images look the same; only the border differs, and the interior is identical. The corner zoom with a 31×31 box shows the differences clearly.

## 7. Reflections

**1. Why is a Gaussian preferred over a large box low-pass?** The box filter has sharp edges in space, so its frequency response has side lobes (a sinc shape): it does not cut high frequencies cleanly and can even invert some of them, which gives blocky or ringing artefacts. The Gaussian is smooth in space and in frequency, with no side lobes, so it blurs without artefacts. It is also isotropic (equal in all directions), while a square box treats diagonals differently, and its strength is easy to control with σ.

**2. What does separability do for the cost?** A k×k kernel needs k² multiplications per pixel; two 1D passes need only 2k. For 7×7 that is 49 vs 14, and for 31×31 it is 961 vs 62. The script measures the real speed-up with `timeit` on a 31×31 Gaussian. Separability works for the Gaussian and the box, but not for every kernel.

**3. How do boundary modes change corners and edges?** Only pixels within half a kernel width of the border are affected. Zero padding darkens them. Replicate and symmetric give a natural continuation, with symmetric usually the smoothest. Circular mixes in pixels from the opposite side, which gives wrong colours, especially in corners, where two edges meet and wrong pixels come from two directions. The bigger the kernel, the wider the affected band.

## Use of AI
I used Claude (Anthropic) to extend the template with saved figures and extra checks, and to draft the explanations. I ran the script in MATLAB myself and checked the figures and printed values against the text.
