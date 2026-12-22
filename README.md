# Voyager Engine

A Vulkan game engine written in [VizC](https://github.com/madpuppet/VizC), ported from the C++ engine Vahl.

* Windows comes first, but the engine stays portable: the window, input, audio and Vulkan surface go through SDL3, and
  operating system calls live in one folder per platform.
* TrainDefense2 runs on it: `vizcomp examples\Voyager.vzp run_release`.
* [Making a game in Voyager](docs/making-a-game.md) goes from installing it to drawing text, models, post processes and UI.

## Building

`examples\Voyager.vzp` is a project file for VizC's compiler, `vizcomp`. Each of its targets builds the engine's C code, the shaders
and a program, where something has changed, and the `run_` ones run it. The Vulkan SDK has to be installed, and SDL3 is taken from
VizC's `third_party\SDL3\lib\x64` or the folder in `SDL3_DIR`.

```
vizcomp examples\Voyager.vzp run_release                # TrainDefense2; run_debug is the debug build
vizcomp examples\Voyager.vzp run_triangle -- vsync=0    # arguments after -- go to the program
vizcomp examples\Voyager.vzp --targets                  # what else there is
```

To watch TrainDefense2 in VizC's live inspector, build it with `--profile` and start the inspector in another console:

```
vizcomp examples\Voyager.vzp run_inspect
vizcomp ..\VizC\examples\examples.vzp run_inspector
```

The tests are `powershell -ExecutionPolicy Bypass -File tests\run_tests.ps1`. They compile with `tools\vizc.ps1`, which uses the VizC
repository beside this one (`..\VizC`, built in Release), or the `vizcomp.exe` named by the `VIZCOMP` environment variable.
They build and run each `tests\run\*.vc` optimised and with `--debug`. The `_vahl` tests compare with the output of
Vahl's and TrainDefense2's own C++ code (the maths and the land bit for bit); `tests\vahl\make_reference.ps1` remakes that
output. The `triangle`, `quad`, `assets`, `render_scene`, `render_thread`, `ui`, `terrain`, `movie` and `particles` tests draw in a hidden window and check the
pixels, so they need a graphics card with Vulkan 1.3.

## Layout

| Folder | |
| --- | --- |
| `engine` | the engine: `import "core/files.vc";` |
| `engine/platform` | the window and input, through SDL3 |
| `engine/platform/<platform>` | every other operating system call, behind the same `Platform...` functions on each platform |
| `engine/gfx` | Vulkan |
| `engine/gfx/shaders` | what shaders include: `#include "bindings.glsl"` |
| `engine/assets` | textures, shaders, materials, meshes, fonts, UI and sounds, from files |
| `engine/render` | what's in a frame: render scenes, views, drawing shapes and particles |
| `engine/content` | the engine's own shaders and materials, for a program to mount in `src` |
| `engine/sound` | playing and mixing sounds |
| `engine/media` | movies: a player, and a decoder for Theora and Vorbis behind an interface |
| `engine/debug` | the console and the profiler |
| `examples` | small programs, built by `Voyager.vzp`: `run_triangle`, `run_quad`, `run_model`, which draws a TrainDefense2 model, `run_scene`, which draws its render scene, `run_ui`, which shows its UI and plays its sounds, `run_particles`, which plays a particle effect, or `run_release`, the game itself |
| `native` | C code, built into a library when it changes: zlib 1.3.1 (its licence is in `zlib.h`), stb_image 2.29 (public domain), and libogg 1.3.6, libtheora 1.2.0's decoder and libvorbis 1.3.7 in `native/xiph` (BSD; each folder has its `COPYING`) |

## What's ported

| File | From Vahl |
| --- | --- |
| VizC's `std/vector.vc`, `std/matrix.vc` | `VMath`: vectors, matrices, `rect`, `volume`; `mat_ortho` and `mat_look_at` |
| VizC's `std/math.vc` | `MathUtils.h`: clamping, interpolation, angles |
| `engine/maths/math_utils.vc` | the few parts of `MathUtils.h` that work in a way of their own |
| `engine/maths/random.vc` | the seeded random numbers in `Vahl.cpp` |
| `engine/maths/envelope.vc` | `Envelope`, without reading and writing |
| `engine/core/strings.vc` | what strings don't have as methods, and VizC's `std/text.vc` doesn't have, of `StringUtils` |
| `engine/core/files.vc` | `FileManager`, and the flat folder and raw file systems |
| `engine/core/compress.vc` | `MemBlock`'s `CompressTo` and `DecompressTo`; a block itself is an `array<u8>` |
| `engine/core/serializer.vc` | `Serializer_BinaryWriteGrow` and `Serializer_BinaryRead` |
| `engine/core/shad.vc` | `Shad` and `ShadNode`, the text format of materials, UI, sounds and settings |
| `engine/core/settings.vc` | `Settings` |
| `engine/core/cmdline.vc` | `CmdLineVar` |
| `engine/core/log.vc` | `Log` |
| `engine/core/threads.vc` | `Thread` ids, `TaskList`, `WorkerFarm` |
| `engine/core/time.vc` | `TimeManager` |
| `engine/core/modules.vc` | `Module` |
| `engine/platform/window.vc` | the window, keyboard, mouse, joystick and message box in `PIL` |
| `engine/gfx/gpu.vc` | the Vulkan instance, device, buffers and image transitions in `PIL` |
| `engine/gfx/frames.vc` | the swapchain, `FrameWait`, `BeginFrame` and `EndFrame` in `PIL`, passes, drawing and compute |
| `engine/gfx/texture.vc` | `TexturePlatformData`: textures, render targets and mips |
| `engine/gfx/bindings.vc` | the global descriptor set, samplers and dynamic uniform memory in `PIL` |
| `engine/gfx/uniforms.vc` | `UBO.h` |
| `engine/gfx/geometry.vc` | `VahlGeometryBuffer` and the vertex format |
| `engine/gfx/pipeline.vc` | the pipelines of `MaterialPlatformData`: blending, culling and depth |
| `engine/gfx/gpu_timers.vc` | GPU timing and debug labels in `PIL` |
| `engine/gfx/glsl.vc` | `ShaderManager`: what shaders are told about the program's structs |
| `engine/gfx/passes.vc` | the passes' names, from `RenderSceneManager` |
| `engine/assets/assets.vc` | `Asset`, `AssetRef`, `AssetFactory`, `AssetManager` and `AssetLoadedManager` |
| `engine/assets/textures.vc`, `image.vc` | `Texture` |
| `engine/assets/shaders.vc` | `Shader` |
| `engine/assets/materials.vc` | `Material` |
| `engine/assets/meshes.vc`, `obj.vc`, `fbx.vc` | `StaticMesh` |
| `engine/assets/skinned_meshes.vc`, `skin_model.vc`, `fbx.vc` | `SkinnedMesh`, `Animation` |
| `engine/assets/fonts.vc` | `BitmapFont` |
| `engine/assets/ui.vc` | `UI`, `UINode`, `UIAnimation` and `UIFactory` |
| `engine/assets/sounds.vc`, `shad_files.vc` | `Sound`, `ShadBin` |
| `engine/sound/sound_player.vc` | `SoundManager` |
| `engine/render/render_scene.vc` | `RenderSceneManager`, and `renderscene.py` |
| `engine/render/render_thread.vc` | `RenderThread`, and the double buffer in `DefDynamicRenderer` |
| `engine/render/view.vc` | `View` |
| `engine/render/draw.vc` | `ImmDynamicRenderer` and `DefDynamicRenderer` |
| `engine/debug/console.vc` | `Console` |
| `engine/debug/profiler.vc` | `Profiler` |

### Coming from Vahl's render scenes

```c
gAssets.Start();
gRenderScenes.Load("project:project_renderscene.shad");         // before loading any materials
gRenderScenes.SetView("main", camera);
gRenderScenes.AddGraphicsTask("main", [] () { room.Draw(gDrawPass); });
gRenderScenes.AddGraphicsTask("ui", [] ()
{
    gDraw.UseMaterial(white);
    gDraw.AddQuad({ 20.0, 20.0, 400.0, 50.0 }, 0.0, 0xFFFFFFFF);
    font.DrawText(gDraw, "Score: 10", { 20.0, 20.0, 400.0, 50.0 }, 0.0, Alignment.Center, 32.0, red, 3.0, TextFlags.None);
});
gRenderScenes.SetActiveScene("standard");
...
if (gFrames.Begin()) { gRenderScenes.Draw(); gFrames.End(); };
```

* TrainDefense2's `project_renderscene.shad` works as it is. The program reads it when it starts, so no code is generated from it,
  and a mistake in it says what's wrong.
* A texture's `size` counts. `renderscene.py` made every texture the window's size, so TrainDefense2's `bee`, which asks for
  256 by 256, was bigger in Vahl.
* A depth format that the graphics card doesn't have becomes `D32_SFLOAT`. AMD cards generally lack `D24_UNORM_S8_UINT`.
* Repeat `colorAttachment` to [draw to several textures](#multiple-render-targets) in one pass.
* A task's handle is its own. In Vahl every pass counted from 1, so removing a task could take one from another pass instead.
* Each pass is timed by `gGpuTimers`, under its name.
* `View` is plain fields: `camera.fov`, and `camera.camera = mat_look_at(...)`. A pass without one draws in pixels, from the bottom left.
* `ImmDynamicRenderer` and `DefDynamicRenderer` are one struct, `DrawList`. `gDraw` is for drawing straight away. Other lists can be
  filled on any thread, and `Draw` puts one in the pass that's being drawn, which is the order that `drawOrder` gave.
* `UseMaterial` can come before or after `StartPrimitive`. In Vahl, a material set before starting lines drew as triangles.
* What's drawn one after another with one material is sent to the GPU as one thing.
* There's no limit of 65536 triangles, after which Vahl left the rest out.
* `RenderText` is `DrawText`, and says which list the text goes in.
* A font's characters can be on several pages. Vahl drew them all with the first page's material.
* `show.font` is the global `gShowFontBorders`, for a program to put on its command line.
* Left out: the `assetserver` scene, and `BFRF_WordWrap`, which did nothing.

### Multiple render targets

In a render scene, list offscreen textures in the same order as the fragment outputs in the material's shader.
Voyager configures the pipeline from their formats. Existing single-colour, window and depth-only passes still work.

```yaml
texture: baseColor
    format: R8G8B8A8_SRGB
texture: surface
    format: R8G8B8A8_UNORM

pass: main
    colorAttachment: baseColor
        clear: 0 0 0 1
    colorAttachment: surface
        clear: 0.5 0.5 1 0
    depthAttachment: swapChainDepth
        clear: 1
```

For example, in a `.shader` used by a material with `renderpass: main`, declare these before `VERTEX_SHADER_CODE`:

```glsl
FS_OUT vec4 outBaseColor
FS_OUT vec4 outSurface
```

Write both values in the fragment shader. The first goes to `baseColor` and the second to `surface`.
A later pass can sample each texture by name. See `testMrt` in `tests/run/render_scene.vc` for a complete example.

* Each attachment without a `clear` keeps its previous contents. This is independent for every colour and depth.
* Use distinct textures with the same declared size, including depth. Omit all sizes to track the window.
* Only one depth attachment is allowed. `swapChainColor` must be the only colour attachment in its pass.
* The device's `maxColorAttachments` limits the number of colour outputs. All outputs share one blend mode.

#### Low-level Vulkan API

Use `gFrames.BeginMrtPass` to draw to several textures without a render scene.

Create the textures with `MakeTarget`. List their formats in fragment output order when making the graphics pipeline.
Leave `settings.color` unset when using `settings.colors`. All outputs share the pipeline's blend mode.

```c
PipelineSettings settings;
settings.colors = { PixelFormatFind(albedo.format).format, PixelFormatFind(normal.format).format };
// Use settings in pipeline.Make with fragment shader outputs at locations 0 and 1.

array<ColorTarget> targets;
targets.set_size(2);
targets[0].texture := albedo;
targets[0].clear = { 0.0, 0.0, 0.0, 1.0 };
targets[1].texture := normal;
targets[1].clear = { 0.5, 0.5, 1.0, 1.0 };

GpuTexture &none;
PassSettings pass;
if (gFrames.BeginMrtPass(targets, none, pass))
{
    gFrames.BindPipeline(pipeline);
    // Bind geometry and draw here.
    gFrames.EndPass();
};
```

Set a slot's `load` to true to preserve its pixels. For depth, pass a depth target in place of `none` and set
`settings.depth` to its Vulkan format. `PassSettings` controls depth, viewport and scissor. Keep the textures alive
until `EndPass`, which transitions them back to shader reads.

The pass returns false before recording barriers if the colour list is empty, exceeds `maxColorAttachments`, repeats
an image, or uses missing, incompatible or differently sized targets. The caller must match pipeline and pass formats.
See `tests/run/quad.vc` for a two-output draw, sampling both textures and checking the captured pixels.

### Inspecting the deferred G-buffer

Run `vizcomp examples\Voyager.vzp run_deferred -- validation=1` and open the console with ~.
The demo registers `show.gbuffer`. Use `show.gbuffer=2` to inspect the world normals.

| Value | Display |
| --- | --- |
| 0 | Deferred PBR lighting with exposure and tone mapping |
| 1 | Albedo |
| 2 | World normal mapped to 0–1 |
| 3 | Roughness |
| 4 | Metallic |
| 5 | Ambient occlusion |
| 6 | HDR emission mapped with c / (1 + c) |
| 7 | Vulkan device depth |
| 8 | Reconstructed world position scaled to the demo scene |

Import `render/gbuffer.vc` and call `GBuffer.Configure` on the opaque pipeline settings before creating the pipeline.
Call `Resize` with the current pixel dimensions before `Begin`. Check both return values. Draw the geometry,
call `gFrames.EndPass()`, then use the indices from `Textures()` in the next pass. Call `Destroy` at shutdown.

| Index | Format | Channels |
| --- | --- | --- |
| x | R8G8B8A8_SRGB | Albedo RGB, metallic A |
| y | R8G8B8A8_UNORM | Octahedral world normal RG, roughness B, AO A |
| z | B10G11R11_UFLOAT | Linear HDR emission |
| w | D32_SFLOAT | Depth, cleared to 1 |

The targets use 16 bytes per pixel before allocation overhead. In GLSL include `gbuffer.glsl`, supply a nonzero
world normal and linear colours to `encodeSurface`, and read the same pixel in each texture for `decodeSurface`.
Skip cleared depth before calling `reconstructWorld` with viewport-relative UV and the inverse view-projection matrix.
The example uses an identity view. The static mesh path adds motion vectors as described below.

### Deferred lighting

In the demo, select `show.gbuffer=0`. Set `light.points=0` to isolate the directional light, then
`light.sun=0` to leave ambient and emission. Restore the defaults with `light.sun=3`, `light.points=1`
and `light.exposure=1`. Exposure is a linear multiplier applied before Reinhard tone mapping.
The other eight views bypass the lighting pass.

Import `render/deferred_lighting.vc` and create a `DeferredLighting` with `Make` using the full-screen
vertex and lighting fragment bytecode (see `examples/deferred/demo.vc`). Supply a `DeferredLights` block
with the inverse view-projection matrix, world-space eye, direction towards the sun, sun radiance and
diffuse ambient colour. Use linear RGB. Call `ClearPoints` before rebuilding the light list.
`AddPoint` takes world XYZ and range in one vec4, and RGB intensity in another. It returns false for a
nonpositive range or a full list (4,096 points). Rebuild the lighting shader with the engine so
its storage buffer bindings match. Use the optional shadow pass below for directional shadows.

For tiled lighting call `lighting.MakeTiles(code)` with the compiled `light_tiles.comp` after `Make`.
Each 16×16 tile uses the depth buffer to bound its visible surfaces in world space. A compute pass
tests light spheres against those bounds and writes a bit mask. All 4,096 lights can overlap a tile.
The fragment shader evaluates candidates in submission order and still checks the exact range.
Without `MakeTiles`, with `lighting.tiled = false`, or if the masks exceed the device's storage
buffer range, each shaded pixel visits the full list.

Try `vizcomp examples\Voyager.vzp run_deferred -- validation=1 light.count=512`.
The demo displays FPS and average frame time every half second while the console is closed.
Use `show.fps=0` to hide the counter and `show.fps=1` to restore it. Launch with `vsync=0`
to compare lighting performance without waiting for display refresh.
The demo defaults to the two original lights. Set `light.animate=0` to freeze the additional lights.
With `show.gbuffer=0`, switch between `light.tiled=0` and `light.tiled=1` to compare the lit image.
Use `show.tiles=1` to see candidate counts on visible surfaces (blue at zero, green at 15, red
at 255 or more). In full-list mode the count is the same everywhere. Restore `show.tiles=0`
for normal lighting.

Each draw slot per in-flight frame reserves 128 KiB for point data. Tile storage grows on demand
to four bytes per 32 lights plus four bytes per 1,024 lights per tile, rounding both counts up.
At 1920×1080 and 4,096 lights the masks occupy about 4.11 MiB per slot.

Call `lighting.Draw(buffer, lights)` after ending the geometry pass. On success, sample `lighting.hdr.index`
for linear HDR colour. Cleared depth gives black, leaving sky composition to the caller. The additional
R11G11B10 target costs four bytes per pixel. Call `lighting.Destroy()` at shutdown.

The shader uses GGX, correlated Smith visibility and Schlick Fresnel. AO affects ambient diffuse only.
The point falloff is inverse square with a 0.1 unit minimum distance and a smooth range cutoff.
Emission is additive and remains visible with all lights disabled.

Existing examples and games continue to use their original rendering paths.

### Vulkan ray queries

Run `vizcomp examples\Voyager.vzp run_deferred -- validation=1 show.rays=1` from the repository root.
The console reports whether ray queries are available. The ray views and the shadow pass share one indexed sphere
and nine instances. Each pixel traces a primary ray from the near plane to the far plane. These
views bypass the G-buffer and lighting passes.

| Command | Visible result |
|---|---|
| `show.rays=1` | Nine flat colours on black. Red increases across columns and green down rows. |
| `show.rays=2` | Greyscale hit distance from the near plane. Nearer surfaces are brighter. |
| `show.rays=0` | Return to the selected raster view. |

Launch with `ray.enable=0 show.rays=1` to exercise raster fallback. This also happens automatically
if the device lacks support. Only supported devices load the ray shaders.
The scene uses static geometry and transforms.

To use the API in a game, import `gfx/ray_query.vc` and include `native/ray_query.c` in the native
build (already covered by Voyager's `native\*.c`). Rebuild any separately cached native library.

1. Set `gGpu.requestRays = true` before `gGpu.Start()`. Check `gGpu.rayQueries` after `gFrames.Start()`.
   Programs that leave the request off keep the three-set pipeline layout.
2. Call `blas.MakeMesh(mesh.geometry, mesh.VertexSize())` on a `RayStructure` for each loaded static
   mesh. The input must be a triangle list with valid u32 indices and float3 positions at offset zero.
3. Append `MakeRayInstance(blas, model, id)` for each placement to an `array<RayInstance>`. Use an
   invertible affine transform and a 24-bit ID. Call `scene.Make(instances)` on a `RayScene`.
   Both builds wait for completion. Build once during loading and reuse the structures.
4. Call `scene.Bind` with the graphics or compute bind point. Declare an `accelerationStructureEXT`
   at set 3, binding 0 in a fragment or compute shader. See `examples/deferred/ray_hits.frag`.
5. Call `scene.Destroy()` before destroying the referenced BLAS objects with `blas.Destroy()`.
   Rebuild the structures if mesh data or transforms change.

### Directional ray-traced shadows

Run `vizcomp examples\Voyager.vzp run_deferred -- validation=1 light.points=0` to isolate the sun.
The demo enables shadows by default when ray queries are available. A matte floor receives shadows
from the nine spheres. It is below every sphere and the sun is above them, so only the spheres
need to be in the TLAS. The two primary ray views still show spheres against black.

| Command | Effect |
|---|---|
| `ray.shadows=0` / `1` | Compare direct sunlight without and with hard shadows. |
| `show.shadows=1` | Show raw sun visibility. White faces the sun and is unoccluded. Occluded surfaces, back faces and the background are black. |
| `show.shadows=0` | Restore the selected lighting or tile view. |
| `show.ground=0` / `1` | Hide or show the floor independently of the shadow toggle. |
| `shadow.bias=0.003` | Set the normal offset in world units. Increase to reduce self-intersections or decrease if shadows separate from contact points. |

Use `show.rays=0` and `show.gbuffer=0` for the shadow controls. The visibility mask overrides
`ray.shadows` and `show.tiles` and bypasses tone mapping and exposure. For a comparison with
the original tiled lighting demo, use `ray.shadows=0 show.ground=0` at launch.

For a custom renderer, call `lighting.MakeShadows(fullscreenVS, shadowFS)` with the compiled
`inspect.vert` and `sun_shadows.frag` on a ray-capable device. After geometry, call
`lighting.DrawWithShadows(buffer, lights, scene, false)` with your built `RayScene`. Use
`true` for the visibility mask. Set `lighting.shadowBias` and `lighting.shadowDistance`
(default 1,000 world units) to suit the scene. By default opaque hits block only the directional light.
Ambient and emission are independent of both shadow modes. Keep using
`lighting.Draw(buffer, lights)` when shadows are off or unavailable.

### Point light shadows

Try `vizcomp examples\Voyager.vzp run_deferred -- validation=1 vsync=0 light.sun=0 light.count=64 light.animate=0 ray.points=1`.
Keep `show.rays=0`, `show.shadows=0`, `show.gbuffer=0` and `show.tiles=0` to see the lighting.
Rebuild the deferred shaders with the engine. The shared lighting uniform block has grown to 208 bytes.

| Command | Effect |
|---|---|
| `ray.points=0` | Unshadowed point lights (default). |
| `ray.points=1` | Full reference. Trace a finite shadow ray to each contributing point light. |
| `ray.points=2` | Estimate point lighting using at most `ray.samples` visibility rays per pixel. |
| `ray.samples=2` | Set the point ray budget from 1 to 8. The default is 2. |
| `ray.freeze=1` | Hold the sample pattern steady. Use `light.animate=0` separately to stop moving lights. |

The directional toggle `ray.shadows` is independent. The sun ray is outside the point budget.
`show.shadows=1` still displays only the sun mask. Devices without ray queries retain unshadowed
point lighting. Compare performance at the same resolution with vsync and validation disabled.

Stochastic mode evaluates the unshadowed contributions of all candidates surviving tile culling.
It distributes nonzero contributions round-robin among the sample slots. Each slot picks one light
with probability proportional to its unshadowed luminance, tests visibility and divides its
contribution by the selection probability. This limits ray count while retaining the work of
scoring candidates. When the budget covers every contributor the result matches full tracing.
Otherwise expect visible noise. Temporal reuse is opt-in. There is no spatial reuse.
The estimate targets linear HDR lighting before clamping and tone mapping.

For a custom renderer, set `lighting.pointShadows`, `lighting.raySamples`, `lighting.freezeRays`
and `lighting.sunShadows`, then use `DrawWithShadows` with the same TLAS and shadow shader as
the directional pass. Include all opaque casters in the TLAS. A point shadow segment ends at the
light, so objects beyond it cannot block it.

### Temporal point reservoirs

Run `vizcomp examples\Voyager.vzp run_deferred -- vsync=0 light.sun=0 light.count=512 light.animate=0 ray.points=2 ray.samples=1 ray.temporal=1 ray.history=32 ray.filter.history=32 ray.compare=1`.
Rebuild the engine and shaders together. Phase 12.1 changes the history attachment layout. The demo now writes motion even
when temporal lighting is off. Compare both modes in the same build.

* `ray.temporal=1` uses one point shadow ray per contributing pixel in mode 2, overriding
  `ray.samples`. Switch it off to restore the original sampler. The full reference stays independent.
* `ray.history=8` (H8) caps the reservoir count from 1 to 64. At 1 each frame selects a fresh
  proposal while the radiance filter can still accumulate. `ray.reset=1` resets both histories once.
* `ray.filter=1` averages point radiance with weight 1/filter count for the new sample.
  `ray.filter.history=16` (F16) caps that count independently from 1 to 64. Set `ray.filter=0`
  to see raw reservoir estimates. Sun, ambient and emission stay current.
* `show.reservoir=1` displays reservoir count divided by its cap. Mode 2 shows merged reservoirs
  in green, fresh proposals in red and no contributors in black. Mode 3 displays filter count
  divided by 64. Debug views suspend paired HDR measurement.
  Use `camera.pan=1` or change `camera.x` to test reprojection. Return to `show.reservoir=0` for lighting.

Each frame scores all tiled candidates and draws one fresh weighted proposal. Motion maps the
pixel to the previous frame. Reject offscreen, invalid, depth (>2%) and normal (dot <0.85)
mismatches. Re-evaluate the old light at the current surface and merge its weight times its
retained count with the fresh proposal mass. Trace the winner again. Reservoir reuse correlates
samples across frames. Filtering can lag moving lights, and rejecting changes in relative
importance outside a factor of two can bias dynamic scenes. Check against full tracing.

For a custom view, enable `GBuffer.withMotion` before pipeline creation and supply motion using
the static mesh convention. Call `lighting.reservoir.Make` with the fullscreen and reservoir
shaders on ray-query devices. Set `enabled` and set `projection.xy` to the perspective depth
coefficients (rows 2 and 3, component z) each frame. Keep light indices stable and call
`lighting.reservoir.Reset()` after cuts, light reordering or scene discontinuities. Resizing,
frame gaps and changes of light count or TLAS handle invalidate history automatically.
Each history frame stores IDs, counts, normal and depth in RGBA16F. Point RGB and the linear
reservoir normalization weight share an RGBA32F target to avoid compounding FP16 rounding.
Both frames together cost 48 bytes per pixel (about 95 MiB at 1080p). Call
`lighting.reservoir.Release()` to free them early.

### Adaptive point denoising

Rebuild the engine and deferred shaders together, including `adaptive.frag`. For the 512-light
motion test on a fast display, run

```powershell
vizcomp examples\Voyager.vzp run_deferred -- vsync=0 fps.limit=60 show.gpu=1 light.sun=0 light.count=512 light.animate=1 camera.pan=1 ray.points=2 ray.temporal=1 ray.history=1 ray.filter=1 ray.filter.history=32 ray.adaptive=1
```

* `ray.adaptive=1` adds a second pass to temporal point lighting when filtering is on and
  the filter cap exceeds one. The lighting timer includes both passes. The first pass still
  traces at most one point shadow ray per contributing pixel. Sun rays are separate.
* `show.reservoir=3` shows the actual per-pixel radiance count divided by 64. F32 in the
  overlay is the maximum. Fresh pixels start at one. Moving glossy surfaces use shorter
  histories than rough surfaces. The filter uses measured frame time, motion in pixels per
  second and changes in local brightness. Compare with `ray.adaptive=0` and
  `ray.filter.history=8` for the fixed H1 F8 baseline. Switching modes resets history.
* `ray.compare=1` freezes light animation for paired HDR measurements. Set `camera.pan=0`
  for a stationary comparison. Check moving highlights again with `ray.compare=0`.

After the reservoir validation step, the filter checks depth and normals at four previous
pixels before interpolating their radiance. It uses a 3×3 neighbourhood of current point
samples to limit stale highlights and smooth short histories. Depth, normal, roughness,
metallic and albedo differences restrict blending across edges. Reservoir IDs and weights,
sun, ambient and emission stay separate. These filters can change local brightness.

For a custom renderer, call `lighting.reservoir.MakeAdaptive` with the fullscreen vertex
and adaptive fragment shaders after `Make`, then set `lighting.reservoir.adaptive`.
The three scratch targets add 28 bytes per pixel (about 55 MiB at 1080p) on first use.
They stay allocated for toggling until resize, `Release()` or shutdown.

### Measuring point lighting

Run `vizcomp examples\Voyager.vzp run_deferred -- vsync=0 light.sun=0 light.count=512 ray.samples=1 ray.compare=1`.
Close the console to see the overlay. Leave the G-buffer, ray hit, sun mask and tile views off.

* `ray.compare=1` holds the lights still and runs full tracing followed by stochastic tracing
  using the same G-buffer, light list and TLAS. It varies the random seed even if `ray.freeze=1`.
  The sampled result is displayed. The overlay gives GPU microseconds for each lighting pass,
  excluding tile culling and the measurement dispatches. Both passes run each frame, so the
  FPS counter includes both plus measurement overhead.
* The HDR line reports mean linear RGB across the entire render target, including zero background,
  after HDR texture storage and before exposure or tone mapping. Compare the two triples over
  several updates. A close global mean can still hide local errors.
* `ray.compare=0 show.gpu=1` measures one path at a time. G, tile, light and out are GPU
  microseconds for geometry, light culling, lighting and display. Use this to cross-check
  the paired results without the extra pass and readback. The overlay reports the submitted
  point count, the active point mode (P0, P1 or P2) and the stochastic budget (x1 to x8).

The measurements average 64 frames after a two-frame delay for GPU completion. Both controls
default to off. Rebuild the shaders to include `hdr_sum.comp`.

### Static meshes in a deferred scene

The model and threaded scene examples use their existing TrainDefense2 assets. Both start in forward
mode. Use `render.deferred=1` in the console to switch on deferred lighting and `render.deferred=0`
to return to forward rendering. You can also choose at launch.

```powershell
vizcomp examples\Voyager.vzp run_model -- render.deferred=1 validation=1
vizcomp examples\Voyager.vzp run_scene -- render.deferred=1 validation=1
```

For a check without TrainDefense2, run
`powershell -ExecutionPolicy Bypass -File tests\run_tests.ps1 deferred_scene`.
It tests textured static meshes, PBR channels, a translated camera and a normal texture, and checks
glass on both sides of the opaque surface while switching rendering paths.

To opt a game in, import `render/deferred_scene.vc`. Use one `DeferredScene` per full-viewport,
single-colour pass with depth. See `examples/deferred/setup.vc` for creating the pipelines.
Set the original pass number even when starting in forward mode. Keep meshes and maps alive
through the graphics task. With a render worker, change lights and enable flags between
`gRenderThread.Wait()` and `gRenderThread.Draw()`.

1. In the pass's pre-pass task (`AddComputeTask`), call `Submit(mesh, model, surface)` for each
   static mesh, followed by `PrepareScene(sceneIndex)`. Use `gRenderScenes.FindPass` for the scene
   index. This reads the camera snapshot and sizes targets to the pass. For manual passes use
   `Prepare(camera, width, height)` before beginning the original pass and bind the same view for forward draws.
2. In the original graphics task call `Draw()`. It copies lit colour and depth for covered pixels,
   preserves the background, draws remaining meshes forward in submission order and clears the batch.
   Submit transparent objects back to front. Continue with particles, overlays and existing post-processing.
   The composite writes linear colour, so an LDR target clips highlights above 1.
3. Call `Destroy()` after stopping the worker and before stopping the GPU.

The deferred path accepts opaque `UBO_Material` and `UBO_PBR` passes with depth testing and writing enabled.
For `UBO_Material` it uses the mesh's vertex colour, `blendColor`, `tex[0].x`, `smp[0].x` and cull mode. It replaces the
material shader, so set `SurfaceSettings.forward` for custom effects such as alpha cutouts.
Other uniform layouts, blended materials and passes without depth writes stay forward.
Direct calls to `StaticMesh.Draw`, skinned meshes and draw lists keep their existing behaviour.

`SurfaceSettings` supplies roughness, metallic, AO and linear emission. Assign a loaded texture to
`surface.normalMap` for tangent-space RGB normals, using `format: R8G8B8A8_UNORM` in its `.tex` file.

### Smooth static meshes and PBR materials

Run `vizcomp examples\Voyager.vzp run_pbr -- validation=1` from the repository root.
The three rings use copper, tiled enamel and fluted porcelain. All meshes and maps are
generated at startup. The demonstration reads the material files and forward shader from
`examples/pbr/assets`, so it needs no TrainDefense2 installation. Try `spin=0` to pause,
`render.deferred=0` for an unlit albedo and emission preview, and `render.deferred=1` to relight.

Copy `standard_pbr.shader` into your own source asset folder for the forward preview, or
provide a shader declaring `UBO_PBR Material;`. Use a `pbr` block in place of the pass's `ubo`.
The deferred scene reads the same texture references as the material system.

```yaml
renderpass: main
    shader: standard_pbr
    zread: true
    zwrite: true
    pbr:
        albedo: brick_wall
        normal: brick_wall_n
        roughness: brick_wall_r
        metallic: 0.0
        ao: brick_wall_ao
        emissive: 0.0, 0.0, 0.0
```

| Channel | Value or texture | Default |
| --- | --- | --- |
| albedo | Linear RGB triple or colour texture | White |
| normal | Tangent-space RGB texture | Vertex normal |
| roughness | Decimal or red channel | 0.55 |
| metallic | Decimal or red channel | 0 |
| ao | Decimal or red channel | 1 |
| emissive | Linear HDR RGB triple or colour texture | Black |

Use sRGB files for colour and linear files for data. For RGB normal and scalar maps set
`format: R8G8B8A8_UNORM` in the matching `.tex` file. A PBR pass uses the default linear
repeat sampler. Assigning `SurfaceSettings.normalMap` overrides its normal map.

OBJ and FBX imports keep authored normals at full precision. Missing normals use area-weighted
face normals shared by position, including across UV seams. Supply explicit normals for hard
edges, including coincident surfaces. Mirrored UV charts split vertices as needed. The vertex
shader uses the inverse transpose for normals and compensates for reflected transforms.
Degenerate UVs without a usable tangent fall back to the vertex normal.

The original vertex layout and packed colours remain available to forward shaders. Deferred
shading ignores colours that encode imported normals and retains procedural vertex colours.
The additional static mesh stream costs 32 bytes per vertex, including in forward-only games.
Version 2 `.vamdl` files store the normals and generate tangents at load. Voyager rebuilds
version 1 caches when source files are present. Packaged version 1 meshes use the normals
available in their old RGB data. Existing `UBO_Material` passes require no changes.
Skinned meshes continue to use their original path.

### Motion vectors and temporal history

Run `vizcomp examples\Voyager.vzp run_pbr -- validation=1`. The console controls below are
also available in `run_model` and `run_scene` with `render.deferred=1`. In the rings demo,
compare `spin=1` with `spin=0`. Stopped rings should turn black within one frame.
Motion to the right appears orange, left appears blue, up appears purple and down appears
green. Brightness reaches half strength at 0.25 pixels per frame. Magenta indicates an
unavailable previous transform or unusable previous depth, including the first frame.

| Command | Opaque surface display |
| --- | --- |
| `show.temporal=0` | Lit scene, with optional two-frame blending |
| `show.temporal=1` | Motion direction and speed in pixels per frame |
| `show.temporal=2` | Last frame's HDR at the current pixel |
| `show.temporal=3` | Reprojected HDR, with rejected samples in black |
| `show.temporal=4` | Accepted history in white and rejected history in black |
| `show.temporal=5` | Signed UV motion in red and green, scaled by 8 and biased by 0.5 (yellow at rest) |
| `temporal.weight=0.5` | Equal parts current and accepted previous lighting in mode 0 |
| `temporal.reset=1` | Discard history once, for example after a camera cut |

The default weight is zero. The blend uses the last raw HDR frame with nearest-pixel sampling.
It is a diagnostic for reprojection. It has no recursive accumulation, jitter or TAA filter.
Forward draws, including transparency and UI, still run after this display pass.

Use one `DeferredScene` per view. Before submitting a moving mesh, give `SurfaceSettings.motionId`
a stable, unique nonzero integer for that instance. IDs survive draw reordering. Zero assumes
a stationary model and tracks camera motion only. Give a replacement or teleported instance a
fresh ID. Call `scene.history.Reset()` before preparing a frame after a camera cut or discontinuity.
On the threaded path change the settings between `Wait` and `Draw`. First frames, skipped frames,
resizes and forward-only frames invalidate history. A changed vertex buffer invalidates that
tracked instance. Skinned meshes do not write velocity.

The static mesh G-buffer uses a fourth colour target, `buffer.motion` in RGBA16F. XY holds
current UV minus previous UV, positive right and down. Subtract it from the current pixel's
centre UV to find the previous sample. Z is the predicted previous view-space depth of the
same surface point. W indicates a usable previous transform and depth. The composite also
rejects samples outside the view, background, depth disagreement over 2% and world-normal dot
products below 0.85. Similar surfaces at matching depth can still pass these tests.

`history.available` indicates when `history.hdr`, `history.depth` and `history.normals` hold the
previous frame. These targets swap with the current ones, so fetch their descriptor indices
each frame. Motion and history together add 20 bytes per pixel (about 40 MiB at 1080p).
The `run_deferred` G-buffer example retains its original two lights by default.

### Particles

Smoke, fire, sparks and the like are played by `render/particles.vc`, which Vahl had nothing like. An effect is an `.effect` file
of one or more emitters. The comment at the top of `assets/effects.vc` lists everything an emitter can say, and files can be
changed while a program runs. To try one:

```
vizcomp examples\Voyager.vzp run_particles -- effect=campfire
vizcomp examples\Voyager.vzp run_particles -- effect=my_fire folder=..\MyGame\assets pass=world
```

A game mounts `engine/content`, where the shaders are, in `src` after its own assets. (A game that's shipped needs a copy of it.)
Then it calls `gParticles.Start`, `Play` or `PlayOn`, `Move`, `SetRate`, `Stop` and, each frame, `Update` on the main thread. Drawing calls
`Simulate` in a compute task and `Draw` in a pass, after what's solid. An effect's materials use the shader `particle_sprite` with
`UBO_Particle`, with `zread: true` and `zwrite: false`, or a shader of the game's own that says `PARTICLES`.

- Everything after spawning is on the GPU. There's room for 65,536 particles, in blocks of 64. An emitter takes enough blocks for the
  most particles it can have at once. If there aren't enough in a row it isn't drawn, and the log says so once.
- `cone: ..., world` keeps the way particles go fixed in the world however the effect is turned: flames on a torch lying on its side.
- Particles are drawn before tone mapping, in the same picture as the scene, so anything done to the finished picture changes them too.
- `sort: true` puts an emitter's own particles in order. Whole emitters are drawn furthest first, by where each was played, so two
  that overlap don't mix particle by particle.
- `lit: true` adds up the eight lights that are brightest where the emitter is, without shadows.
- `source: base` spawns over the bottom of whatever the effect was played on with `PlayOn`, from the mesh's bounds: dust under a
  rising door, however wide the door is.
- `source: surface` spawns all over a skinned mesh that the effect was played on with `PlayOnSkin`, in the pose it was in, and
  `tint: surface` gives each particle the skin's colour there. Each skin keeps 2,048 points for this.
- `bounce: 0.6, 0.25` bounces particles off what the camera sees, from the depth texture that `Simulate` is given. Nothing is known
  behind things or out of the picture, so they fall through there, unless the game gives a floor with `SetFloor`.
- For an effect that goes on while its skin moves, such as fire, call `MoveOnSkin` each frame with the new pose.
- An effect can have lights: a flash with a `life`, or a glow without one, which can `flicker` and goes out when the effect is
  stopped. After `Update` they're in `gParticles.shining`, for the game to add to its own. A light's `size` is how wide what's glowing
  is, so that what it's on isn't bleached. It's `intensity.w` of a point light, which the deferred lighting uses too.
- What isn't there yet: spawning from anywhere on a mesh without bones, and drawing meshes as particles.

GPU times in milliseconds on an RTX 4080, with the optimised example at 1280 by 720 and particles a few pixels across. Larger ones
cost more to draw, by the area they cover:

| Particles | Moving | Sorting, if asked for | Drawing |
| --- | --- | --- | --- |
| 11,264 in 11 emitters | 0.008 | 0.057 | 0.014 |
| 65,536 in 64 emitters | 0.014 | 0.066 | 0.041 |
| 65,536 in one emitter | 0.015 | 0.305 | 0.106 |

`run_particles -- effect=stress copies=64 time=300` measures them (or `effect=stress_sorted`, or `copies=11`).

### Coming from Vahl's render thread

```c
gRenderThread.Start();
while (!gWindow.PollEvents())
{
    MoveThings();                                               // while the frame before this one is drawn
    hud.Draw(gHudLists.Fill());
    gRenderThread.Wait();
    gAssets.Update();                                           // nothing else is running here
    gHudLists.Swap();
    gShown = gPlayer;
    gRenderThread.Draw();                                       // the active scene. It doesn't wait
};
gRenderThread.Stop();
```

* A program can have it or not. `examples/scene` and `examples/traindefense2` do, and `examples/ui` draws on the main thread.
* Everything is handed over in one place, between `Wait` and `Draw`. In Vahl the two threads shared things like the camera, which
  could change halfway through a frame.
* `gRenderScenes` copies its views as a frame starts. Anything else that its tasks need is for the program to copy.
* `DrawLists` is a pair of `DrawList`s: one is filled on any thread while the other is drawn.
* An asset that's released isn't freed until the frames that could still use it have been drawn.
* What's on the screen is a frame behind what it would be without the thread, as it was in Vahl.

### Frame rate limit

All applications using `gFrames` can set `fps.limit=60` at launch or in the console.
Enter `fps.limit` to read the cap, `fps.limit=30` or `fps.limit=120` to change it and
`fps.limit=0` to remove it (default). Negative values also disable the limiter.
Applications that parse launch arguments should call `CmdLineParse` before `gFrames.Start()`.

The limiter waits before acquiring the next frame, outside GPU timers. Vsync, GPU load
and scheduling can further reduce the achieved rate. Use `vsync=0` where available to
test the cap independently of display refresh. The deferred demo shows the requested cap
on the GPU line and the measured frame rate above it.

### Coming from Vahl's console and profiler

Every application using `gWindow.PollEvents()` and `gFrames` gets the console, including the triangle example.
Press the grave/tilde key below Escape to toggle it. Type `?` and press Enter to list commands and variables.
`?cmds` and `?vars` list each separately. Starting the asset manager also registers `?assets`.
Use Page Up and Page Down to read older output, Up and Down for command history, and Escape to clear the input.
Paste plain ASCII text at the cursor with Ctrl+V, Cmd+V or Shift+Insert. For a block of commands,
press Enter once per line to run the visible command and load the next one. Blank lines are skipped.
Escape discards the remaining lines. Pasting alone never runs a command.

* `gFrames.Start()` starts the console. Set `gConsole.enabled = false;` before that call to disable it for a shipping build.
* Register game commands after startup with `gConsole.AddCommand`. Commands run during event polling on the main thread.
  While open, the console consumes keyboard callbacks and `gWindow.KeyHeld` returns false.
* The console keeps the latest 500 to 600 log lines, shows errors in red and leaves the application's log listener in place.
* `gFrames.End()` and `EndAndCapture` draw it last. Its bitmap font and shaders are built in. There is no asset folder,
  render scene or profiler dependency. Run `python tools/console_shaders.py` with glslc on PATH after editing the console shaders.
* When migrating an app, remove its calls to `gConsole.Start`, `Update`, `Draw` and `Stop`. The engine handles all four.

```c
gConsole.AddCommand("give", "give=coins: coins to spend", [] (string &param) { gCoins += param.to_i32(); });
```

The profiler is optional. In the scene and TrainDefense2 examples, try `show.fps`, `show.profile` and `show.profile=0`.

```c
gProfiler.AddCmdLine();                                          // show.fps, show.profile, show.text and show.functions
gProfiler.Start("white_ortho", "hack");                          // a white material and a font that draw in _systemui
gRenderScenes.AddGraphicsTask("_systemui", [] () { gProfiler.Draw(gDraw, view.orthoRect); });
...
gProfiler.Frame();                                               // first in every frame
gProfiler.Begin("bees");                                         // was PROFILE_CPU("bees")
MoveBees();
gProfiler.End();
```

* A name that it doesn't know gets a message, where Vahl said nothing. A number or string variable's name on its own shows its
  value, where Vahl set it to 0.
* There are no destructors, so each `Begin` needs its `End`, including before a `return`. `BeginGpu` and `EndGpu`, only for use
  while drawing, are `PROFILE_GPU`.
* Bars inside others are narrower and on top. They go across one 60th of a second, or twice or four times as long and so on if
  the frame needs it, and the length is at the right. Vahl's stopped at 15 ms.
* The GPU's bars are for the same frame as the threads'. The frame rate and the times in the table are averages over half a second,
  so they can be read.
* `show.functions` is new: the 25 slowest functions, with no `Begin` or `End` to write. The program has to be built with VIZC's
  `--profile`, such as by `vizcomp examples\Voyager.vzp run_scene --profile -- show.functions=1`. It times every call, so the program runs slower.

### Coming from Vahl's UI

```c
UI &hud := GetUI("hud");
hud.PlayAnim("on");
hud.AddMouseCallback("start", UIMouse.LeftPress, [] (UINode &node, UIMouse event, vec2 pos, KeyMod mod) { gSounds.Play("click"); });
...
hud.Update(cast<f32>(gFrameTimer.delta));          // once a frame
view.orthoRect = hud.Area();                       // was UpdateViewOrthoRect
hud.SetText("score", "10");
hud.Draw(gDraw);                                   // in a pass
```

* `.ui` files work as they are, and `.vui` files are the same. A misspelt field is an error, where Vahl logged it.
* All of these can be called while the UI is still loading, without `VahlAssetLoadedCallback`.
* An animation's path can be to any number in a node or its picture or text, found by reflection: `panel,transform,translate,y`.
  A path that isn't there is an error when the file loads, not when the animation plays.
* Playing an animation that's already playing starts it again. Stopping one only stops that UI's, where Vahl stopped every UI's.
* Animations and callbacks carry on when a changed file is loaded.
* A press is one event. Vahl sent one every frame while the button was held, and sent `LeftRelease` as `LeftPress`.
* The mouse finds a node where it's drawn. Vahl left out its `transform`, and only worked in pixels, which is the `Free` aspect.
* A node inside one that's scaled or rotated is scaled or rotated along with it. Vahl applied the two in the wrong order.
* `node.hidden` is new.
* A game's own kinds of node are a `UIPart`, added with `AddUIKind`. Vahl declared a `UINode_Button` but never wrote it, so it
  isn't here: any node can be clicked.

### Movies

Vahl had no movies, so this is new. `engine/media/movie.vc` plays one:

```c
Movie &movie := new Movie;
movie.Open("src:intro.ogv", "music");                              // the mixer its sound goes through
gRenderScenes.AddComputeTask("ui", [] () { movie.Upload(); });     // outside the pass: copies the picture for now
gRenderScenes.AddGraphicsTask("ui", [] () { movie.Draw(gDraw, yuv, area, 0xFFFFFFFF); });
... if (movie.Finished()) { movie.Close(); };
```

* Movies are Theora video with Vorbis sound in an Ogg file (`.ogv`). All three libraries are BSD and plain C, so they build like
  zlib. The top of `engine/media/theora.vc` has the ffmpeg command that makes one. Theora files are bigger than AV1 ones (the two
  Eldervane intros, 7 minutes of 1080p, are 270 MB), so `MovieDecoder` (`engine/media/movie_decoder.vc`) keeps the codec apart
  from the player, for another decoder to take its place.
* libtheora is built without its x86 assembly. It still decodes 1080p at about 240 frames a second on one core.
* A thread of its own decodes four pictures and half a second of sound ahead, reading the file as it goes: movies are never
  loaded whole or cached in `data:`.
* The sound is the clock. The picture shown is the one whose time has come by what has been heard, late ones are skipped, and when
  the sound runs out the clock carries on. A movie without sound keeps time by the clock alone.
* The picture is three `R8_UNORM` textures (Y, Cb and Cr) and the material's shader makes the colour; the top of `movie.vc` has
  one. They are `GpuTexture.MakeUpdatable` textures, two of each, filled in turn with `CopyFrom`, so the GPU can still be drawing
  the frame before.
* Its sound is a `SoundStream` in `gSounds`: sound put in as it's made, which the mixer takes out at the stream's own frequency.
  Anything else that makes sound as it goes can use one.
* The Xiph libraries are built through `native/xiph_*.c`, each of which includes one library's files, so that a game's `.vzp`
  needs only `native\*.c`. Their `#include <ogg/ogg.h>` lines were changed to relative paths, as vizcomp gives C files no include
  folders, `memchr` (in vcruntime, which VIZC programs don't link) has a copy in `xiph_ogg.c`, and two `static`s that clash in one
  file are renamed there.
* Left out until something needs them: seeking, pausing, looping, pixels that aren't square, and more than two channels of sound
  (the first two are played).

### Coming from Vahl's sound

* `sounds.shad` works as it is, and `.snd` files are the same. `gSounds.Load("sounds")` reads it.
* Sounds play at the speed they were recorded at. Vahl played every file as if it were 48000 Hz, so most of TrainDefense2's, which
  are 44100 Hz, were 9% too fast, and `achieve` and `turretjoin` more than twice as fast. Those with a `pitch` in `sounds.shad`
  might need it changed.
* A sound's `volume` range works. Vahl ignored it, and used the volume given to `PlaySound` twice.
* `Pause` and `Resume` work. Vahl's mixer didn't look at them.
* A mono sound is the same in both ears. In Vahl the right one was a moment ahead.
* Volume changes, pausing and stopping are smoothed over 21 ms, so they don't click.
* Sounds are mixed as they're needed. Vahl mixed on a timer, and threw a piece away when there was enough waiting.
* Two mixers can use one reverb. Each mixer has its own echoes.
* `show.sound` is `gSounds.DrawTable`, for a program to call.
* A machine with no sound device runs silently. Vahl stopped.
* `SoundStream` and `PlayStream` are new: sound that the program makes as it goes, such as a movie's.
* Left out: `PlaySound3D`. Vahl kept a sound's position but never used it.

### Coming from Vahl's assets

```c
gAssets.Start();                                // after the window, gGpu and gFrames, with "src:" and "data:" mounted
i32 pass = AddRenderPass("main", color, depth); // before loading materials that draw in it
StaticMesh &room := GetMesh("viking_room");     // loads in the background, with its material, shader and textures
...
room.Draw(pass);                                // nothing until it has loaded
gAssets.Release(room);
```

* TrainDefense2's `.shader`, `.material`, `.obj` and picture files work as they are. Textures and meshes come out byte for byte
  as Vahl builds them.
* There are no destructors, so what `GetTexture` and the like give has to be released by hand, once for each time it was got.
* `IsLoaded` is true once everything the asset needs has loaded too, so nobody waits for callbacks. A texture that can't be
  loaded is white, and a material whose shader can't be doesn't draw.
* `"data:"` is made again when the newest source file is newer. Vahl compared the oldest, so changing only a `.tex` did nothing.
* `gAssets.Refresh()` looks for changed source files, and `gAssets.Update()` swaps in what was loaded from them. If a change
  doesn't load, the old one stays. Both are the same on every platform, where Vahl used Windows's file notifications.
  `gAssets.ReloadNow()` does it all at once, for a game's own "rebuild what changed" (an editor's play button).
* A shader's uniforms can be any struct in the program whose name starts with `UBO_`, with nothing to register. One that GLSL
  would lay out differently is an error. In a game's own struct, `texidx4`, `smpidx4` and `imgidx4` members are the ones that
  materials fill in with textures, samplers and images.
* Compiling a shader reports errors with the `.shader` file's own line numbers. Whole numbers from the vertex to the fragment
  shader are `flat`, as GLSL insists.
* `SetUniform_vec4("blendColor", v)` is now `UBO_Material &u := material.Uniforms(pass); if (u.valid) { u.blendColor = v; };`.
* A mistake in a material (a name the struct doesn't have, a sampler without six letters) is an error. Vahl carried on.
* Meshes can also come from binary `.fbx` files (`fbx.vc`), which Vahl never read: placed by their Models' transforms, in
  metres with +y up, and drawn with the material named after the `.fbx` file. A `.obj` beside one wins.
* Skinned meshes and animations are new too, also from `.fbx` (`GetSkinnedMesh`, `GetAnimation`): up to 4 bones a vertex
  (`Vertex_p3f_t2f_c4b_j4b_w4b`) and 128 a mesh, one part for each material the file names, and animations sampled 30
  times a second into keys matched to the mesh's bones by name. `SkinnedMesh.Pose`/`PoseBlend` work out the bones and
  `Draw` puts them in the material's `UBO_Skinned` block, for the shader to skin with. Clusters' `Transform`s don't place
  the mesh, as Unreal writes something else there; its Models do.
* Textures have mips. A `.tex` file beside the picture, which Vahl never read, can turn them off (`mips: false`) or set its
  format (`format: R8G8B8A8_UNORM`, for normals).
* A shader has one set of pipelines, which its materials share.
* A texture the program draws on is made with `MakeTargetTexture`, and materials use it by name.
* `.vatex`, `.vashdr` and `.vamat` files have changed, so keep Voyager's `"data:"` apart from Vahl's.
* Left out until something needs them: the asset server, and choosing what a platform's compiled files are.

### Coming from TrainDefense2

`examples/traindefense2` is its `Application` and `Terrain`, using its own files. It draws the same picture as the C++ game, to
the pixel, from where the camera starts.

* `Terrain` is four files: `terrain_height.vc`, `terrain_tree.vc`, which picks the squares to draw, `terrain_mesh.vc` and
  `terrain.vc`,   which draws them. Only the last needs a graphics card.
* `TerrainHeight` uses the same height for the plains as the shaders. In the C++ it still had an older one (`* 64 + 64`, where the
  shaders have `* 128 + 32`), so the height it gave wasn't the land's. `CalcHeight` was a second copy of it, and is gone.
* Squares aren't limited to 1024, which nothing checked. If more than 256 are to be drawn, those left over aren't, where the C++
  used one image for two of them.
* The land is made again when its shader changes. From far outside the world it's still drawn, where the C++ drew it 64 wide.
* The keyboard and mouse move the camera too. What the C++ had commented out (bees, particles, rooms and UI) is `show.extras=1`.
* `StaticMesh.DrawParts` draws part of a mesh in each place.

### Coming from Vahl's PIL

* `PIL` is split up: `gWindow`, `gGpu` and `gFrames`. `VKEY_A` is `Key.A`, `VKEY_1` is `Key.N1` and `VKEYMOD_CTRL` is `KeyMod.Ctrl`.
* Passes are drawn with Vulkan 1.3's dynamic rendering, so there are no render pass or framebuffer objects to remake when the
  window changes size.
* `gFrames.Begin` makes the swapchain again by itself when the window has changed size, and returns false while it's minimised.
  In Vahl a swapchain that went out of date stopped drawing until a resize event came.
* A graphics card is chosen before built-in graphics; Vahl took the first device.
* `KeyToAscii` follows the player's keyboard layout, instead of always a US one.
* A window saved on a display that's gone opens where it can be seen.
* Joysticks can be plugged in while the game runs. A gamepad's sticks, triggers and buttons have the same numbers whichever one
  it is, those an Xbox controller had in Vahl. `gWindow.KeyHeld(key)` is for keys that are held down.
* `gFrames.EndAndCapture` gives a frame's pixels.
* Textures and samplers are numbers in two big arrays, as in Vahl, but one is written when it's made, not all of them every
  frame while the GPU reads them.
* All pipelines share one layout. The uniforms are set 1 in every shader, with global, view, model and material blocks at
  bindings 0 to 3, instead of a set each, so a material has no descriptors of its own. `gBindings.SetUniforms` is `UpdateUBO`.
* Uniform memory is 4 MB for each frame in progress. Vahl's 1 MB was shared, and could be overwritten while the GPU read it.
* `Destroy` on a texture, geometry or pipeline waits by itself until the GPU has finished (`gGpu.Later` is `AddDeferredTask`).
* Textures can be made on any thread. They can have mips, which Vahl had the code for but never made. Geometry that doesn't
  change is in the graphics card's own memory.
* A pipeline's vertex inputs come from its vertex struct by reflection, so a new vertex format is only a struct.
* `SamplerWrap_MirrorRepeat` and `MirrorClamp` did each other's job in Vahl.
* Vahl had arrays of 3D and cube textures too, which nothing put anything in. They're left out until something needs them.
* `gFrames` draws on whichever one thread calls it. `gRenderThread` is a thread for it: see below.

### Coming from Vahl's core

* A command-line variable is an ordinary global, so code just reads `gShowFps`. `CmdLineAdd` gives it its name, and can come
  before or after the command line is read.
* `LOG(File, STR("x {}", n))` is `Log("File", string.format("x {}", n))`. `Assert` is VIZC's `assert`, which debug builds check.
* The log file is written straight away instead of by a thread, so a crash doesn't lose the last lines. It has everything
  logged before it was opened too. Vahl gave `logenable` to two variables; turning off the file is now `logtofile=0`.
* `VahlAddTask` and the like will be `AddTask` on a `WorkerFarm`. `Stop` finishes the tasks that are waiting; Vahl dropped them.
* `Module` is an interface. `gModules.Add` says when a module starts and updates.
* A `#` comment in a `.shad` file ends with its line. In Vahl it hides the rest of the file. Nodes without values are now
  written on their own line, and values are quoted when they need it, which Vahl reads too.

### Coming from Vahl's strings

* Splitting in two is `StringSplitAt`, and into a list is `StringSplit`. Both take the delimiter as a character: `','`.
* Most helpers are VIZC's own string methods: `StringPart` is `s.substring(start, end)`, `StringFind` is `s.find(c)`, and there are
  `s.trim()`, `s.replace(a, b)`, `s.to_i32()` and `s.to_f32()`. `==` compares exactly, and `s.equals_ignore_case(x)` is `StringEqual`.
* `StringSplitIntoFileParts` is `path_split` in VizC's `std/text.vc`, which returns a `path_parts` with all four parts.
* `StringHash64` gives an `i64`, as `hashtable` keys are, with the same bits as Vahl's.
* `StringAddPath` is `path_join`, which joins with `/`, not `\`, and leaves a path that already ends in either alone.
* `StringToLowerCase(s)` is `s.lower()`.
* `StringToUnicode` is `utf8_to_codes`, which checks the whole character, so bad or cut off UTF-8 gives its bytes; Vahl read past the end.

### Coming from Vahl's files and serializer

* `gFileManager` is the file manager. It starts with nothing mounted: the engine's start-up will mount Vahl's folders.
* `OpenFile` fills in a `FileHandle` and returns whether it opened, and `CloseFile` takes the same handle.
* A file a program writes is there at once. `Rescan` is only for changes made by other programs.
* The serializer and compression make the same bytes as Vahl's, so files either one wrote work in both.
* `<<`, `>>` and `WriteVec3` and the like are now `Write` and `Read`, which take a `pointer` to anything and use reflection.
  They do numbers, enums, strings, structs and arrays, inside each other too:
  ```c
  pointer p := settings;
  writer.Write(p);
  ```
  An enum is saved in its own size, so one that Vahl wrote with `WriteU8` has to be an `enum Name : u8`.
* Reading past the end sets the reader's `error` and gives zeros and empty strings, instead of stopping the program.
* Bugs not brought over: `DeleteFile` looked for the file system's name instead of the file's; `WriteQuat` left out `w`, and
  `WriteVolume` wrote `y` in place of `z` (nothing used either).
* Left out, as nothing uses them: `.rkv` archives and exclude lists, the compressed stream, fixed size and size counting
  serializers (the stream reader never read anything), and the file change callbacks, which nothing called.

### Coming from Vahl's maths

| Vahl | Voyager |
| --- | --- |
| `dot(a, b)`, `cross(a, b)`, `length(v)`, `normalize(v)`, `min(a, b)` | `a.dot(b)`, `a.cross(b)`, `v.length()`, `v.normalized()`, `a.min(b)` |
| `lerp(a, b, t)` | `a.lerp(b, t)`, or `a.lerp_each(b, t)` when `t` is a vector |
| `Min`, `Max`, `Clamp`, `Abs`, `Lerp`, `InvLerp` | the type goes in the name: `min_f32`, `clamp_i32`, `lerp_f32` |
| `Interp(a, b, t)` | `lerp_f32(a, b, t)` |
| `vec3::zero`, `mat4x4::zero` | `vec3 v;` (everything starts at 0) |
| `mat4x4::ident` | `mat_identity()` |
| `color`, with `r g b a` | `vec4`, with `x y z w` |
| `volume::overlaps`, which didn't compile | works, with the same edge rules as `rect` |

Four things differ on purpose, because Vahl had them wrong:

* `LookAt` (now `mat_look_at`) had `x.y` where `z.y` belongs, so cameras looking up or down were skewed.
* `Round` left a float unrounded. `round_to_i32` returns the nearest `i32`.
* `Sign` of a negative int was -2147483647. `sign_i32` gives -1.
* `RandomU32` over every possible value divided by zero.

Left out because nothing uses them: `SmoothCD`, `MinMax`, `MinMaxRange`, `frustum`, `irect` and `ivolume`.
Hashing a vector comes with the vertex code that needs it.
