#version 440
// The lattice between the panes: three rows of small panes that light up with
// the sound, from the clock outwards.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // 1 when the clock is at its left end
    float flip;
    vec2 size;
    vec4 lv0;
    vec4 lv1;
    vec4 lv2;
    vec4 lv3;
    vec4 tint;
    vec4 vein;
};

float band(int i) { vec4 v = i < 4 ? lv0 : i < 8 ? lv1 : i < 12 ? lv2 : lv3; int k = i - (i / 4) * 4; return k == 0 ? v.x : k == 1 ? v.y : k == 2 ? v.z : v.w; }

void main() {
    vec2 p = qt_TexCoord0 * size;
    float n = max(1., floor(size.x / 13.));
    vec2 cell = vec2(size.x / n, size.y / 3.), c = floor(p / cell), q = abs(p - (c + .5) * cell);
    float near = flip > .5 ? c.x : n - 1. - c.x;
    // rounded, with a gap to the next one
    vec2 half_ = cell * .5 - 1.2, e = q - (half_ - 3.);
    float in_ = 1. - smoothstep(-.6, .6, length(max(e, 0.)) + min(max(e.x, e.y), 0.) - 3.);
    float far = near / n, heat = band(int(clamp(far * 16., 0., 15.)));
    float on = clamp(3. * heat * (1. - far * .5) - (2. - c.y), 0., 1.);
    vec4 off = vec4(vein.rgb, 1.) * .34, lit = vec4(tint.rgb, 1.);
    fragColor = mix(off, lit, on) * in_ * qt_Opacity;
}
