// Mineral Jade cursor trail — Ghostty custom shader (Ghostty >= 1.2 cursor uniforms).
//
// When the cursor jumps, the area it swept is drawn as a soft ribbon in the cursor colour.
// The ribbon tapers toward where the cursor came from, retracts into the cursor with an
// ease-out curve and is gone after DURATION seconds: no overshoot, no lingering glow.
// A faint halo marks where the cursor landed.
//
// Geometry: Ghostty passes the cursor as (left, top, width, height) in pixels with y
// pointing up (OpenGL), so the rectangle spans [x, x + w] x [y - h, y]. The framebuffer
// is linear light with premultiplied alpha; the ribbon is composited "over" it accordingly.
// Colours arrive as sRGB values, so the cursor's is converted first.

const float DURATION = 0.15; // seconds until the ribbon has fully retracted
const float OPACITY = 0.42; // peak ribbon opacity at the cursor end
const float TAIL = 0.30; // ribbon thickness at the far end, relative to the cursor
const float HALO = 0.10; // peak halo opacity around the landed cursor
const float MIN_MOVE = 1.0; // pixels; smaller moves (or none) draw nothing

vec2 centreOf(vec4 r) {
    return vec2(r.x + 0.5 * r.z, r.y - 0.5 * r.w);
}

vec3 linear(vec3 s) {
    return mix(s / 12.92, pow((s + 0.055) / 1.055, vec3(2.4)), step(0.04045, s));
}

// Signed distance to an axis-aligned box (centre c, half extents b).
float boxDistance(vec2 p, vec2 c, vec2 b) {
    vec2 q = abs(p - c) - b;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec4 base = texture(iChannel0, fragCoord / iResolution.xy);
    fragColor = base;

    float elapsed = iTime - iTimeCursorChange;
    if (elapsed >= DURATION || elapsed < 0.0 || iFocus == 0 || iCursorVisible == 0) {
        return;
    }
    // The very first cursor update has no meaningful origin.
    if (iPreviousCursor.z <= 0.0 || iPreviousCursor.w <= 0.0) {
        return;
    }

    vec2 from = centreOf(iPreviousCursor);
    vec2 to = centreOf(iCurrentCursor);
    vec2 travel = to - from;
    float travelLength = length(travel);
    if (travelLength < MIN_MOVE) {
        return;
    }

    float progress = clamp(elapsed / DURATION, 0.0, 1.0);
    float eased = 1.0 - pow(1.0 - progress, 3.0); // ease-out cubic

    // Swept area of the cursor rectangle: half thickness across the motion and half
    // length along it follow the rectangle's support in those directions.
    vec2 halfSize = 0.5 * mix(iPreviousCursor.zw, iCurrentCursor.zw, 0.5);
    vec2 along = travel / travelLength;
    vec2 across = vec2(-along.y, along.x);
    float halfThickness = abs(across.x) * halfSize.x + abs(across.y) * halfSize.y;
    float halfLength = abs(along.x) * halfSize.x + abs(along.y) * halfSize.y;

    vec2 rel = fragCoord - from;
    float s = dot(rel, along); // position along the path, 0 at the origin
    float t = clamp(s / travelLength, 0.0, 1.0); // 0 = where the cursor was, 1 = where it is

    // The tail retracts toward the cursor as the animation eases out.
    float tail = eased * travelLength;
    float thickness = halfThickness * mix(TAIL, 1.0, t);
    float acrossDistance = abs(dot(rel, across)) - thickness;
    float alongDistance = max(tail - s, s - travelLength - halfLength);
    float ribbonDistance = max(acrossDistance, alongDistance);
    float ribbon = 1.0 - smoothstep(-0.75, 0.75, ribbonDistance); // ~1.5 px anti-aliasing

    // Brighter near the cursor, fading toward the tail and over time. Moves of a cell or
    // two (typing) barely leave a ribbon; jumps across words, lines or panes do.
    float reach = smoothstep(0.8 * halfSize.y, 4.0 * halfSize.y, travelLength);
    float ribbonAlpha = ribbon * OPACITY * reach * mix(0.25, 1.0, t) * (1.0 - eased);

    // Soft halo around the landed cursor, a cell's height wide.
    float haloReach = max(halfSize.y, 4.0);
    float halo = 1.0 - smoothstep(0.0, haloReach, boxDistance(fragCoord, to, halfSize));
    float haloAlpha = halo * halo * HALO * (1.0 - eased);

    float alpha = clamp(max(ribbonAlpha, haloAlpha), 0.0, 1.0);
    vec3 colour = linear(iCurrentCursorColor.rgb);
    fragColor = vec4(colour * alpha + base.rgb * (1.0 - alpha), alpha + base.a * (1.0 - alpha));
}
