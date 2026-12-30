# sgsnpu-models

Object detectors compiled for the NPU ("IPU") of SigmaStar's infinity6c, the
SSC377x and SSC378x, of its infinity6e, the SSC338Q and SSC30Kx, and of its
Ifado, the SSC373 and SSC375, for majestic's object detection on OpenIPC
firmware. A model runs on one IPU only: the infinity6c's are the `vN`
releases, the infinity6e's `i6e-vN`, with the same files
([infinity6e](#infinity6e) below), and Ifado's `ifado-vN` ([Ifado](#ifado)
below).

| model | input | classes | IPU time on an SSC378DE |
|---|---|---|---|
| `yolov8n.img` | 640x384 NV12 | person, bicycle, car, motorcycle, bus, truck, cat, dog | 35-38 ms |
| `pvdn.img` | 640x352 NV12 | person, vehicle | 31 ms |

They are compiled from the checkpoints, and scored the way, of
[OpenIPC/xmnpu-models](https://github.com/OpenIPC/xmnpu-models), which trains
them and compiles them for another NPU. `export.py`, `operating_points.py`,
`images.txt` and `fetch.sh` are that repository's, at `902b00b`.

Each model is exported without its decode/NMS head: one NV12 picture in (BT.709
full range, converted to RGB inside the model), and six int16 NHWC outputs, a
64-channel DFL box map and a class map per stride (8, 16, 32), each with a scale
and no offset. Decoding is the consumer's job. `<model>.json` beside a model
names its class channels and the presets' thresholds, as xmnpu-models' README
describes.

## Licence plates

| file | input | what |
|---|---|---|
| `lpr-world-v2.json` | | the model's manifest: its name, its files, the alphabet, each country's plate formats and the countries' codes |
| `lpr-spotter-v13b.img` | 416x256 NV12 | finds plates as oriented boxes (stride 8 and 16) |
| `lpr-world-v2-stn.img` | 130x70 YUV | the 20 control points that straighten a plate |
| `lpr-world-v2-rec.img` | 128x64 YUV | the recognizer's features and their attention projection |
| `lpr-world-v2-dec.bin` | | the attention decoder, float32, run on the CPU |
| `lpr-world-v2-region.bin` | | the country head: which country a plate is from, float32, on the CPU |

A plate model is a set of files named after it, and its manifest is the
set's entry point: majestic reads `lpr-world-v2.json` and loads the files its
`"files"` name (`lpr.model` picks a set by name where several are installed).
The name is the model's own, the one it has in training and evaluation:
`lpr-world-v2` is the second world recognizer, `lpr-spotter-v13b` the spotter
it was made with. v3 and earlier shipped one Russian model under fixed names
(`lpr_spotter.img`, `lpr_stn.img`, `lpr_rec.img`, `lpr_dec.bin`), which
majestic still reads where there is no manifest; on an SSC378DE those three
networks took 17-19 ms a plate.

For majestic's licence-plate reading on infinity6c (its `lpr` settings). A
plate recognizer (thin-plate-spline transformer, convolutional encoder,
attention decoder) does not run on the IPU whole, so it comes as three parts:
the networks here, and between and after them the spline, the sampling and
the decoder, which majestic runs on the CPU (its `src/detect/lpr.c`;
`scripts/lpr.py` is the same arithmetic in numpy).

From v4 one model reads the plates of several countries: Russia and the
Soviet-era ones, the Netherlands, Germany, Belgium, France, Poland, Spain,
Italy and China, in one alphabet of 90 glyphs (digits, the Latin letters,
the Cyrillic ones that look like no Latin letter, and the Chinese province
and special characters). It also says which country a plate is from: the
country head (`lpr-world-v2-region.bin`) weighs the plate's look, and
majestic weighs that by whether the number fits the country's formats (the
manifest's). v3 and earlier read Russian and Soviet-era plates only.

The sources are the exported networks, `lpr-world-v2-onnx.tar.gz` in
`sources.txt`; the networks were trained elsewhere and their training data
is not published. They are calibrated, and checked against FP32, on
synthetic plates (DejaVu Sans Condensed Bold) pasted into COCO128 pictures,
never on photographs of real plates (`scripts/lpr.sh`).
`lpr_eval.md` in a release is the check on the synthetic set, whose plates are
Russian-looking only; the other countries' int8 is the real-plate check below. On held-out
real plates, the int8 pipeline (offline simulator, the camera's steps from
the plate's crop) reads exactly:

| plates | int8 | FP32 |
|---|---|---|
| Russia, 2,000 | 98.65% | 98.65% |
| Netherlands, 412 | 93.2% | 92.7% |
| China (CRPD), 2,000 | 95.1% | 95.05% |
| China (CCPD, hard), 2,000 | 90.25% | 90.6% |
| China (CCPD, green), 2,000 | 94.45% | 94.55% |

v3's Russian-only model read 97.6% of the same 2,000 Russian plates. The
other European countries' plates are measured on synthetic plates only.

## infinity6e

The same models, from the same ONNX, calibration pictures and settings,
compiled with SGS_IPU_SDK v1.2.2, the infinity6e's toolchain (`TARGET=i6e`).
Its compiler and offline simulator are 32-bit, so the simulator runs in an
image of its own (`docker/i6e-sim`), and v1.2.2 has no `SGS_converter.py`:
`scripts/sgs.sh` runs its three steps, `ConvertTool.py`, `calibrator.py` and
`compiler.py`, on what the one step is given. Its converter looks every
input of an op up by name, so an omitted optional input (the spotter's
Resize) is named first (`scripts/onnx_i6e.py`); the graph computes the same.

| model | IPU time on an SSC30KQ |
|---|---|
| `yolov8n.img` | 29.3 ms |
| `pvdn.img` | 26.5 ms |
| v3's `lpr_spotter.img`, `lpr_stn.img`, `lpr_rec.img` | 7.1, 0.4 and 37.9 ms |

The offline simulator gives the chip's outputs bit for bit: 17 of 17 tensors
over the five networks, on an SSC30KQ. The IPU runs a firmware of its own,
`ipu_firmware.bin` from the same SDK, which the camera's firmware image
carries, not this repository.

## Ifado

The same models, from the same checkpoints and exports; `ifado-v2` has the first
licence-plate models, `ifado-v3` has `lpr-world-v2`, and `ifado-v1` the
detectors only. **This repository does not build them**: they are compiled on a
workstation, with a compiler that is not published, and
cannot be rebuilt from here.

| model | IPU time on an SSC373 |
|---|---|
| `yolov8n.img` | 110 ms |
| `pvdn.img` | 96 ms |
| finding a plate, straightening it | 16.9 ms, 0.4 ms |
| reading it: first models, `lpr-world-v2` | 27.2 ms, 41.0 ms |

The int8 side of their `eval.md` and `points.md` is that compiler's own model
of the IPU's arithmetic, `lpr_eval.md`'s too. It gave the chip's outputs bit for
bit on an SSC373: 36 of 36 tensors for the detectors, and 30 of 30 for each
plate set. In majestic there, 12 car photographs with drawn plates, fed in place
of the sensor's picture, read right 11 times with the first models and 12 times
with `lpr-world-v2`, which named the wrong country for three of them. No SSC375
has run them, and no real plate has been read through an Ifado camera's lens.

## What each model is: the `"model"` block

Every model's `.json` (`lpr-spotter-v13b.json`, and for the plate
recognizer its manifest, `lpr-world-v2.json`) has a `"model"` block, so a program can handle the model's
results knowing only that block, not the model:

```json
"model": {
 "name": "yolov8n", "rev": 1, "output": "boxes",
 "labels": ["person", "bicycle", "car", "motorcycle", "bus", "truck", "cat", "dog"],
 "input": {"w": 640, "h": 384, "format": "nv12"},
 "uncertain": {"person": [0.05, 0.25], "car": [0.06, 0.24], "...": []},
 "files": {"yolov8n.img": "<sha256>"}
}
```

- `output`: what a result is — `boxes`, `quads` (oriented boxes),
  `text` (with `charset`), `classes` (a label for the whole picture) or
  `mask`.
- `labels`: the model's own output channels, in order.
- `uncertain`: the score range a result is doubtful in. For a detector,
  that is from the `catchEverything` threshold to the `fewerFalseAlarms`
  one, per label. For the plate recognizer, it is on the whole plate's
  confidence.
- `files` with their sha256 identify exactly which model gave a result.
- `rev` goes up whenever one of its files changes.

`manifests.json` holds what is written by hand; `scripts/manifest.py` adds
the hashes at release time.

## Releases

Only the `release` workflow publishes `vN` and `i6e-vN`, never a workstation.
`ifado-vN` is the exception ([Ifado](#ifado)): it is compiled and published by
hand, and its notes say so. A release carries
the models, their `.json`, `SHA256SUMS`, `eval.md` (int8 against FP32 on
held-out images; a model that loses a detection at 0.5 fails the release) and
`points.md` (what each preset achieves on COCO val2017). Except for Ifado, the
int8 side of both is the vendor's offline simulator, which gives the hardware's outputs bit for
bit: 96 of 96 tensors compared on an SSC378DE.

## Building

    pip install -r requirements-export.txt     # Python 3.11
    bash scripts/build.sh <toolchain.zip> out  # needs Docker
    bash scripts/points.sh out <val2017> <instances_val2017.json>

and for the infinity6e, `TARGET=i6e` before both, with its own toolchain and
out directory. The compilers are SigmaStar's SGS_IPU_SDK vS1.1.6 and v1.2.2.
They are confidential, are not in this repository and cannot be had from it;
`scripts/sdk.sh` pins their hashes. Everything else is pinned here. A rebuild
gives the same bytes.

## License

AGPL-3.0, as the Ultralytics YOLOv8 weights the detectors are compiled
from; the licence-plate models are under the same licence.
