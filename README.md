# sgsnpu-models

Object detectors compiled for the NPU ("IPU") of SigmaStar's infinity6c, the
SSC377x and SSC378x, and of its infinity6e, the SSC338Q and SSC30Kx, for
majestic's object detection on OpenIPC firmware. A model runs on one IPU
only: the infinity6c's are the `vN` releases, the infinity6e's `i6e-vN`, with
the same files ([infinity6e](#infinity6e) below).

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

| file | input | what | IPU time on an SSC378DE |
|---|---|---|---|
| `lpr_spotter.img` | 416x256 NV12 | finds plates as oriented boxes (stride 8 and 16) | the three, 17-19 ms a plate |
| `lpr_stn.img` | 130x70 YUV | the 20 control points that straighten a plate | |
| `lpr_rec.img` | 128x64 YUV | the recognizer's features and their attention projection | |
| `lpr_dec.bin` | | the attention decoder, float32, run on the CPU | |
| `lpr_region.bin` | | the country head: which country a plate is from, float32, on the CPU | |
| `lpr_manifest.json` | | the alphabet, each country's plate formats and the countries' codes | |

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
country head (`lpr_region.bin`) weighs the plate's look, and majestic weighs
that by whether the number fits the country's formats (`lpr_manifest.json`,
which majestic reads beside the decoder). v3 and earlier read Russian and
Soviet-era plates only, with no manifest.

The sources are the exported networks, `lpr-onnx-world-v1.tar.gz` in
`sources.txt`; the networks were trained elsewhere and their training data
is not published. They are calibrated, and checked against FP32, on
synthetic plates (DejaVu Sans Condensed Bold) pasted into COCO128 pictures,
never on photographs of real plates (`scripts/lpr.sh`).
`lpr_eval.md` in a release is the check on the synthetic set. On held-out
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
| `lpr_spotter.img`, `lpr_stn.img`, `lpr_rec.img` | 7.1, 0.4 and 37.9 ms |

The offline simulator gives the chip's outputs bit for bit: 17 of 17 tensors
over the five networks, on an SSC30KQ. The IPU runs a firmware of its own,
`ipu_firmware.bin` from the same SDK, which the camera's firmware image
carries, not this repository.

## What each model is: the `"model"` block

Every model's `.json` (`lpr_spotter.json` and `lpr_recognizer.json` for the
plate models) has a `"model"` block, so a program can handle the model's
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

Only the `release` workflow publishes, never a workstation. A release carries
the models, their `.json`, `SHA256SUMS`, `eval.md` (int8 against FP32 on
held-out images; a model that loses a detection at 0.5 fails the release) and
`points.md` (what each preset achieves on COCO val2017). The int8 side of both
is the vendor's offline simulator, which gives the hardware's outputs bit for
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
