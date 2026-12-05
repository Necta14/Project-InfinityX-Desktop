#version 440
// Layered wallpaper: draws the level pictures of an animated wallpaper pack (docs/animated-wallpapers.md) from
// back to front, each layer displaced by its own slow travelling waves, so the flat shapes
// of the picture drift and breathe like contour lines.
// Compile:  /usr/lib/qt6/bin/qsb --qt6 -o layered-wallpaper.frag.qsb layered-wallpaper.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;       // seconds, wrapped at 200*pi (all time factors are multiples of 0.01)
    float amount;     // displacement strength, 1 = default
    float aspect;     // width / height of the item
    float levels;     // how many levels the pack has above the background (1 to 6)
    vec4 c0;          // tones from back to front
    vec4 c1;
    vec4 c2;
    vec4 c3;
    vec4 c4;
    vec4 c5;
    vec4 c6;
};

layout(binding = 1) uniform sampler2D layersA; // r, g, b = levels 1, 2, 3
layout(binding = 2) uniform sampler2D layersB; // r, g, b = levels 4, 5, 6

// Displacement of one level, in texture coordinates. Higher levels move a little more
// and every level has its own phase, so neighbouring contours slide past each other.
vec2 warp(vec2 p, float level) {
    float ph = level * 1.7;
    vec2 q = vec2(p.x * aspect, p.y);
    float dx = sin(q.y * 3.1 + time * 0.60 + ph) * 0.60
             + sin(q.x * 2.3 - time * 0.37 + ph * 1.3) * 0.40
             + sin((q.x + q.y) * 5.2 + time * 0.83 + ph * 2.1) * 0.18;
    float dy = cos(q.x * 2.7 - time * 0.52 + ph * 0.7) * 0.60
             + cos(q.y * 3.4 + time * 0.41 + ph * 1.9) * 0.40
             + cos((q.x - q.y) * 4.6 - time * 0.71 + ph) * 0.18;
    float strength = amount * (0.007 + 0.0035 * level);
    return vec2(dx / aspect, dy) * strength;
}

// Crisp, anti-aliased edge out of a soft mask
float edge(float m) {
    float w = clamp(fwidth(m) * 0.75, 0.004, 0.25);
    return smoothstep(0.5 - w, 0.5 + w, m);
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec3 col = c0.rgb;
    col = mix(col, c1.rgb, edge(texture(layersA, uv + warp(uv, 1.0)).r));
    col = mix(col, c2.rgb, edge(texture(layersA, uv + warp(uv, 2.0)).g) * step(1.5, levels));
    col = mix(col, c3.rgb, edge(texture(layersA, uv + warp(uv, 3.0)).b) * step(2.5, levels));
    col = mix(col, c4.rgb, edge(texture(layersB, uv + warp(uv, 4.0)).r) * step(3.5, levels));
    col = mix(col, c5.rgb, edge(texture(layersB, uv + warp(uv, 5.0)).g) * step(4.5, levels));
    col = mix(col, c6.rgb, edge(texture(layersB, uv + warp(uv, 6.0)).b) * step(5.5, levels));
    fragColor = vec4(col, 1.0) * qt_Opacity;
}
