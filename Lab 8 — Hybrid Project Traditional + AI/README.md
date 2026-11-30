# Hybrid Pipeline: Traditional Segmentation + AI Classification

**Author:** MD Shahriar Fardin Protya · Digital Signal Processing, Savonia UAS

A traditional method (K-Means colour segmentation) isolates part of the image, and a pre-trained CNN (SqueezeNet) classifies it. To test whether the combination really helps, the AI classifies the **original image** and four **hybrid inputs**, and their predictions are compared.

- **Script:** `hybrid_pipeline.m`. Run it in MATLAB; figures and a predictions table are saved to `results/`.
- **Software:** MATLAB R2026b Update 2, Image Processing Toolbox, Deep Learning Toolbox (SqueezeNet: 227 × 227 input, 1000 ImageNet classes).
- **Image:** `peppers.png` (MATLAB sample image).
- **Changes to the given code:**
  - The original image is classified too, so "AI only" can be compared with "hybrid".
  - K-Means numbers its clusters randomly, so the object cluster is chosen automatically (the one that does not touch the image border), and both clusters are tested.
  - A fixed seed (`rng(0)`).
  - The current network API (`imagePretrainedNetwork` / `minibatchpredict`, with a fallback to the old `squeezenet` / `classify`).
  - Top-5 predictions and the "bell pepper" score for every input.
  - A fifth input that uses segmentation only to *locate* the object, then crops the real photo.

## 1. Traditional step: K-Means colour segmentation

![Segmentation](results/1_segmentation.png)

The image is converted to L\*a\*b\* colour space, and only the colour channels (a\*, b\*) are clustered into 2 groups, ignoring brightness. The result:

- **Cluster 1 (72.7% of the image, touches 100% of the border):** the purple cloth, green and yellow peppers, and garlic.
- **Cluster 2 (27.0%, touches 0% of the border):** the red and orange peppers. It is chosen automatically as the "object" cluster.

K-Means separates **colours, not objects**: one cluster contains several different peppers, and peppers of other colours land in the "background" cluster.

## 2. AI step: classification results

![AI inputs and predictions](results/2_ai_inputs_and_predictions.png)

| Input to SqueezeNet | Top-1 prediction | "bell pepper" score | Rest of top-5 |
|---|---|---|---|
| Original image (AI only) | **bell pepper 41.7%** | **41.7%** | cucumber 39.5%, Granny Smith 5.7%, lemon 2.9%, maraca 2.0% |
| Cluster 1 on black (hybrid) | artichoke 15.2% | 0.5% | hair slide, acorn, banana, lemon |
| Cluster 2 on black (hybrid) | sea slug 32.1% | 0.02% | piggy bank 30.5%, jack-o'-lantern, flatworm, anemone fish |
| Largest object on black, cropped (hybrid) | piggy bank 58.8% | 0.5% | sea slug, ocarina, jack-o'-lantern, flatworm |
| Real photo cropped around the object (hybrid) | cucumber 44.9% | **42.9%** | bell pepper 42.9%, Granny Smith, maraca, banana |

(The same table is saved in [results/predictions.md](results/predictions.md).)

## 3. Analysis: did the combination improve the result?

**No, not for this image.** The AI alone gave the best top-1 result (bell pepper, 41.7%), and every masked hybrid input was much worse.

**Why masking on black failed.**
1. **Out-of-distribution input.** SqueezeNet was trained on ImageNet photos, where objects appear in natural surroundings. A pepper cut out on pure black, with jagged mask edges, looks like nothing it has seen. So it guesses objects that *are* often smooth, shiny, red-orange and rounded on a dark background: piggy bank, sea slug, jack-o'-lantern, anemone fish. These guesses make sense from colour and shape alone.
2. **The segmentation is by colour, not by object.** The mask cuts peppers into fragments (the yellow pepper is partly missing, and green stems are removed), so the shape cues the CNN uses are damaged.
3. **Context helps the CNN.** CNNs also use the surroundings (a table, other vegetables). Masking removes that information instead of removing only distractions.

**Why the crop of the real photo did better.** Using the segmentation only to find *where* the object is, and then cropping the real photo, keeps the input natural. The bell pepper score rose slightly (41.7% → 42.9%). The top-1, though, flipped to **cucumber** (44.9%), because the crop around the big red pepper also contains green, elongated chili peppers, which look like cucumbers. Even in the original image, "cucumber" was a close second (39.5%). This shows that a crop must contain mainly the target object, and that SqueezeNet's confidence is low anyway: no class reaches 60% on any input.

**When would the hybrid approach help?** When the object is **small in a large, cluttered scene** (for example, one pepper in a market photo): cropping it gives the CNN more pixels of the object at its fixed 227 × 227 input, and removes distracting objects. `peppers.png` is the opposite case: the whole image is already full of peppers, so the AI alone works well.

**Improvements.**
- Segment **objects, not colours**: more clusters plus connected components, `grabcut` / `lazysnapping`, or an instance-segmentation network.
- **Crop, don't mask.** If masking is needed, fill the background with a neutral colour or blur it instead of pure black.
- Classify several crops (one per object) and combine the results.
- Use a stronger CNN (for example ResNet-50 or EfficientNet) instead of the small SqueezeNet.

## Limitations
- One image and one network: the conclusion is "the hybrid did not help *here*", not "it never helps".
- K-Means uses random starts (fixed here with `rng(0)`), so other seeds or a different number of clusters would give other masks.
- The CNN's confidence is a softmax score, not a calibrated probability, and there is no ground-truth label per object, only the scene-level idea "this is peppers".

## Use of AI
I used Claude (Anthropic) to extend the given code (comparison with the original, automatic cluster choice, the crop variant, current network API) and to draft this README from my results. A first version had a bug: hole-filling made cluster 1 cover 100% of the image. It showed up in my output and was then fixed. I ran the script in MATLAB myself and checked that the analysis matches my results.
