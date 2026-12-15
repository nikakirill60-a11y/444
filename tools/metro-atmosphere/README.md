# MinETRO Atmosphere v1

Original, MIT-licensed GLSL 1.20 screen-space shaderpacks targeting Minecraft
Java 1.12.2 + OptiFine HD U G5. No third-party shader/game assets, texture
replacement, launcher update or automatic installation. Not affiliated with
Metro Exodus / 4A Games. Do not present this postprocessing pack as RTX or a
visual recreation of Exodus's renderer.

| Profile | Grading / haze / vignette | Screen-space AO | Highlight bloom | Grain |
| --- | --- | --- | --- | --- |
| Lite | Yes | No | No | No |
| Normal | Yes | 6 samples | 12 samples | No |
| Ultra | Yes | 12 samples | 32 samples | Optional |

All use vanilla geometry rendering and its scene/depth buffers. No new shadow
map, PBR, GI, reflections or volumetric lighting. AO is a limited depth-based
approximation with silhouette/disocclusion limitations, not geometric lighting.
The bloom threshold operates on an LDR buffer. Fog overlay is skipped for sky,
hand-depth range and submerged views; it does not replace vanilla biome fog.
The profiles are different shader binaries, not renamed copies. Lite is still a
full-screen shader and requires compatible hardware; no FPS targets claimed.

Build: `python tools/metro-atmosphere/build.py`. Output:
`downloads/metro-atmosphere/` (three profile ZIPs, combined download, hashes).
ZIP entry dates and byte order are deterministic. Copy a profile ZIP directly
into the instance's `shaderpacks` directory; extract only the combined bundle.
Each contains Russian installation/settings/limitation instructions and license.

Tests: `python -m unittest discover -s tests -p test_metro_atmosphere.py -v`.
Set `GLSLANG_VALIDATOR` to a desktop `glslangValidator` binary to compile/link
all three profiles with default, minimum and maximum settings (nine variants).
CI enables this; without the variable the compile test is explicitly skipped.
Local result: 3 tests passed, including nine desktop GLSL 1.20 compile/links.
This does NOT verify OptiFine's preprocessor, Minecraft rendering, mod-specific
renderers, GPU compatibility, appearance, performance or absence of artifacts.
Test in daylight/rain/night/tunnels/Nether/water, both hands, and with mod GUI
before using in a playthrough. Turn off Fast Render/AA if OptiFine rejects shaders.
