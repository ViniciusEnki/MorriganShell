#version 450

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(binding = 1) uniform sampler2D source;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
} ubuf;

void main() {
    vec2 uv = qt_TexCoord0;
    // Sample one display pixel away, independent of the capture resolution.
    vec2 dx = dFdx(uv);
    vec2 dy = dFdy(uv);
    vec4 center = texture(source, uv);
    vec3 mean = 0.25 * (texture(source, uv - dx).rgb + texture(source, uv + dx).rgb
                      + texture(source, uv - dy).rgb + texture(source, uv + dy).rgb);
    // Bound edge contrast and preserve premultiplied alpha.
    vec3 detail = clamp(0.65 * (center.rgb - mean), vec3(-0.055), vec3(0.055));
    fragColor = ubuf.qt_Opacity * vec4(clamp(center.rgb + detail, vec3(0.0), vec3(center.a)), center.a);
}
