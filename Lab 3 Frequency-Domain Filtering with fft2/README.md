# Lab 3 – Frequency-Domain Filtering with fft2

**Author:** MD Shahriar Fardin Protya · Digital Signal Processing, Savonia UAS

The image is transformed with the 2D FFT, multiplied by a filter mask H(u,v), and transformed back. By the convolution theorem, this is the same as convolving the image with the filter's impulse response in space.

- **Script:** `lab3_fft2.m`. Run it in MATLAB (Image Processing Toolbox); all figures are saved to `results/`.
- **Image:** `peppers.png` (MATLAB sample image), grayscale double, 384 × 512.
- **Additions to the template:** saved figures, filter masks and impulse responses, a zoom on the ringing, a correctly matched spatial-vs-frequency comparison (see Section 5), and a timing test.

<!-- Paste the Command Window output here if you want the exact numbers -->

## 1. Magnitude spectrum

![Spectrum](results/1_spectrum.png)

`fft2` gives one complex value per spatial frequency. The log of the magnitude is shown because the values span many orders of magnitude. Without `fftshift`, the zero frequency (DC, the average brightness) sits in the corners. After `fftshift` it is in the centre, low frequencies are near the centre, and high frequencies are towards the edges. Most energy is at low frequencies: the bright centre. Bright lines through the centre come from strong straight edges in the image, and from the jump between opposite image borders, because the FFT treats the image as periodic.

## 2–3. Ideal vs Gaussian low-pass

![Masks](results/2_filter_masks.png)
![Low-pass](results/3_lowpass.png)
![Low-pass zoom](results/3_lowpass_zoom.png)
![Impulse responses](results/3_impulse_responses.png)

The ideal low-pass keeps every frequency inside a radius of 40 bins and removes everything outside: a hard cutoff. The Gaussian low-pass falls off smoothly. Both blur the image, but the ideal filter produces **ringing**: faint repeated ripples next to strong edges, clearly visible in the zoom. The Gaussian result is smooth. The impulse responses show why: the ideal filter's response in space oscillates, with negative and positive side lobes, while the Gaussian's response is a Gaussian, positive everywhere with no side lobes. The imaginary part after `ifft2` is only rounding error, because both masks are symmetric, so taking `real` is safe.

## 4. High-pass via complement

![High-pass](results/4_highpass.png)

`1 − H_LP` keeps what the low-pass removed: edges and fine texture. Smooth areas become mid-grey (about zero after `mat2gray`), and edges and texture stand out. The result looks like an edge map, similar to the high-frequency mask of unsharp masking in Lab 2.

## 5. Spatial vs frequency-domain Gaussian

![Template comparison](results/5_spatial_vs_freq_template.png)
![Matched comparison](results/5_spatial_vs_freq_matched.png)

In the template's comparison, the two images **do not match**: the frequency-domain image is much blurrier. They are not the same filter. A Gaussian with σ = 20 frequency bins corresponds to a spatial Gaussian with σ = N/(2π·20), about **4.1 px horizontally and 3.1 px vertically** for this 384 × 512 image, while the spatial filter has σ = 1.2 px.

To test the convolution theorem properly, the script also takes the **same 7×7 kernel**, computes its DFT with `fft2(h, M, N)`, and multiplies in frequency. This matches spatial filtering with circular padding at rounding-error level, which confirms that convolution in space = multiplication in frequency. Compared with the template's `'replicate'` spatial filtering, the two differ only in a 3-pixel band at the border. The FFT treats the image as periodic, so it filters the borders as if the opposite edge came next (circular boundary).

## 6. Reflections

**1. Why does an ideal low-pass cause ringing (Gibbs)?** A sharp cutoff in frequency (a rectangle or disk) corresponds to an oscillating sinc-like (2D: jinc) impulse response in space, with side lobes that alternate between positive and negative. When this is convolved with a sharp edge, the side lobes appear as ripples parallel to the edge, with overshoot. It is the same Gibbs phenomenon as when a square wave is built from a limited number of harmonics: cutting off the higher frequencies abruptly makes the edge overshoot and ripple. A smooth cutoff (Gaussian) has no side lobes, so it gives no ringing.

**2. What does fftshift do visually?** `fft2` stores zero frequency at index (1,1), so low frequencies appear in the four corners. `fftshift` swaps the quadrants, so zero frequency moves to the centre and frequency grows with distance from the centre. This makes the spectrum easy to read and makes radial masks such as `D <= D0` easy to build. `ifftshift` undoes it before `ifft2`.

**3. When is frequency-domain filtering preferable?** Spatial filtering costs about k² multiplications per pixel for a k×k kernel. FFT filtering costs about the same for any kernel size: two FFTs (O(MN log MN)) plus one multiplication per pixel. So the FFT wins for **large kernels** (the script's timing test compares k = 7, 31 and 101), when **the same image is filtered with many different filters** (one FFT of the image is reused), and when the filter is naturally **defined in frequency**: ideal cutoffs, notch filters that remove a periodic pattern, or band-pass. For small kernels such as 3×3 or 7×7, spatial filtering is usually faster, and it avoids the circular (wrap-around) border effect.

## Use of AI
I used Claude (Anthropic) to extend the template, spot that the template's Section 5 compares two different Gaussians, and draft the explanations. I ran the script in MATLAB myself and checked the figures and printed values against the text.
