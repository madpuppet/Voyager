UBO_PBR Material;
VS_IN Vertex_p3f_t2f_c4b
VS_TO_FS vec2 uv
FS_OUT vec4 outColor
VERTEX_SHADER_CODE
void main()
{
    gl_Position = View.proj * View.view * Model.model * vec4(pos,1.0);
    uv = texCoord;
}
FRAGMENT_SHADER_CODE
// Unlit fallback for the original forward pass.
vec3 sampleMap(int id)
{
    return texture(sampler2D(globalTextures2d[id], globalSamplers[0]),uv).rgb;
}
void main()
{
    outColor = vec4(Material.albedo.rgb * sampleMap(Material.maps.x) +
                    Material.emission.rgb * sampleMap(Material.extra.y),1);
}
