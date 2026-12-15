# MinETRO Atmosphere v2

Original, MIT-licensed GLSL 1.20 screen-space shaderpacks targeting Minecraft
Java 1.12.2 + OptiFine HD U G5. No third-party shader/game assets, texture
replacement, launcher update or automatic installation. Not affiliated with
Metro Exodus / 4A Games. Not RTX or a recreation of Exodus's renderer.

| Profile | Grading / haze / shadow lift / vignette / dither | Screen-space AO | Highlight bloom | Sun shafts | Sharpen | Film grain |
| --- | --- | --- | --- | --- | --- | --- |
| Lite | Yes | No | No | No | No | No |
| Normal | Yes | 6 samples | 12 samples | 12 samples | Optional | No |
| Ultra | Yes | 12 samples | 32 samples | 24 samples | Optional | Optional |

## Changes since v1

- Screen-space radial sun streaks in Normal/Ultra: projected sun, four-tap sun
  visibility, camera-edge fade, daytime/skylight/rain/submerged gates. Explicit
  Nether/End program variants disable them. These are not volumetric rays;
  offscreen lighting is impossible and cloud/transparency edges can leak.
- AO now distributes samples radially rather than a single ring, fades between
  40–64 blocks and has its own strength control. Zero bypasses the sampling.
- Optional limited unsharp mask rejects high-contrast edges and clamps detail
  to reduce ringing. It can still accentuate pixel textures; set zero to disable.
- Replaced subtractive near-black contrast with zero-preserving shadow lift.
  No claim of recovering information that vanilla already clipped to black.
- Static sub-LSB final dither to reduce 8-bit banding. Animated film grain is a
  separate Ultra-only option; disable it with GRAIN=0.0.
- Bloom=0.0 bypasses its sample loop. Shader settings have Russian/English names.
- v1 releases are untouched; v2 builds into its own directory, no stale v1 ZIPs.

## Scope and limitations

All use vanilla geometry rendering and scene/depth buffers. No new shadow map,
PBR, GI, reflections, custom water/cloud renderer or volumetric lighting. AO is
a depth-based approximation, not geometric lighting. Bloom runs on an LDR
buffer. Extra haze is skipped for sky, hand-depth range and submerged views;
vanilla biome fog remains. Some first-person mod models do not use vanilla
hand depth and may receive scene effects. Mod 3D GUI can also be color-graded.
The profiles are distinct preprocessed shaders, not renamed copies. Even Lite
needs compatible GPU/OptiFine; no FPS targets or hardware recommendations claimed.

## Build and validation

Build: `python tools/metro-atmosphere/build.py`. Output:
`downloads/metro-atmosphere/v2/` (three profile ZIPs, combined bundle, hashes).
ZIP entry dates/order are deterministic. Copy a profile ZIP **unextracted** to
that Minecraft instance's `shaderpacks`. Extract only the combined bundle first.
Each profile includes Russian installation/settings/limitations and MIT license.

Tests: `python -m unittest discover -s tests -p test_metro_atmosphere.py -v`.
Set `GLSLANG_VALIDATOR` to a desktop `glslangValidator` to enable compilation
and preprocessing tests. CI does this; otherwise those tests explicitly skip.
Local: 4 tests passed. 27 GLSL 1.20 compile/links: three qualities × three
program locations × default/min/max options. Nine preprocessor checks verify
Lite removes AO/bloom/rays, Nether/End remove rays, grain is Ultra-only.
This does **not** verify OptiFine's option parser, GPU runtime execution,
Minecraft appearance/performance, mod compatibility or absence of artifacts.

## Required manual acceptance in Minecraft (not performed here)

1. Check OptiFine version and that Fast Render/AA are off if shader compilation
   fails. Load each profile independently; capture latest.log for any GLSL error.
2. Compare clear daylight, sunset/night, rain, fog and cave transitions at fixed
   coordinates/time. Check tunnel readability with the original lamp on/off.
3. Put sun at screen edge, behind a solid block and behind leaves/clouds; inspect
   ray flicker/leaks. At night, underwater, in Nether/End there must be no rays.
4. Check items in both hands, dynamo animation, entities, water, glass and mod GUI.
5. Change each option, verify 0 disables its effect, test resize/aspect ratio.
6. Record GPU, resolution, render distance, mods, fixed-scene FPS/frametime
   before comparing performance. No benchmark numbers are included in this release.
7. Rollback is simply choosing OFF or v1 in shader settings; no game save changes.
