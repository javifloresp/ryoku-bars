#version 440
// A black hole seen almost edge on: the shadow, the ring of light bent around
// it, and the disc, whose near side crosses in front. All in pixels: R is the
// shadow's radius, reach how far the disc goes to each side, open is 0 for the
// clock and 1 for a window.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float loud;
    float open;
    float radius;
    float middle;
    float reach;
    vec2 size;
    vec4 tint;
};

float hash(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3. - 2. * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
// what turns: faster near the hole than far from it
float gas(float r, float a) {
    float b = a + 1.3 * log(r) - t * .9;
    vec2 c = vec2(cos(b), sin(b));
    return .6 * noise(vec2(r * 2.6, 3.) + c * 2.2) + .4 * noise(vec2(r * 6., 9.) + c * 3.6);
}

void main() {
    vec2 p = qt_TexCoord0 * size - vec2(size.x * .5, middle);
    float tilt = -.05 * (1. - open), cs = cos(tilt), sn = sin(tilt);
    p = mat2(cs, -sn, sn, cs) * p;
    float unit = 34., d = length(p), r = 1. + (d - radius) / unit;
    // the disc is a circle seen from the side
    vec2 q = vec2(p.x, p.y / mix(.15, .1, open));
    float s = 1. + (length(q) - radius) * 10.5 / reach;
    // deep in the shadow, or far from everything, there is nothing to work out
    if (s > 12. && r > 2.5) { fragColor = vec4(0.); return; }
    if (r < .8 && (open > .99 || p.y < 0. && s < 1.)) { fragColor = vec4(0., 0., 0., 1.) * qt_Opacity; return; }

    float swift = .85 - .25 * p.x / max(d, 1.);
    float ring = smoothstep(1., 1.1, r) * (1. - smoothstep(1.2, 1.75 + .5 * loud, r))
        * (.1 + 1.5 * pow(gas(max(r, .2), atan(p.y, p.x)), 1.8)) * swift * .95;
    float disc = smoothstep(1.25, 1.6, s) * exp(-max(s - 1.6, 0.) * .24) * (1. - smoothstep(7., 11.5, s))
        * (.04 + 2.6 * pow(gas(max(s, .2), atan(q.y, q.x)), 2.4)) * swift * 1.25;
    float inside = 1. - smoothstep(.98, 1.02, r);
    // the far side of the disc is hidden; the near one crosses, unless a window is open
    float front = p.y > 0. ? 1. - open : 0.;
    disc *= mix(1., front, 1. - smoothstep(1., 1.5, r));
    float edge = (r - 1.05) * 15., rim = exp(-edge * edge);
    float I = (ring + disc) * (.75 + .8 * loud) * (1. - inside * (1. - front)) + rim * (1. - inside * .6) * .8;
    float shade = max(.95 * exp(-max(r - 1., 0.) * .7) * (1. - smoothstep(1.2, 2.5, r)),
        .97 * exp(-max(s - 1., 0.) * .08) * (1. - smoothstep(8., 12., s)));
    vec3 col = mix(tint.rgb * .12, tint.rgb, smoothstep(.1, 1.05, I));
    col = mix(col, vec3(1., .97, .98), smoothstep(1.15, 2.2, I));
    float glow = clamp(I * .9, 0., 1.), a = max(max(inside, shade), glow);
    fragColor = vec4(col * glow, a) * qt_Opacity;
}
