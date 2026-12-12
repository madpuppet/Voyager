# Voyager Engine

A Vulkan game engine written in [VizC](https://github.com/madpuppet/VizC), ported from the C++ engine Vahl.

* Windows comes first, but the engine stays portable: the window, input, audio and Vulkan surface go through SDL3, and
  operating system calls live in one folder per platform.
* The first goal is to run TrainDefense2 on it.

## Building

`tools\vizc.ps1` compiles a program with the engine's folders and libraries. It uses the VizC repository beside this one
(`..\VizC`, built in Release), or the `vizcomp.exe` named by the `VIZCOMP` environment variable.

```
powershell -ExecutionPolicy Bypass -File tools\vizc.ps1 game.vc -o build\game.exe --run
powershell -ExecutionPolicy Bypass -File tests\run_tests.ps1
```

The tests build and run each `tests\run\*.vc` optimised and with `--debug`. `maths_vahl` compares the maths with the output
of Vahl's own C++ code, bit for bit; `tests\vahl\make_reference.ps1` remakes that output.

## What's ported

| File | From Vahl |
| --- | --- |
| `engine/maths/vmath.vc` | `VMath`: vectors, matrices, `rect`, `volume`; `OrthoProj` and `LookAt` |
| `engine/maths/math_utils.vc` | `MathUtils.h`: clamping, interpolation, angles |
| `engine/maths/random.vc` | the seeded random numbers in `Vahl.cpp` |
| `engine/maths/envelope.vc` | `Envelope`, without reading and writing |

### Coming from Vahl's maths

| Vahl | Voyager |
| --- | --- |
| `dot(a, b)`, `cross(a, b)`, `length(v)`, `normalize(v)`, `min(a, b)` | `a.dot(b)`, `a.cross(b)`, `v.length()`, `v.normalized()`, `a.min(b)` |
| `lerp(a, b, t)` | `a.lerp(b, t)`, or `a.lerp_each(b, t)` when `t` is a vector |
| `Min`, `Max`, `Clamp`, `Abs`, `Lerp`, `InvLerp` | the type goes in the name: `MinF32`, `ClampI32`, `LerpF32` |
| `Interp(a, b, t)` | `LerpF32(a, b, t)` |
| `vec3::zero`, `mat4x4::zero` | `vec3 v;` (everything starts at 0) |
| `mat4x4::ident` | `mat_identity()` |
| `color`, with `r g b a` | `vec4`, with `x y z w` |
| `volume::overlaps`, which didn't compile | works, with the same edge rules as `rect` |

Four things differ on purpose, because Vahl had them wrong:

* `LookAt` had `x.y` where `z.y` belongs, so cameras looking up or down were skewed.
* `Round` left a float unrounded. `RoundF32` returns the nearest `i32`.
* `Sign` of a negative int was -2147483647. `SignI32` gives -1.
* `RandomU32` over every possible value divided by zero.

Left out because nothing uses them: `SmoothCD`, `MinMax`, `MinMaxRange`, `frustum`, `irect` and `ivolume`.
Hashing a vector comes with the vertex code that needs it.
