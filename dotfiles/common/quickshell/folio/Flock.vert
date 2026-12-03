#version 440
// Rebuild after editing: /usr/lib/qt6/bin/qsb --qt6 -b -o Flock.vert.qsb Flock.vert
//
// Every dot in flight is a square of the mesh, put where it is by now. The mesh
// is one row of columns in threes: the left and right edge of a dot, then a
// break, which the fragment shader cuts so that no dot is joined to the next.
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out float keep;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float most;
    float count;
    float travel;
    float gathering;
    float seed;
    float far;
    float cell;
    float fromAt;
    float toAt;
    vec2 origin;
    vec2 near;
    vec4 from;
    vec4 to;
    vec4 ink;
};

float chance(float bird, float which) {
    return fract(sin(bird * 12.9898 + which * 78.233 + seed * 37.719) * 43758.5453);
}

float ramp(float lo, float hi, float value) {
    return clamp((value - lo) / (hi - lo), 0.0, 1.0);
}

float ease(float k) {
    return k * k * (3.0 - 2.0 * k);
}

// The point this far round a rectangle, clockwise from its top left, and this far outside it.
vec2 edge(float s, vec4 r, float off) {
    float round_ = 2.0 * (r.z + r.w);
    s = mod(mod(s, round_) + round_, round_);
    if (s < r.z) return vec2(r.x + s, r.y - off);
    s -= r.z;
    if (s < r.w) return vec2(r.x + r.z + off, r.y + s);
    s -= r.w;
    if (s < r.z) return vec2(r.x + r.z - s, r.y + r.w + off);
    return vec2(r.x - off, r.y + r.w - (s - r.z));
}

void main() {
    float column = floor(qt_MultiTexCoord0.x * most * 3.0 + 0.5);
    float bird = floor(column / 3.0);
    float part = column - bird * 3.0;
    keep = part > 1.5 ? -1000.0 : 1.0;

    vec2 a, b;
    float bend, own, delay, span, settling;
    bool waits;
    if (gathering > 0.5) {
        float s = bird / count * 2.0 * (to.z + to.w);
        a = edge(s + (chance(bird, 1.0) - 0.5) * 220.0, to, 30.0 + chance(bird, 2.0) * 150.0);
        b = edge(s, to, chance(bird, 3.0) * 7.0);
        bend = (chance(bird, 4.0) - 0.5) * 60.0;
        own = chance(bird, 5.0);
        delay = chance(bird, 6.0) * 0.3;
        span = 0.5;
        settling = 0.5;
        waits = false;
    } else {
        float u = bird / count - 0.5;
        a = edge(fromAt + u * 2.0 * (from.z + from.w), from, chance(bird, 1.0) * 7.0);
        b = edge(toAt - u * 2.0 * (to.z + to.w), to, chance(bird, 2.0) * 7.0);
        bend = (chance(bird, 3.0) - 0.5) * 150.0;
        own = chance(bird, 4.0);
        delay = 0.5 * distance(a, near) / far + own * 0.06;
        span = 0.42;
        settling = 0.72;
        waits = true;
    }

    float f = ramp(delay, delay + span, travel);
    bool shown = bird < count;
    if (f <= 0.0)
        shown = shown && waits && own <= ease(ramp(0.0, 0.3, travel)) * 0.55;
    else if (f >= 1.0)
        shown = shown && own <= 1.0 - ease(ramp(settling, 1.0, travel));

    float e = ease(f);
    vec2 way = b - a;
    float arc = sin(e * 3.14159265359) * bend;
    vec2 at = a + way * e + vec2(-way.y, way.x) / max(length(way), 1.0) * arc - origin;
    vec2 corner = floor(at / cell) * cell;
    if (shown)
        corner += vec2(min(part, 1.0), qt_MultiTexCoord0.y) * cell;
    gl_Position = qt_Matrix * vec4(corner, 0.0, 1.0);
}
