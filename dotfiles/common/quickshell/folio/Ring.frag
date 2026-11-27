#version 440
// Rebuild after editing: /usr/lib/qt6/bin/qsb --qt6 -o Ring.frag.qsb Ring.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float cell;
    float nowGain;
    float wasGain;
    float corner;
    vec2 size;
    vec4 now;
    vec4 was;
    vec4 ink;
};

float outside(vec2 p, vec2 halfSize, float r) {
    vec2 q = abs(p) - halfSize + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// How far round the edge of a rect the nearest point is, clockwise from its top left.
float along(vec2 q, vec2 extent) {
    float l = q.x, r = extent.x - q.x, u = q.y, d = extent.y - q.y;
    float m = min(min(l, r), min(u, d));
    vec2 c = clamp(q, vec2(0.0), extent);
    if (m == u) return c.x;
    if (m == r) return extent.x + c.y;
    if (m == d) return extent.x + extent.y + extent.x - c.x;
    return 2.0 * extent.x + extent.y + extent.y - c.y;
}

// A band of light around a rect that flows along its edge and thins out away from it.
float shimmer(vec2 c, vec4 rect) {
    if (rect.z <= 0.0) return 0.0;
    float d = outside(c - rect.xy - rect.zw * 0.5, rect.zw * 0.5, corner);
    if (d < 0.0) return 0.0;
    float s = along(c - rect.xy, rect.zw);
    return (0.42 + 0.34 * sin(s * 0.021 - time * 1.9) + 0.2 * sin(s * 0.057 + time * 1.1)) * exp(-d / 5.5);
}

void main() {
    vec2 dot_ = floor(qt_TexCoord0 * size / cell);
    vec2 c = (dot_ + 0.5) * cell;
    float tone = shimmer(c, now) * nowGain + shimmer(c, was) * wasGain;
    float order = fract(dot(dot_, vec2(0.7548776662, 0.5698402910))) * 0.94 + 0.03;
    fragColor = tone > order ? ink * qt_Opacity : vec4(0.0);
}
