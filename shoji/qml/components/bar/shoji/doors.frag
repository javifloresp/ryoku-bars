#version 440
// Two sliding doors of paper on a dark frame, with a round window where they
// meet. gap is how far they are open.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float gap;
    float corner;
    float hub;
    vec2 size;
    vec4 glow;
    vec4 paper;
    vec4 frame;
};

float hash(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3. - 2. * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float bar(float x, float pitch, float w) { float m = abs(x - pitch * floor(x / pitch + .5)); return 1. - smoothstep(w * .5 - .5, w * .5 + .5, m); }

void main() {
    vec2 p = qt_TexCoord0 * size, mid = size * .5;
    float slide = gap * (mid.x + 2.), side = p.x < mid.x ? -1. : 1.;
    // how far from the edge where the doors meet; below 0 the way is open
    float in_ = abs(p.x - mid.x) - slide;
    if (in_ < 0.) { fragColor = vec4(0.); return; }
    vec2 e = abs(p - mid) - (mid - corner);
    float round_ = 1. - smoothstep(-.6, .6, length(max(e, 0.)) + min(max(e.x, e.y), 0.) - corner);
    // the point on the door itself
    vec2 q = vec2(side * in_, p.y - mid.y);
    float d = length(q);
    vec3 col = mix(glow.rgb, paper.rgb, smoothstep(0., 1., qt_TexCoord0.y));
    col *= .95 + .09 * noise(vec2(q.x * .05, q.y * .6)) + .03 * noise(q * .9);
    float wood = max(bar(q.x, 40., 1.6), bar(q.y, 40., 1.6));
    float window = 1. - smoothstep(hub - .5, hub + .5, d);
    col = mix(col, vec3(1., .99, .96), window * .25);
    wood = max(wood * (1. - window * .75), 1. - smoothstep(.9, 1.9, abs(d - hub - 1.)));
    wood = max(wood, 1. - smoothstep(1.5, 2.5, in_));
    col = mix(col, frame.rgb, wood * .94);
    fragColor = vec4(col, 1.) * round_ * qt_Opacity;
}
