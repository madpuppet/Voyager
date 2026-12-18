#version 450
#extension GL_GOOGLE_include_directive : require
#include "bindings.glsl"
layout(location=0) out vec3 normal;
layout(location=1) flat out int sphere;

void main()
{
    const ivec2 corners[6] = ivec2[](ivec2(0,0), ivec2(1,0), ivec2(1,1),
                                     ivec2(1,1), ivec2(0,1), ivec2(0,0));
    int cell = gl_VertexIndex / 6;
    sphere = cell / (64 * 32);
    ivec2 grid = ivec2(cell % 64, (cell / 64) % 32) + corners[gl_VertexIndex % 6];
    vec2 angle = (vec2(grid) - vec2(32,16)) * (3.14159265 / 32.0);
    normal = vec3(sin(angle.x) * cos(angle.y), sin(angle.y), -cos(angle.x) * cos(angle.y));
    vec3 centre = vec3(float(sphere % 3 - 1) * 1.67, float(1 - sphere / 3) * 1.67, 5);
    gl_Position = View.proj * vec4(centre + normal * 0.7, 1);
}
