#version 440
// The sheet: it comes out of the top edge and burns from below. u is the
// distance to its rim (the strip, the dip under the clock and the open window
// as one shape), bitten where the sound is.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float fed;
    float power;
    vec2 size;
    // middle, half width and height of the strip
    vec4 strip;
    vec4 box;
    vec4 lv0;
    vec4 lv1;
    vec4 lv2;
    vec4 lv3;
    vec4 paper;
    vec4 ink;
};

float hash(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3. - 2. * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return .5 * noise(p) + .27 * noise(p * 2.1 + 7.) + .15 * noise(p * 4.3 + 3.) + .08 * noise(p * 8.7); }
float band(int i) { vec4 v = i < 4 ? lv0 : i < 8 ? lv1 : i < 12 ? lv2 : lv3; int k = i - (i / 4) * 4; return k == 0 ? v.x : k == 1 ? v.y : k == 2 ? v.z : v.w; }
float level(float x) { float a = clamp(x, 0., .999) * 15.; int i = int(a); return mix(band(i), band(i < 15 ? i + 1 : 15), fract(a)); }

void main() {
    vec2 p = qt_TexCoord0 * size;
    vec2 q = abs(p - box.xy) - box.zw;
    vec2 e = vec2(abs(p.x - strip.x) - strip.y, p.y - strip.z);
    float bar = length(max(e, 0.)) + min(max(e.x, e.y), 0.), win = length(max(q, 0.)) + min(max(q.x, q.y), 0.);
    float k = max(16. - abs(bar - win), 0.) / 16., u = min(bar, win) - k * k * 4.;
    // strip.w is 1 when a clock stands in the middle
    float dip = strip.w > .5 ? length(p - vec2(strip.x, 19.)) - 28. : 1e4;
    k = max(18. - abs(u - dip), 0.) / 18.;
    u = min(u, dip) - k * k * 4.5;
    // far outside there is nothing to work out
    if (u > 78.) { fragColor = vec4(0.); return; }

    vec2 fibre = vec2(p.x, p.y - fed);
    // light paper shows its fibre less, and chars closer to the rim
    float pale = smoothstep(.3, .8, paper.r);
    vec3 col = paper.rgb * (mix(.74, .93, pale) + mix(.5, .12, pale) * noise(fibre * vec2(.05, .35)));
    float far1 = fbm(vec2(p.x * .006, 2.)) * 32., far2 = fbm(vec2(p.x * .011, 9.)) * 28.;
    float hills = smoothstep(0., 1.5, p.y - 43. + far1) * exp(-max(p.y - 43. + far1, 0.) * .08) * .10
        + smoothstep(0., 1.2, p.y - 46. + far2) * exp(-max(p.y - 46. + far2, 0.) * .1) * .13;
    col = mix(col, ink.rgb, hills * (1. - smoothstep(36., 48., p.y)));
    // and deep inside it is only paper
    if (u < -52.) { fragColor = vec4(col, 1.) * qt_Opacity; return; }

    float heat = level((p.x - strip.x) / strip.y * .5 + .5);
    float bite = (fbm(vec2(p.x * .028, p.y * .028 - fed * .02)) - .5) * 11. + (fbm(vec2(p.x * .11, p.y * .11 - fed * .06)) - .5) * 6.;
    float d = -u + bite - heat * 4.;
    float flick = noise(vec2(p.x * .09, p.y * .09 + t * 2.6));
    float inside = smoothstep(-.6, .6, d);
    float grain = fbm(fibre * .03);
    col = mix(col, vec3(.012, .008, .007), 1. - smoothstep(3., mix(11., 5., pale) + mix(8., 4., pale) * grain, d));

    float live = .26 + .5 * power * clamp(heat * 1.2, 0., 1.);
    float crack = 1. - smoothstep(0., .05, abs(fbm(fibre * .075) - .47));
    float I = exp(-abs(d - .9) * 1.15) * (.45 + .6 * flick) * live * 1.45
        + crack * (1. - smoothstep(2., 13., d)) * (.15 + .7 * flick) * live * .45
        + power * heat * (1. - smoothstep(0., 5. + 12. * heat * noise(vec2(p.x * .07, t * 2.2)), d)) * noise(vec2(p.x * .13, p.y * .1 + t * 4.5)) * .4;
    vec3 fire = mix(vec3(.75, .09, .01), vec3(1., .42, .06), smoothstep(.15, .75, I));
    fire = mix(fire, vec3(1., .86, .5), smoothstep(.9, 1.7, I));
    float halo = d < 0. ? exp(d * .22) * .3 * live : 0.;

    // sparks that fall from the rim
    vec2 g = vec2(p.x + 9. * sin(p.y * .05 + t), p.y - t * 24.) / vec2(26., 30.), c = floor(g), f = fract(g) - .5;
    vec2 off = vec2(hash(c + 3.) - .5, hash(c + 8.) - .5) * .6;
    float spark = .7 * step(.92, hash(c)) * (1. - smoothstep(.02, .055, length((f - off) * vec2(.87, 1.))))
        * smoothstep(0., 6., -d) * (1. - smoothstep(10., 58., -d)) * power * (.3 + heat);

    float a = max(inside, max(halo * .8, spark));
    vec3 rgb = mix(vec3(.75, .16, .02) * halo + vec3(1., .55, .15) * spark, mix(col, fire, clamp(I, 0., 1.)), inside);
    fragColor = vec4(rgb, a) * qt_Opacity;
}
