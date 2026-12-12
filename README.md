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

The tests build and run each `tests\run\*.vc` optimised and with `--debug`. The `_vahl` tests compare with the output of
Vahl's own C++ code (the maths bit for bit); `tests\vahl\make_reference.ps1` remakes that output.

## Layout

| Folder | |
| --- | --- |
| `engine` | the engine: `import "core/files.vc";` |
| `engine/platform/<platform>` | every operating system call, behind the same `Platform...` functions on each platform |
| `native` | C code, which `tools\vizc.ps1` builds into a library when it changes: zlib 1.3.1 (its licence is in `zlib.h`) |

## What's ported

| File | From Vahl |
| --- | --- |
| `engine/maths/vmath.vc` | `VMath`: vectors, matrices, `rect`, `volume`; `OrthoProj` and `LookAt` |
| `engine/maths/math_utils.vc` | `MathUtils.h`: clamping, interpolation, angles |
| `engine/maths/random.vc` | the seeded random numbers in `Vahl.cpp` |
| `engine/maths/envelope.vc` | `Envelope`, without reading and writing |
| `engine/core/strings.vc` | `StringUtils` |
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
* `StringSplitIntoFileParts` returns a `FileParts` with all four parts.
* `StringHash64` gives an `i64`, as `hashtable` keys are, with the same bits as Vahl's.
* `StringAddPath` joins with `/`, not `\`, and leaves a path that already ends in either alone.
* `StringToLowerCase(s)` is `s.lower()`.
* `StringToUnicode` checks the whole character, so bad or cut off UTF-8 gives its bytes; Vahl read past the end.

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
