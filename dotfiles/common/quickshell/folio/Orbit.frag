#version 440
// Rebuild after editing: qsb --qt6 -o Orbit.frag.qsb Orbit.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float colour;
    float squash;
    float count;
    float pulse;
    vec2 size;
    vec2 center;
    vec2 marked;
    vec4 ink;
    vec4 paper;
    vec4 low;
    vec4 high;
    vec4 signal;
    vec4 p0;
    vec4 p1;
    vec4 p2;
    vec4 p3;
    vec4 p4;
    vec4 p5;
    vec4 p6;
    vec4 p7;
    vec4 p8;
    vec4 p9;
    vec4 p10;
    vec4 p11;
};
layout(binding = 1) uniform sampler2D stars;

// One dot's colour: ink or ground, or in colour a dither between two
// neighbours of ground, low, high and ink.
vec4 shade(float tone, float order) {
    if (colour < 0.5)
        return tone > order ? ink : paper;
    float t = clamp(tone, 0.0, 1.0) * 3.0;
    if (t < 1.0)
        return t > order ? low : paper;
    if (t < 2.0)
        return t - 1.0 > order ? high : low;
    return t - 2.0 > order ? ink : high;
}

// How much of a dot a line of this width covers, this far from its middle.
float line(float away, float width) {
    return clamp(width * 0.5 + 0.5 - abs(away), 0.0, 1.0);
}

float disc(float away, float radius) {
    return clamp(radius + 0.5 - away, 0.0, 1.0);
}

// The path a desk goes round: an ellipse, half lit.
float path(vec2 c, vec4 p, float tone) {
    float ring = abs(p.w);
    vec2 q = (c - center) / vec2(ring, ring * squash);
    float f = length(q);
    float slope = length(q / vec2(ring, ring * squash)) / max(f, 1e-4);
    return mix(tone, 1.0, 0.5 * line((f - 1.0) / max(slope, 1e-4), 1.0));
}

// A ball lit from the upper left, as a gradient between two circles.
float lit(vec2 c, vec4 p) {
    float r = p.z;
    vec2 from = p.xy - vec2(0.45, 0.5) * r;
    vec2 towards = vec2(0.3, 0.35) * r;
    float r0 = 0.05 * r, grow = 1.25 * r;
    vec2 pd = c - from;
    float a = dot(towards, towards) - grow * grow;
    float b = dot(pd, towards) + r0 * grow;
    float k = dot(pd, pd) - r0 * r0;
    float t = clamp((b - sqrt(max(b * b - a * k, 0.0))) / a, 0.0, 1.0);
    if (t < 0.35) return mix(1.0, 0.690, t / 0.35);
    if (t < 0.75) return mix(0.690, 0.188, (t - 0.35) / 0.4);
    return mix(0.188, 0.0235, (t - 0.75) / 0.25);
}

// x is the tone so far, y how much of the dot is the signal colour.
vec2 desk(vec2 c, vec4 p, float index, vec2 seen) {
    float away = length(c - p.xy);
    float r = p.z;
    float behind = disc(away, r + 2.5);
    seen = mix(seen, vec2(0.0), behind);
    seen.x = mix(seen.x, lit(c, p), disc(away, r));
    if (p.w < 0.0)
        seen.y = max(seen.y, line(away - (r + 5.0 + pulse), 1.4));
    if (index == marked.x || index == marked.y)
        seen.x = mix(seen.x, 1.0, line(away - (r + 8.0), 1.0));
    return seen;
}

void main() {
    vec2 dot_ = floor(qt_TexCoord0 * size);
    vec2 c = dot_ + 0.5;
    float tone = texture(stars, c / size).r;

    if (count > 0.0) tone = path(c, p0, tone);
    if (count > 1.0) tone = path(c, p1, tone);
    if (count > 2.0) tone = path(c, p2, tone);
    if (count > 3.0) tone = path(c, p3, tone);
    if (count > 4.0) tone = path(c, p4, tone);
    if (count > 5.0) tone = path(c, p5, tone);
    if (count > 6.0) tone = path(c, p6, tone);
    if (count > 7.0) tone = path(c, p7, tone);
    if (count > 8.0) tone = path(c, p8, tone);
    if (count > 9.0) tone = path(c, p9, tone);
    if (count > 10.0) tone = path(c, p10, tone);
    if (count > 11.0) tone = path(c, p11, tone);

    tone = mix(tone, 1.0, line(length(c - center) - 3.0, 1.0));

    vec2 seen = vec2(tone, 0.0);
    if (count > 0.0) seen = desk(c, p0, 0.0, seen);
    if (count > 1.0) seen = desk(c, p1, 1.0, seen);
    if (count > 2.0) seen = desk(c, p2, 2.0, seen);
    if (count > 3.0) seen = desk(c, p3, 3.0, seen);
    if (count > 4.0) seen = desk(c, p4, 4.0, seen);
    if (count > 5.0) seen = desk(c, p5, 5.0, seen);
    if (count > 6.0) seen = desk(c, p6, 6.0, seen);
    if (count > 7.0) seen = desk(c, p7, 7.0, seen);
    if (count > 8.0) seen = desk(c, p8, 8.0, seen);
    if (count > 9.0) seen = desk(c, p9, 9.0, seen);
    if (count > 10.0) seen = desk(c, p10, 10.0, seen);
    if (count > 11.0) seen = desk(c, p11, 11.0, seen);

    float order = fract(dot(dot_, vec2(0.7548776662, 0.5698402910)));
    vec4 color = shade(seen.x, order);
    if (seen.y > 0.3)
        color = signal;
    fragColor = color * qt_Opacity;
}
