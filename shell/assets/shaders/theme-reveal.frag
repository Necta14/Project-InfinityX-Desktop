#version 440
// Theme change transition: draws the frozen old desktop over the new one and removes it
// following a reveal map (scripts/images/reveal-map.py): the new wallpaper's subject outline is
// drawn in thin lines first, the lines thicken into strokes, the subject fills in and the rest
// floods outwards with an organic edge.
// Compile:  /usr/lib/qt6/bin/qsb --qt6 -o theme-reveal.frag.qsb theme-reveal.frag

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;   // 0 = all old, 1 = all new
    float softness;   // width of the fill edge, in map time units
    vec4 mapRect;     // where the new wallpaper (and so the map) sits: x, y, w, h in 0..1 of the item
    vec4 lineColor;
};

layout(binding = 1) uniform sampler2D source;    // old desktop snapshot
layout(binding = 2) uniform sampler2D revealMap; // r = fill time, g = line time, b = line strength

void main() {
    vec4 old = texture(source, qt_TexCoord0);
    vec2 muv = (qt_TexCoord0 - mapRect.xy) / mapRect.zw;
    vec4 m = texture(revealMap, clamp(muv, vec2(0.0), vec2(1.0)));

    float keepOld = smoothstep(progress, progress + softness, m.r); // 1 while not revealed yet
    float drawn = smoothstep(m.g, m.g + 0.025, progress);           // pen has passed here
    float line = m.b * drawn * keepOld;

    vec4 col = old * keepOld;                         // premultiplied
    col = mix(col, vec4(lineColor.rgb, 1.0) * lineColor.a, line * lineColor.a);
    fragColor = col * qt_Opacity;
}
