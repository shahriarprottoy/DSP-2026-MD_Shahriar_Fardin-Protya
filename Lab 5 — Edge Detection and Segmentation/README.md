# Lab 5 – Edge Detection and Segmentation

**Author:** MD Shahriar Fardin Protya · Digital Signal Processing, Savonia UAS

Edges are places where brightness changes quickly, which in signal terms means high spatial frequencies. This lab compares gradient-based detectors (Sobel, Prewitt), the multi-stage Canny detector and the zero-crossing Laplacian of Gaussian, and then segments the image with Otsu's automatic threshold.

- **Script:** `lab5_edges.m`. Run it in MATLAB (Image Processing Toolbox); all figures are saved to `results/`.
- **Image:** `peppers.png` (MATLAB sample image), grayscale double in [0, 1].
- **Additions to the template:** saved figures; a high-pass image to link edges to frequency; edge-pixel counts, thresholds and segment counts; a zoom comparing all detectors; the Otsu threshold drawn on the histogram; region cleaning with `bwareaopen`.

<!-- Paste the Command Window output here for the exact counts and thresholds -->

## 0. Edges = high frequencies

![Edges and high frequency](results/0_edges_high_frequency.png)

Removing the low frequencies with a Gaussian high-pass in the FFT leaves almost nothing in the smooth areas of the peppers, and strong values along their outlines. The high-pass image looks like a soft version of the edge map. So detecting edges means finding where the high-frequency content is concentrated. This is also why edge detectors are sensitive to noise: noise is high-frequency too.

## 1. Sobel and Prewitt

![Sobel and Prewitt](results/1_sobel_prewitt.png)

Both estimate the first derivative (the gradient) with 3×3 kernels in x and y, and mark pixels where the gradient magnitude is above an automatic threshold. They differ only in weighting: Sobel weights the centre row/column by 2 (a little smoothing), Prewitt weights all three equally. The results are therefore almost identical. Both find the strong outlines of the peppers, but the edges are often broken into short pieces, and weak edges are missed.

## 2. Canny

![Canny](results/2_canny.png)

Canny gives thin, continuous outlines and also picks up weaker edges, such as reflections and folds on the peppers. The script prints the edge-pixel count and the number of separate edge segments for each detector: fewer segments for a similar number of edge pixels means longer, more continuous edges.

## 3. Laplacian of Gaussian (zero crossings)

![LoG](results/3_log.png)
![Zoom of all detectors](results/3_zoom_all_detectors.png)

LoG first smooths with a Gaussian, then takes the second derivative (Laplacian). An edge is where the second derivative **crosses zero**: the point of steepest slope. Zero crossings form closed contours, so LoG produces many closed loops, including small loops in textured or noisy areas. The zoom shows the four detectors side by side on the same region.

## 4. Otsu threshold segmentation

![Otsu mask](results/4_otsu_mask.png)
![Otsu histogram](results/4_otsu_histogram.png)

`graythresh` computes Otsu's threshold (the value is printed and drawn on the histogram), and `imbinarize` marks every pixel brighter than it as foreground. The bright peppers and highlights become white; the darker peppers, shadows and background become black. The effectiveness metric printed by the script (0–1) shows how well the histogram really splits into two groups.

## 5. Labelled regions

![Labels](results/5_labels.png)
![Labels cleaned](results/5_labels_cleaned.png)

`bwlabel` gives each connected white region its own number and colour. The raw count is high, because many regions are tiny specks: bright reflections and texture. After removing regions smaller than 100 pixels with `bwareaopen`, far fewer regions remain (both counts are printed). Even then, the regions do not always match single peppers: touching peppers with similar brightness merge into one region, and a pepper with a dark and a bright part can split into two.

## 6. Reflections

**Which operator gives the thinnest, cleanest edges?** **Canny.** Its edges are one pixel wide and mostly continuous, with little scattered noise. Sobel and Prewitt give broken edges and miss weaker ones, and LoG gives many small closed loops in textured areas.

**Why does Canny outperform simple gradient filters?** It is a multi-stage method, and each stage fixes a weakness of a plain gradient threshold:
1. **Gaussian smoothing** first, which reduces noise, the main source of false edges.
2. **Gradient magnitude and direction**, as in Sobel.
3. **Non-maximum suppression:** only the pixel with the largest gradient across the edge is kept, which makes the edges one pixel thin.
4. **Hysteresis with two thresholds** (here 0.05 and 0.2): strong edge pixels are always kept, and weak ones are kept only if they connect to a strong edge. This keeps edges continuous without accepting isolated noise.

A simple gradient filter uses one threshold on the raw gradient, so it gives thick or broken edges and either misses weak edges or lets noise in.

**How does Otsu relate to histogram-based thresholding?** Otsu is a method for choosing the threshold **automatically from the histogram**. It tries every possible grey level and picks the one that best separates the pixels into two classes: the one that minimises the variance inside each class (equivalently, maximises the variance between the two classes). It works best when the histogram has two clear peaks (bimodal), like dark objects on a bright background. With uneven lighting or many grey levels, as in peppers, one global threshold cannot separate every object, and adaptive (local) thresholding works better.

## Limitation
Edge maps and the Otsu mask are judged by eye: there is no ground-truth edge map or segmentation to measure accuracy against. The edge-pixel count shows how many edges were found, not whether they are correct. The results also depend on the default or chosen thresholds; different values would change every map.

## Use of AI
I used Claude (Anthropic) to extend the template (saved figures, counts, the high-pass and histogram figures) and draft the explanations. I ran the script in MATLAB myself and checked the figures and printed values against the text.
