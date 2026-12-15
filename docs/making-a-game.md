# Making a game in Voyager

This takes you from an empty PC to a small game: a spinning crate, a glow and vignette over it, and a score with a button
to hit it. Each section adds to the one before, so you can stop at any of them and have something that runs.

![The finished game](making-a-game.png)

1. [Install](#1-install)
2. [Build and run](#2-build-and-run)
3. [Your first game](#3-your-first-game)
4. [Drawing text](#4-drawing-text)
5. [Drawing models](#5-drawing-models)
6. [Post processes](#6-post-processes)
7. [Creating UI](#7-creating-ui)
8. [Going further](#8-going-further)

Games are written in VIZC. Its [README](https://github.com/madpuppet/VizC) is the language reference. The three things that
catch people out are that every block ends with `;` (`};`), nothing converts by itself (`cast<f32>(n)`), and references are bound with `:=`.

## 1. Install

Voyager runs on 64-bit Windows, and needs a graphics card with Vulkan 1.3.

| What | Where from | Notes |
| --- | --- | --- |
| Visual Studio 2026 | Visual Studio Installer | With C++ desktop development and **C++ Clang Compiler for Windows**. VizC uses clang to make the exe. |
| Vulkan SDK, 1.3 or later | [vulkan.lunarg.com](https://vulkan.lunarg.com/sdk/home) | Sets `VULKAN_SDK`. Open a new console afterwards. |
| SDL3 | [SDL's releases](https://github.com/libsdl-org/SDL/releases) | `SDL3-devel-<version>-VC.zip`. This guide was tested with 3.4.12. |

1. Clone the repositories beside each other. TrainDefense2 is where the fonts and other example files come from.

   ```powershell
   git clone https://github.com/madpuppet/VizC.git C:\Projects\VizC
   git clone https://github.com/madpuppet/Voyager.git C:\Projects\Voyager
   git clone https://github.com/madpuppet/TrainDefense2.git C:\Projects\TrainDefense2
   ```

2. Open `C:\Projects\VizC\vizcomp.slnx` in Visual Studio and build **Release | x64**. That makes the compiler,
   `C:\Projects\VizC\bin\x64\Release\vizcomp.exe`.

3. Put that folder on your `PATH`, then open a new console:

   ```powershell
   [Environment]::SetEnvironmentVariable("Path", [Environment]::GetEnvironmentVariable("Path", "User") + ";C:\Projects\VizC\bin\x64\Release", "User")
   ```

4. Copy `SDL3.lib` and `SDL3.dll` from the zip's `lib\x64` folder to `C:\Projects\VizC\third_party\SDL3\lib\x64`. Or leave them
   where they are, and set the environment variable `SDL3_DIR` to their folder.

5. Check that it all works. A triangle should appear in a window:

   ```powershell
   cd C:\Projects\Voyager
   vizcomp examples\Voyager.vzp run_triangle
   ```

## 2. Build and run

`vizcomp` builds everything from a project file, `.vzp`, which lists *targets*. A target is built only if something it uses has
changed, and the ones it depends on are built first. There are no other build scripts.

```powershell
vizcomp examples\Voyager.vzp run_release              # build TrainDefense2 if it needs it, and run it
vizcomp examples\Voyager.vzp                          # the same, as run_release is the default target
vizcomp examples\Voyager.vzp run_scene -- vsync=0     # what's after -- goes to the program
vizcomp examples\Voyager.vzp --targets                # what else there is
```

### A project of your own

Make a folder for the game beside Voyager, with a folder for its assets. Copy in the font, the white texture and the shaders that
draw them, as Voyager has no assets of its own:

```powershell
mkdir C:\Projects\MyGame\assets
cd C:\Projects\MyGame
$from = "C:\Projects\TrainDefense2\assets"
copy $from\shaders\standard_ortho.shader, $from\shaders\sdf_ortho.shader, $from\system\white.png, $from\system\white_ortho.material assets
copy $from\fonts\vahl_font.fnt, $from\fonts\vahl_font_page0.* assets
```

Save this as `MyGame.vzp`:

```c
// vizcomp MyGame.vzp                 build if something has changed, and run
// vizcomp MyGame.vzp run_debug       the same, with every check on
// vizcomp MyGame.vzp --targets       what else there is
default = run_release;

VOYAGER  ?= "..\Voyager";
SDL3_DIR ?= "$(VIZC)\third_party\SDL3\lib\x64";

// The C code the engine uses.
target native
{
    sources = "$(VOYAGER)\native\*.c", "$(VOYAGER)\native\zlib\*.c", "$(VIZC)\lib\vulkan_ext.c";
    flags = -DNO_GZIP, -D_CRT_SECURE_NO_WARNINGS;
    output = "build\native\voyager_native.lib";
};

target release
{
    depends = native;
    sources = "main.vc";
    imports = "$(VOYAGER)\engine", "$(VOYAGER)\engine\platform\windows";
    libs = "$(SDL3_DIR)\SDL3.lib", "$(VULKAN_SDK)\Lib\vulkan-1.lib";
    copy = "$(SDL3_DIR)\SDL3.dll";
    output = "build\mygame.exe";
    run_in = ".";                            // where it looks for assets and renderscene.shad
};

target debug   : release { flags = --debug;   output = "build\mygame_debug.exe"; };
target inspect : release { flags = --profile; output = "build\mygame_inspect.exe"; };

target run_release : release { flags = --run; };
target run_debug   : debug   { flags = --run; };
target run_inspect : inspect { flags = --run; };
```

| Command | |
| --- | --- |
| `vizcomp MyGame.vzp` | Builds it and runs it: `-O2`, with no checks. |
| `vizcomp MyGame.vzp run_debug` | Stops at empty references and failed `assert`s with the file and line. Use this one while you work. |
| `vizcomp MyGame.vzp release` | Builds it without running it. |
| `vizcomp MyGame.vzp run_inspect` | Builds it with `--profile`, so VizC's live inspector can look inside it as it runs. Start the inspector in another console with `vizcomp ..\VizC\examples\examples.vzp run_inspector`. |
| `vizcomp MyGame.vzp release --force` | Builds it even if nothing has changed. |

More source files don't go in the project: `import "player.vc";` from `main.vc` is enough. All the fields a target can have are under
"Project files" in VizC's README.

## 3. Your first game

A frame is made of *passes*, each drawing on the window or on a texture, and a *scene* says which passes to draw and in what order.
They're in a text file. Save this as `assets\renderscene.shad`:

```yaml
pass: ui
    colorAttachment: swapChainColor
        clear: 0.05 0.1 0.15 1

scene: game
    pass: ui
```

Save this as `main.vc`. It's a whole program, and draws one line of text:

```c
import "assets/assets.vc";
import "core/cmdline.vc";
import "core/settings.vc";
import "core/time.vc";
import "render/render_scene.vc";

struct Game                            // everything the game keeps
{
    View screen;                       // what 2D drawing sees
    Material &white;
    Font &font;
    f32 time;
};
Game gGame;

void Start()
{
    gGame.white := GetMaterial("white_ortho");
    gGame.font := GetFont("vahl_font");

    gRenderScenes.SetView("ui", gGame.screen);
    gRenderScenes.AddGraphicsTask("ui", [] () { DrawUI(); });
    gRenderScenes.SetActiveScene("game");
};

void Update(f32 step)
{
    gGame.time += step;
    f32 aspect = cast<f32>(gWindow.PixelWidth()) / cast<f32>(max_i32(gWindow.PixelHeight(), 1));
    gGame.screen.orthoRect = { 0.0, 0.0, 1080.0 * aspect, 1080.0 };      // always 1080 high, whatever the window's size
};

void DrawUI()
{
    rect all = gGame.screen.orthoRect;
    gGame.font.DrawText(gDraw, "Hello, Voyager", all, 0.0, Alignment.Center, 96.0, { 1.0, 0.8, 0.3, 1.0 }, 4.0, TextFlags.None);
};

i32 main(array<string> &args)
{
    pointer p := gVSync; CmdLineAdd("vsync", "wait for the display", p);
    p := gValidation; CmdLineAdd("validation", "check Vulkan calls", p);
    CmdLineParse(args);

    PlatformMakeFolder("build/local");
    PlatformMakeFolder("build/data");
    gFileManager.MountFolder("local", "build/local", 2);         // settings and the log
    gFileManager.MountFolder("src", "assets", 1);                // the files you edit
    gFileManager.MountFolder("data", "build/data", 0);           // what the engine makes from them
    gSettings.Load();

    if (!gWindow.Open("My game", false) || !gGpu.Start() || !gFrames.Start()) { return 1; };
    gAssets.Start();
    if (!gRenderScenes.Load("src:renderscene.shad")) { return 1; };
    Start();

    i64 checked = timer_now();
    while (!gWindow.PollEvents())
    {
        gProfiler.Frame();                                       // for the live inspector
        gFrameTimer.Update();
        if (SecondsSince(checked) >= 1.0) { gAssets.Refresh(); checked = timer_now(); };     // reload files that were saved
        gAssets.Update();
        Update(cast<f32>(gFrameTimer.delta));

        if (!gFrames.Begin()) { sleep_ms(10); continue; };       // minimised
        gRenderScenes.Draw();
        gFrames.End();
    };

    gRenderScenes.Stop();
    gAssets.Stop();
    gFrames.Stop();
    gGpu.Stop();
    gWindow.Close();
    gFileManager.UnmountAll();
    return 0;
};
```

Run `vizcomp MyGame.vzp`. The first run takes a moment longer, as it compiles the shaders.

How it fits together:

* **The order matters.** It's the window, the graphics card, frames, assets, the render scene and then your materials. They stop in the
  opposite order.
* **`Update` moves things and the tasks draw them.** `AddGraphicsTask` gives a pass a function to call every frame, and a pass can
  have several.
* **Assets go by name**: `GetFont("vahl_font")` finds `vahl_font.fnt` in any folder under `assets`. So two files can't have the same name,
  even in different folders.
* **Assets load in the background.** You get the reference at once, and drawing with it does nothing until it's ready. `IsLoaded()` says when.
* **Assets reload when you save them**, while the game runs. That's what `gAssets.Refresh` and `Update` in the loop are for.
  `renderscene.shad` is the exception: restart to see changes to it.
* **Mistakes are printed in the console**, with the file's name, and for shaders the line.

### Keys and the mouse

`gWindow.KeyHeld(Key.W)` is for keys that are held down. `gWindow.mouse` is in pixels from the bottom left, and `gWindow.pressed`,
`released` and `buttons` are the mouse buttons. `gWindow.JoystickAxis(0)` is the left stick. [Section 7](#7-creating-ui) has a callback for
a key being pressed.

## 4. Drawing text

```c
gGame.font.DrawText(gDraw, "Hello, Voyager", all, 0.0, Alignment.Center, 96.0, { 1.0, 0.8, 0.3, 1.0 }, 4.0, TextFlags.None);
```

In order, those are:

| | |
| --- | --- |
| `gDraw` | The list to draw in. `gDraw` is for use in tasks. |
| `"Hello, Voyager"` | One line of UTF-8 text. |
| `all` | The `rect` it goes in: `x`, `y`, width and height, with **y going up** from the bottom left. |
| `0.0` | The depth. |
| `Alignment.Center` | Where in the rect: `TopLeft`, `TopCenter`, ... `BottomRight`. |
| `96.0` | The size, in the view's units. |
| `{ 1.0, 0.8, 0.3, 1.0 }` | The colour: red, green, blue and alpha. |
| `4.0` | How far down and right its shadow goes, or `0.0` for none. |
| `TextFlags.None` | `ScaleToFit` shrinks text that's too wide. `PixelPerfect` starts characters on whole numbers. |

The units are up to you: they're what you put in the view's `orthoRect`. The game above always uses 1080 from bottom to top, so text stays the
same size compared with the window.

This draws text in a box that's as wide as it needs to be. Call it from `DrawUI`:

```c
void DrawStatus()
{
    string text = string.format("Score {}   Best {:.1f}", 10, 12.5);
    f32 wide = gGame.font.CalcWidth(text, 40.0) + 40.0;          // in the same units as orthoRect
    rect box = { 30.0, 30.0, wide, 60.0 };
    gDraw.UseMaterial(gGame.white);
    gDraw.AddQuad(box, 0.0, 0x80000000);                         // half-transparent black
    gDraw.AddOutline(box, 0.0, 0xFFFFFFFF);
    gGame.font.DrawText(gDraw, text, box, 0.0, Alignment.Center, 40.0, { 1.0, 1.0, 1.0, 1.0 }, 3.0, TextFlags.None);
};
```

* `UseMaterial` says what the shapes after it are drawn with. `DrawText` uses its own, so set yours again after it.
* Colours in `AddQuad` are `0xAABBGGRR`. `ColorToU32` makes one from a `vec4`.
* `white_ortho` blends with *pre-multiplied* alpha: multiply red, green and blue by alpha first, so white at half strength is `0x80808080`.
* `StartPrimitive`, `AddVert` and `EndPrimitive` draw any other triangles or lines. See `engine\render\draw.vc`.

**Your own fonts** are made from a `.ttf` with [MPFont](https://github.com/madpuppet/MPFont), as a `.fnt` file and a picture for each page of
characters. Each page needs a material called `<font>_page0.material`. Copy `vahl_font_page0.material` and change its `tex`.

## 5. Drawing models

Models are `.obj` files. Each uses one material, and a material says which shader, textures and settings to draw with in each pass.

**1. Add a pass for the 3D world**, before the UI. Now `main` clears the window, and `ui` draws over it. Change `assets\renderscene.shad` to:

```yaml
pass: main
    colorAttachment: swapChainColor
        clear: 0.05 0.1 0.15 1
    depthAttachment: swapChainDepth
        clear: 1 0

pass: ui
    colorAttachment: swapChainColor

scene: game
    pass: main
    pass: ui
```

**2. Add the model.** Save this crate as `assets\crate.obj`, or export one of your own:

```
mtllib crate.mtl
v -5 -5 -5
v  5 -5 -5
v  5  5 -5
v -5  5 -5
v -5 -5  5
v  5 -5  5
v  5  5  5
v -5  5  5
vt 0 0
vt 1 0
vt 1 1
vt 0 1
vn  0  0 -1
vn  0  0  1
vn -1  0  0
vn  1  0  0
vn  0 -1  0
vn  0  1  0
f 4/4/1 3/3/1 2/2/1 1/1/1
f 5/1/2 6/2/2 7/3/2 8/4/2
f 1/1/3 5/2/3 8/3/3 4/4/3
f 6/1/4 2/2/4 3/3/4 7/4/4
f 1/1/5 2/2/5 6/3/5 5/4/5
f 8/1/6 7/2/6 3/3/6 4/4/6
```

The name in the `mtllib` line picks the material: `crate.mtl` means `crate.material`. The `.mtl` file itself isn't read.

**3. Add its material**, `assets\crate.material`:

```yaml
renderpass: main
    shader: lit
    blend: opaque
    cull: back
    zread: true
    zwrite: true
    ubo: UBO_Material
        blendColor: 0.9, 0.55, 0.25, 1
        tex: white
        smp: lllrrn
```

`tex` is the picture's name without its extension, so for a texture of your own put `crate.png` in `assets` and write `tex: crate`.
The six letters of `smp` are the filter when smaller, when bigger and between mips (`l` linear or `n` nearest), wrapping across and down
(`r` repeat, `c` clamp, `m` mirror), and `n` for no shadow comparison.

`blend` is `opaque`, `blend` (ordinary alpha), `alpha` (pre-multiplied), `additive` or `subtractive`.

**4. Add its shader**, `assets\lit.shader`. It's GLSL, with Voyager's own lines at the top for what goes in and out:

```glsl
UBO_Material Material;

VS_IN Vertex_p3f_t2f_c4b

VS_TO_FS vec3 normal
VS_TO_FS vec2 uv

FS_OUT vec4 outColor

VERTEX_SHADER_CODE

void main()
{
    gl_Position = View.proj * View.view * Model.model * vec4(pos, 1.0);
    normal = mat3(Model.model) * (color.xzy * 2.0 - 1.0);       // the mesh loader keeps the normal in the colour
    uv = texCoord;
}

FRAGMENT_SHADER_CODE

void main()
{
    vec3 toLight = normalize(vec3(0.4, 0.8, -0.5));
    float light = 0.25 + 0.75 * max(dot(normalize(normal), toLight), 0.0);
    vec4 tex = texture(sampler2D(globalTextures2d[Material.tex[0].x], globalSamplers[Material.smp[0].x]), uv);
    outColor = vec4(tex.rgb * Material.blendColor.rgb * light, 1.0);
}
```

Every shader can also use `Global.time`, `View`, `Model` and the materials' textures without declaring them.

**5. Draw it.** Add these to `Game`:

```c
    View camera;                       // what 3D drawing sees
    StaticMesh &crate;
```

Add these to `Start`, before the `ui` lines:

```c
    gGame.crate := GetMesh("crate");
    gGame.camera.fov = deg_to_rad(60.0);
    gGame.camera.nearPlane = 0.1;
    gGame.camera.farPlane = 100.0;
    gGame.camera.camera = mat_look_at({ 0.0, 2.0, -5.0 }, { 0.0, 0.0, 0.0 }, { 0.0, 1.0, 0.0 });

    gRenderScenes.SetView("main", gGame.camera);
    gRenderScenes.AddGraphicsTask("main", [] () { DrawWorld(); });
```

And this is the pass's task:

```c
void DrawWorld()
{
    UBO_Model place;
    place.model = mat_scale({ 1.5, 1.5, 1.5 }) * mat_euler(0.0, gGame.time, 0.0) * mat_translate({ 0.0, 0.0, 0.0 });
    pointer p := place;
    gBindings.SetUniforms(UniformSlot.Model, p);
    gGame.crate.Draw(gDrawPass);

    array<UBO_Model> row;                                        // many of one model
    countup<i> 0..4
    {
        UBO_Model one;
        one.model = mat_scale({ 0.4, 0.4, 0.4 }) * mat_translate({ cast<f32>(i - 2) * 1.2, -1.2, 1.5 });
        row.append(one);
    };
    gGame.crate.DrawInstances(gDrawPass, row, nullptr);
};
```

* **+x is right, +y is up and +z goes into the screen.** Triangles face you when their corners go clockwise.
* Matrices apply from left to right: scale, then turn, then move. Angles are in radians.
* `SetUniforms(UniformSlot.Model, ...)` comes before `Draw`, as it says where the model goes.
* `mat_look_at(eye, target, up)` gives the camera's own place in the world. Change `gGame.camera` in `Update` to move it.
* Models come in at **a tenth of their size**, so 10 units in Blender are 1 in the game.
* A model made with z up needs turning: start its matrix with `mat_euler(-1.5707963, 0.0, 0.0)`.
* The loader puts each corner's normal in its colour, which is why `lit.shader` reads it from there.

**A model made in code** works like any other:

```c
StaticMesh &MakeFloor()
{
    u32 up = ColorToU32({ 0.5, 0.5, 1.0, 1.0 });                 // the normal 0,1,0, kept as x, z, y
    array<Vertex_p3f_t2f_c4b> corners = {
        { { -5.0, -2.0, -5.0 }, { 0.0, 0.0 }, up }, { { -5.0, -2.0, 5.0 }, { 0.0, 1.0 }, up },
        { { 5.0, -2.0, 5.0 }, { 1.0, 1.0 }, up }, { { 5.0, -2.0, -5.0 }, { 1.0, 0.0 }, up } };
    array<u32> triangles = { 0, 1, 2, 0, 2, 3 };                 // clockwise, seen from above
    return MakeMesh("floor", corners, triangles, "crate");
};
```

## 6. Post processes

A post process draws the finished scene again through a shader. So the scene has to go on a texture instead of the window, and then a pass
for each effect reads one texture and draws on the next, with the last drawing on the window. Here there are two:

```
main ──► sceneColor ──┬──► glow ──► glowColor ──┐
                      └─────────────────────────┴──► post ──► the window ◄── ui
```

**1. Add the textures and passes** to `assets\renderscene.shad`:

```yaml
texture: sceneColor
    format: R8G8B8A8_UNORM

texture: sceneDepth
    format: D32_SFLOAT

texture: glowColor
    size: 480 270
    format: R8G8B8A8_UNORM

pass: main
    colorAttachment: sceneColor
        clear: 0.05 0.1 0.15 1
    depthAttachment: sceneDepth
        clear: 1 0

pass: glow
    colorAttachment: glowColor

pass: post
    colorAttachment: swapChainColor

pass: ui
    colorAttachment: swapChainColor

scene: game
    pass: main
    pass: glow
    pass: post
    pass: ui
```

A texture without a `size` is always the window's size. The `ui` pass comes after the effects, so text stays sharp.

**2. Add the glow.** It keeps the bright parts of the scene and blurs them. Save this as `assets\glow.shader`:

```glsl
UBO_Material Material;

VS_TO_FS vec2 uv

FS_OUT vec4 outColor

VERTEX_SHADER_CODE

void main()
{
    uv = vec2((gl_VertexIndex << 1) & 2, gl_VertexIndex & 2);    // 0,0  2,0  0,2
    gl_Position = vec4(uv * 2.0 - 1.0, 0.0, 1.0);                // one triangle, bigger than the screen
}

FRAGMENT_SHADER_CODE

void main()
{
    vec2 texel = vec2(1.0 / 480.0, 1.0 / 270.0);
    vec3 total = vec3(0.0);
    float weights = 0.0;
    for (int y = -6; y <= 6; y++)
    {
        for (int x = -6; x <= 6; x++)
        {
            float weight = exp(-float(x * x + y * y) / 16.0);
            vec3 c = texture(sampler2D(globalTextures2d[Material.tex[0].x], globalSamplers[Material.smp[0].x]), uv + vec2(x, y) * texel).rgb;
            total += max(c - 0.4, 0.0) * weight;                 // only the bright parts
            weights += weight;
        }
    }
    outColor = vec4(total / weights, 1.0);
}
```

There's no `VS_IN`, as the vertex shader makes the triangle itself. A `tex` in a material can name any texture in the render scene.
This is `assets\glow.material`:

```yaml
renderpass: glow
    shader: glow
    blend: opaque
    cull: none
    zread: false
    zwrite: false
    ubo: UBO_Material
        tex: sceneColor
        smp: lllccn
```

**3. Put it together.** This shader adds the glow to the scene, darkens the corners, and flashes white when the game says so.
Save it as `assets\post.shader`:

```glsl
UBO_Post Material;

VS_TO_FS vec2 uv

FS_OUT vec4 outColor

VERTEX_SHADER_CODE

void main()
{
    uv = vec2((gl_VertexIndex << 1) & 2, gl_VertexIndex & 2);
    gl_Position = vec4(uv * 2.0 - 1.0, 0.0, 1.0);
}

FRAGMENT_SHADER_CODE

vec3 Sample(int i) { return texture(sampler2D(globalTextures2d[Material.tex[i]], globalSamplers[Material.smp[i]]), uv).rgb; }

void main()
{
    vec3 c = Sample(0) + Sample(1) * Material.settings.x;        // the scene, and its glow
    float edge = length(uv - 0.5) * 1.414;                       // 0 in the middle, 1 in the corners
    c *= 1.0 - edge * edge * Material.settings.y;
    c = mix(c, vec3(1.0), Material.settings.z * 0.5);
    outColor = vec4(c, 1.0);
}
```

Its settings are a struct of your own, so the game can change them. Any struct in the program whose name starts with `UBO_` will do. Add this to
`main.vc`, above `Game`:

```c
struct UBO_Post { vec4 settings; texidx4 tex; smpidx4 smp; };     // settings: glow, vignette, flash
```

Use only `vec4`, `ivec4`, `mat4x4`, `texidx4` and `smpidx4` in it, as those are laid out the same way in VIZC and GLSL. The material gives their
starting values, and fills in the numbers of the textures and samplers from their names. This is `assets\post.material`:

```yaml
renderpass: post
    shader: post
    blend: opaque
    cull: none
    zread: false
    zwrite: false
    ubo: UBO_Post
        settings: 1.5, 0.6, 0, 0
        tex: sceneColor, glowColor
        smp: lllccn, lllccn
```

**4. Draw them.** Add these to `Game`:

```c
    Material &glow;
    Material &post;
    f32 flash;                         // 1 just after a hit, then down to 0
```

Add these to `Start`, before the `ui` lines:

```c
    gGame.glow := GetMaterial("glow");
    gGame.post := GetMaterial("post");
    gRenderScenes.AddGraphicsTask("glow", [] () { if (gGame.glow.Bind(gDrawPass)) { gFrames.Draw(0, 3); }; });
    gRenderScenes.AddGraphicsTask("post", [] () { DrawPost(); });
```

Add this to `Update`, to fade the flash:

```c
    gGame.flash = max_f32(gGame.flash - step * 3.0, 0.0);
```

And this is the last pass's task:

```c
void DrawPost()
{
    UBO_Post &u := gGame.post.Uniforms(gDrawPass);
    if (u.valid) { u.settings.z = gGame.flash; };                // before Bind, which sends them to the graphics card
    if (gGame.post.Bind(gDrawPass)) { gFrames.Draw(0, 3); };     // three corners that cover the whole screen
};
```

To add another effect, add a texture and a pass to `renderscene.shad`, point the next material's `tex` at the new texture, and add a task
that binds and draws. To turn one off, leave it out of a second `scene` and switch with `gRenderScenes.SetActiveScene`.

Colours are linear until they reach the window, which turns them into sRGB. An 8 bit texture can't hold anything brighter than 1, so for
brighter lights use `format: B10G11R11_UFLOAT` for `sceneColor` and `glowColor`.

## 7. Creating UI

A screen of UI is a `.ui` file: pictures and text inside each other, and the animations that move them. Save this as `assets\hud.ui`:

```yaml
aspect: LockWidth
scale: 1

UINode_Image: scoreBack
    anchor: 0,1,0,1
    offset: 30,-110,330,-30
    color: 0,0,0,0.5
    material: white_ortho
    children:
        UINode_Text: score
            anchor: 0,0,1,1
            font: vahl_font
            fontsize: 48
            align: Center
            string: 0

UINode_Image: hit
    anchor: 0.5,0,0.5,0
    offset: -150,40,150,140
    color: 0.8,0.4,0.1,1
    material: white_ortho
    children:
        UINode_Text: hitText
            anchor: 0,0,1,1
            font: vahl_font
            fontsize: 48
            string: HIT

UIAnimation: appear
    duration: 0.6
    track: hit,transform,translate,y
        envelope:
            bezier: Bezier, SlowIn, 0, 0.6, -200, -200, 0, 0

UIAnimation: bump
    duration: 0.25
    track: hit,transform,scale,x
        envelope:
            bezier: Bezier, Linear, 0, 0.25, 1, 1.2, 1.2, 1
    track: hit,transform,scale,y
        envelope:
            bezier: Bezier, Linear, 0, 0.25, 1, 1.2, 1.2, 1
```

* **`aspect`** is what the units are. `LockWidth` is always 1920 across, `Lock` is 1920 by 1080 in the middle of the window, and `Free` is pixels.
* **`anchor`** is where the corners are in whatever the node is in: `left, bottom, right, top`, from `0,0` at the bottom left to `1,1` at the top right.
  `0,0,1,1` fills it, `0,1,0,1` is its top left corner, and `0.5,0,0.5,0` is the middle of its bottom edge.
* **`offset`** is how far each corner is from there, in the same order. So `hit` is 300 wide and 100 high, 40 above the bottom of the window.
* **`UINode_Image`** has a `material` and a `color`. **`UINode_Text`** has a `string`, `font`, `fontsize`, `align` and `color`.
  A plain **`UINode`** only holds others.
* **`transform`** has a `pivot`, `scale`, `rotate` (in degrees) and `translate`, which apply to what's inside the node too.
* **`track`** is the path to any number in a node. A `bezier` is the curve's kind and timing, when it starts and ends, then four values: the
  start, two that bend the curve, and the end.

Add these to `Game`:

```c
    UI &hud;
    i32 score;
```

Add these to `Start`, before the `ui` lines:

```c
    gGame.hud := GetUI("hud");
    gGame.hud.PlayAnim("appear");
    gGame.hud.AddMouseCallback("hit", UIMouse.LeftPress | UIMouse.Enter | UIMouse.Exit, [] (UINode &node, UIMouse event, vec2 pos, KeyMod mod)
    {
        UIImage &image := node.part;
        switch (event)
        {
            case UIMouse.Enter: image.color = { 1.0, 0.7, 0.2, 1.0 };
            case UIMouse.Exit: image.color = { 0.8, 0.4, 0.1, 1.0 };
            default: Hit();
        };
    });
    gWindow.AddKeyboardCallback([] (Key key, KeyMod mod)
    {
        if (key != Key.Space) { return false; };                 // not ours: let something else have it
        Hit();
        return true;
    });
```

Any node can be a button, as `AddMouseCallback` works with all of them. `node.part` is its `UIImage` or `UIText`. This is what the button and the
space bar do:

```c
void Hit()
{
    gGame.score += 10;
    gGame.flash = 1.0;
    gGame.hud.PlayAnim("bump");
};
```

`Update` now moves the UI, and the view sees what the UI needs instead of 1080 units:

```c
void Update(f32 step)
{
    gGame.time += step;
    gGame.flash = max_f32(gGame.flash - step * 3.0, 0.0);
    gGame.hud.Update(step);                                      // its animations and the mouse
    gGame.hud.SetText("score", string.format("{}", gGame.score));
    gGame.screen.orthoRect = gGame.hud.Area();
};
```

And `DrawUI` only has one thing to do:

```c
void DrawUI() { gGame.hud.Draw(gDraw); };
```

`hud.FindNode("score").hidden = true` hides a node and what's in it. `StopAnim`, `IsAnimPlaying` and the rest are in `engine\assets\ui.vc`.
A game can add its own kinds of node with `AddUIKind`: `tests\run\ui.vc` has an energy bar.

## 8. Going further

| For | Look at |
| --- | --- |
| Sound | The top of `engine\sound\sound_player.vc`, and `vizcomp examples\Voyager.vzp run_ui` |
| Movies | The top of `engine\media\movie.vc`, and "Movies" in the [README](../README.md) |
| Drawing on a thread of its own | The top of `engine\render\render_thread.vc`, and `run_scene` |
| A console and a profiler in the game | "Coming from Vahl's console and profiler" in the [README](../README.md) |
| Particles and other moving shapes | `MoveParticles` in `examples\scene\main.vc` |
| Compute shaders | `examples\quad` |
| A whole game | `examples\traindefense2` |

Every engine file starts with how to use it.

### Giving the game to someone

They need a folder with `mygame.exe`, `SDL3.dll`, `assets\renderscene.shad` and `build\data` in it, and nothing installed but a graphics driver.
They start `mygame.exe` from that folder.
`build\data` is what the engine made from your assets. Play through everything first, as an asset only goes in there once it has been loaded.

### When something's wrong

| What you see | Why |
| --- | --- |
| `vizcomp` isn't recognised | Its folder isn't on `PATH`, or the console was open before you added it. |
| `VULKAN_SDK` isn't set | The Vulkan SDK isn't installed, or the console was open before it was. |
| `there's no Material called x` | There's no `x.material` under `assets`, or the program started in another folder. |
| `x is for a pass that isn't here` | A material names a `renderpass` that `renderscene.shad` doesn't have. That's fine if it's one you don't use. |
| `the program has no struct called 'UBO_X'` | A material or shader uses a struct that isn't in the program. |
| Nothing is drawn, with no error | The material has no `renderpass` for the pass you're drawing in, or the pass isn't in the scene. |
| A model is inside out | Its triangles face the other way. Try `cull: front`, or `cull: none`. |
| Something odd in the picture | Run it with `-- validation=1`, and Vulkan says what it doesn't like. |
