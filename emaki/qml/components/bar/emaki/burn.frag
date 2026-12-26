#version 440
// One loose sheet and the fire that eats it: a notice, burnt from below, or the
// volume, from its rim inwards. d is the distance to the edge that is left.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    // how far the paper reaches: down from the top, or out from the middle
    float front;
    float radial;
    // how alive the front is, and whether there is fire at all
    float hot;
    float glow;
    float seed;
    vec2 size;
    // middle and half size of the sheet
    vec4 box;
    vec4 paper;
};

float hash(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3. - 2. * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return .5 * noise(p) + .27 * noise(p * 2.1 + 7.) + .15 * noise(p * 4.3 + 3.) + .08 * noise(p * 8.7); }

void main() {
    vec2 p = qt_TexCoord0 * size;
    vec2 q = abs(p - box.xy) - box.zw;
    float u = length(max(q, 0.)) + min(max(q.x, q.y), 0.);
    vec2 s = p + seed;
    float rough = (fbm(s * .05) - .5) * 9. + (fbm(s * .17) - .5) * 4.;
    float eat = (fbm(vec2(s.x * .032, s.y * .032 - t * .25)) - .5) * 26. + (fbm(s * .12) - .5) * 9.;
    float near = (radial < .5 ? front - p.y : front - length(p - box.xy)) + eat;
    float d = min(-u + rough, near);
    if (d < -52.) { fragColor = vec4(0.); return; }

    float pale = smoothstep(.3, .8, paper.r);
    vec3 col = paper.rgb * (mix(.74, .93, pale) + mix(.5, .12, pale) * noise(p * vec2(.05, .35)));
    // deep inside it is only paper
    if (d > 44.) { fragColor = vec4(col, 1.) * qt_Opacity; return; }

    float lit = hot * (1. - smoothstep(0., 40., abs(near)));
    float inside = smoothstep(-.6, .6, d);
    col = mix(col, vec3(.012, .008, .007), 1. - smoothstep(2., mix(11., 5., pale) + mix(8., 4., pale) * fbm(p * .03), d));
    float flick = noise(vec2(p.x * .09, p.y * .09 + t * 2.6));
    float live = (.24 + .95 * lit) * glow;
    float crack = 1. - smoothstep(0., .05, abs(fbm(p * .075) - .47));
    float I = exp(-abs(d - .9) * (1.15 - .5 * lit)) * (.45 + .6 * flick) * live * 1.45
        + crack * (1. - smoothstep(2., 13. + 18. * lit, d)) * (.15 + .7 * flick) * live * .6;
    vec3 fire = mix(vec3(.75, .09, .01), vec3(1., .42, .06), smoothstep(.15, .75, I));
    fire = mix(fire, vec3(1., .86, .5), smoothstep(.9, 1.7, I));
    float halo = d < 0. ? exp(d * .2) * .35 * live : 0.;

    // sparks that rise from the front
    vec2 g = vec2(p.x + 9. * sin(p.y * .05 + t), p.y + t * 30.) / vec2(22., 26.), c = floor(g), h = fract(g) - .5;
    vec2 o = vec2(hash(c + 3.) - .5, hash(c + 8.) - .5) * .6;
    float spark = step(.8, hash(c)) * (1. - smoothstep(.03, .08, length(h - o)))
        * smoothstep(0., 5., -d) * (1. - smoothstep(8., 50., -d)) * lit * glow;

    float a = max(inside, max(halo * .8, spark));
    vec3 rgb = mix(vec3(.75, .16, .02) * halo + vec3(1., .55, .15) * spark, mix(col, fire, clamp(I, 0., 1.)), inside);
    fragColor = vec4(rgb, a) * qt_Opacity;
}
