#version 450
#extension GL_GOOGLE_include_directive : require
#include "bindings.glsl"
layout(location=0) out vec3 normal;
layout(location=1) flat out int sphere;

layout(location=2) out vec4 currentClip;
layout(location=3) out vec4 previousClip;

void projectPoint(vec4 p)
{
    gl_Position = currentClip = View.proj * View.view * p;
    previousClip = View.ortho * p; // demo uses this slot for previous VP
}

void main()
{
    const ivec2 corners[6] = ivec2[](ivec2(0,0), ivec2(1,0), ivec2(1,1),
                                     ivec2(1,1), ivec2(0,1), ivec2(0,0));
    int cell = gl_VertexIndex / 6;
    sphere = cell / (64 * 32);
    // Optional receiver after the nine spheres. The sun is above it, so
    // the plane cannot occlude the scene and needs no entry in the TLAS.
    if (sphere == 9)
    {
        vec2 p = vec2(corners[gl_VertexIndex % 6]);
        normal = vec3(0,1,0);
        projectPoint(vec4(mix(-24.0,24.0,p.x), -2.4, mix(1.0,10.0,p.y), 1));
        return;
    }
    ivec2 grid = ivec2(cell % 64, (cell / 64) % 32) + corners[gl_VertexIndex % 6];
    vec2 angle = (vec2(grid) - vec2(32,16)) * (3.14159265 / 32.0);
    normal = vec3(sin(angle.x) * cos(angle.y), sin(angle.y), -cos(angle.x) * cos(angle.y));
    vec3 centre = vec3(float(sphere % 3 - 1) * 1.67, float(1 - sphere / 3) * 1.67, 5);
    projectPoint(vec4(centre + normal * 0.7, 1));
}
