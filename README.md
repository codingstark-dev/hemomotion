# hemomotion

[motion-js](https://github.com/aj47/motion-js) rebuilt in [Blood](https://github.com/anomalyco/blood): motion graphics as plain drawing code, rendered to MP4. No browser, no ffmpeg, no GPU. A scene compiles to one native program that draws on the CPU and writes H.264 itself.

## How fast

The two example scenes from motion-js, ported line for line, both at 1080x1920. Times are for the whole process, from start to finished file. Medians on an M4 Pro (14 cores, macOS 27) with the two engines taking turns (24 runs of motion-js, 160 of hemomotion per scene):

| Scene | motion-js | hemomotion | Faster |
|---|---|---|---|
| `scene`, 2D, 150 frames | 1455 ms | 7.1 ms | **204x** |
| `scene3d`, 3D, 300 frames | 2150 ms | 20.2 ms | **107x** |

Read these with care:

- About 0.8 s of each motion-js run is starting Chrome. On long videos the gap is smaller.
- Other work on the machine moves the 3D figure by several percent, so expect it to land around 100x rather than exactly here.
- Compiling is not included. After an edit, a release build takes a few seconds; motion-js has no build step.
- `bench/build.sh` tunes the build with a profile of these same two scenes. A plain `--release` build is a few percent slower.
- hemomotion's files are larger: 640 KB against 373 KB for `scene`, 5.7 MB against 4.8 MB for `scene3d`.
- Speed depends on how much of each frame changes. A still background costs almost nothing. Full-frame video or noise is the worst case.

Measure it yourself with `bench/run.sh` (needs Node, Chrome, Python 3, hyperfine and ffmpeg). `bench/verify.sh` decodes the results with ffmpeg and compares them with lossless stills.

## Use it

Needs Blood 0.0.28. The examples use macOS's Helvetica Neue; change the font path on other systems.

```sh
mkdir -p bin
BLOOD_CPU=native blood build --release hemomotion.examples.scene.main -o bin/scene
bin/scene render out/scene.mp4
bin/scene render out/part.mp4 --from 60 --to 90 --qp 16
bin/scene stills out/stills 0,30,75,149
bin/scene preview
```

`--qp` runs from 12 (best) to 40 (smallest) and defaults to 20.

A scene is a type with a `draw` function that paints frame `f`, from `f` alone:

```blood
struct Hello {}

impl hemomotion.Draw for Hello {
    fn draw(_art: Hello, mut c: hemomotion.Ctx, f: f64) {
        let s = hemomotion.spring(f, c.fps, damping: 12.0)
        c.pop(s, 540.0, 960.0) { mut c =>
            c.fill(140.0, 760.0, 800.0, 400.0, hemomotion.rgb(0x0e1012), r: 28.0)
            c.text("hello", 540.0, 900.0, c.font("Helvetica Neue", 120.0, 700), hemomotion.rgb(0x3dff7a), align: .Center)
        }
    }
}
```

See [examples/scene.blood](examples/scene.blood) for the whole program. The helpers keep motion-js's names and numbers: `lerp`, `interp`, `spring`, `hash`, `row`, `col`, `grid`, `scene_at`, and on the context `text`, `para`, `chip`, `fill`, `stroke`, `circle`, `line`, `arc`, `image`, `pop`, `stage`, `alpha`, `clip`, `mesh`.

## How it works

1. Every frame is recorded as a list of drawing commands, all frames in parallel.
2. Lists of neighbouring frames are compared, which shows the 16x16 blocks that can have changed.
3. Only those blocks are painted, directly in the video's colour space.
4. A small H.264 encoder writes them; the rest are one "skip" each. It predicts only from the same place in the last picture, so horizontal bands are independent and spread over all cores.

## What it does not do

- Arbitrary canvas code: there are no free paths, gradients, shadows, filters or rotation.
- General 3D: `mesh` draws convex, flat-shaded solids, not three.js scenes.
- Find system fonts: a scene lists its font files.
- Live preview: `preview` renders the video and opens it.
- Audio, like motion-js.
- Text looks slightly lighter than in Chrome on macOS, which thickens glyphs a little.

## Related

Other video tools in Blood: [bloodshot](https://github.com/anomalyco/bloodshot) (a film studio with path tracing), [bloodmotion](https://bikinmotion.id/motion-engine/) (HTML to video) and [smear](https://github.com/alecharmon/smear) (FFmpeg-style tools, whose branch-free bit writer inspired the one here). The lookup tables for coefficient codes follow an idea from x264.

## License

[MIT](LICENSE). API and examples follow motion-js by aj47 (MIT). The CAVLC tables come from Cisco OpenH264 (BSD-2-Clause).
