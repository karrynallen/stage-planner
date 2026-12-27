# Stage Planner

A free choreography app that runs in a web browser, with no internet or account needed. Plan a stage (rectangle or in the round, wings, crossover, audience and aisles, markers and grid), place named and colored dancers in different shapes, add set pieces and props, line them up with layered music tracks counted in 8-counts, and build formations on a timeline with straight, curved, cornered, circle, oval and figure-eight paths. Save dances as files, print one page per formation, export videos and sound files, or share a single page with the app and the dance inside. Design the lighting with light cues (based on Matt Kizer's free Light Lab), and see the dance and the lights in 3D.

## Use it

Use it online at the repo's GitHub Pages site, or download this repo and open `Choreography App.html` in Safari or Chrome. Your work is kept in the browser between visits. Press `?` in the app to see the keyboard shortcuts.

To open saved dances (`.stageplan` files) with a double-click, run `Mac helper/install.sh` once. It builds a small helper, Stage Planner, into `~/Applications` that opens the app in Safari with the dance loaded.

## Tests

`./run-tests.sh` (and `run-tests-safari.sh` for Safari's engine) runs every test in `tests.html` in Chrome without opening a window. It needs Google Chrome and Deno.

## License

The app is open source under the MIT license (see `LICENSE`). The libraries and models it uses keep their own licenses, listed below.

## Keeping private things out

The public repo is open to everyone. `tools/check-private.sh` runs before every commit (set up with `git config core.hooksPath .githooks`) and stops one that adds a key, password, email address, phone number, home folder path, secret file, saved dance or file over 50 MB. `.gitignore` keeps secret files out too.

## Credits

MP3 export uses [LAME](https://lame.sourceforge.io/) through [lamejs](https://github.com/zhuker/lamejs) 1.2.1, kept unchanged as its own file, `lame.min.js`, under the LGPL-3.0 license.

The 3D view uses [three.js](https://threejs.org/) 0.149.0, kept unchanged as its own file, `three.min.js`, under the MIT license.

The dancers in the 3D view are four AI-made 3D models, made from AI-made pictures with BiRefNet and TRELLIS.2. Light copies are kept in `dancers/models.js`, made with [meshoptimizer](https://github.com/zeux/meshoptimizer) (MIT license) by `dancers/make-models.ts`.

Import from video finds people with Google's [MediaPipe](https://ai.google.dev/edge/mediapipe) Tasks Vision 1.2.3 and its EfficientDet-Lite0 (int8) object finder, under the Apache 2.0 license (copy in `vision/LICENSE`). They are in the `vision` folder: `vision_bundle.js` and `vision_wasm_internal.js` unchanged from the npm package (checked against its published sha512), and the WebAssembly program and the finder stored as base64 text in `vision_wasm.js` and `person_finder.js` (checked against Google's published md5) so they load from a file on the computer. They load only when the dancers are first looked for.

It tells dancers apart with the look finder: [OSNet-AIN](https://github.com/KaiyangZhou/deep-person-reid) x1.0 trained on MSMT17 (Kaiyang Zhou and others, MIT), from [mprib/osnet-ain-x1-0-msmt17-onnx](https://huggingface.co/mprib/osnet-ain-x1-0-msmt17-onnx). Where the browser can use the graphics chip, people are found with [D-FINE-S](https://github.com/Peterande/D-FINE) (Apache 2.0), from [onnx-community/dfine_s_coco-ONNX](https://huggingface.co/onnx-community/dfine_s_coco-ONNX), instead of the MediaPipe finder. Both are run by Microsoft's [ONNX Runtime Web](https://onnxruntime.ai) 1.31.1 (MIT). They are in the `reid` folder with their licenses: `ort.js` unchanged from the npm package (`ort.webgpu.min.js`), and its starter module, its WebAssembly program and the two finders stored as text in `ort_glue.js`, `ort_wasm.js`, `dfine.js` and `osnet.js` so they load from a file on the computer. They load only when the dancers are first looked for.

The set of lights is based on Matt Kizer's free [Light Lab](https://scenicandlighting.com/lightlab/), and the gel colors on his [Rosco Virtual Swatchbook](https://scenicandlighting.com/rosco/). The gobo patterns were made for this app.
