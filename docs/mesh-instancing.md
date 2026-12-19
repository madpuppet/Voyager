# Drawing repeated static meshes

Add `INSTANCED_MODEL` before the shader stages in a Voyager .shader file.
The vertex shader can keep using `Model.model` and `Model.data`. Pass any
per-instance values the fragment stage needs through `VS_TO_FS`.
The shader cache version changes once for the new flag.

Call `mesh.DrawBatched(gDrawPass, models, true)` for a list of whole meshes
with a shared material. The return value counts indexed draws. Opaque passes
with the directive use up to 128 transforms per draw. Each chunk starts
at instance zero with a new dynamic uniform offset. Single draws still read
record zero. Passing false, omitting the directive or using blending selects
the original per-model draws. Keep using DrawParts for varying index ranges.

For camera culling, calculate `gRenderScenes.drawView.view * gRenderScenes.drawView.proj`
once inside the graphics task. Keep models for which
`MeshInFrustum(mesh.bounds, model.model, vp)` returns true. This assumes
the shader projects the unmodified mesh with those matrices. Expand the
bounds for vertex displacement and use separate visibility tests for other
views such as shadow maps.

## EldervaneV comparison

Use the matching feature/deferred-rendering branches. Quick Start into the
dungeon, wait for assets to load, then enter these commands and close the console.

```text
show.render=1
render.culling=0
render.instancing=0
```

Enable culling first. Submitted instances and triangles should decrease
when looking away from geometry. Enable instancing next. Repeated visible
opaque meshes should use fewer draws with unchanged submitted counts and
triangles. Both optimisations default to on. Check corners, doors and
near-plane crossings while walking and turning. Counters cover loaded
dungeon mesh batches including moving props. Creatures, effects and UI
are separate. Frustum culling retains objects hidden behind walls.
