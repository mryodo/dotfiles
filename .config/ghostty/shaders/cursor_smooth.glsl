// Rex-style cursor: rounded corners + a rounded block that glides from the old
// position to the new one. Needs Ghostty >= 1.2 (cursor uniforms).
const float RADIUS = 4.5;      // corner radius in px (clamped for bar cursors)
const float TAU = 0.016;      // Rex-measured smoothing: closes ~2/3 of the gap per 60Hz frame

// Signed distance from `p` to a box of half-size `b` with corner radius `r`
float roundBox(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

vec2 center(vec4 c) { return c.xy + vec2(0.5, -0.5) * c.zw; }  // xy = top-left, y up

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    fragColor = texture(iChannel0, uv);

    vec4 cur = iCurrentCursor;
    vec2 half_ = 0.5 * cur.zw;
    vec2 p = fragCoord - center(cur);
    float r = min(RADIUS, 0.5 * min(cur.z, cur.w));

    // Round the native cursor: corner pixels take the colour just outside the cell
    // (top/bottom of a cell is almost always background).
    if (all(lessThan(abs(p), half_)) && roundBox(p, half_, r) > 0.0) {
        float side = p.x < 0.0 ? -(half_.x + 1.0) : (half_.x + 1.0);
        vec2 outside = vec2(center(cur).x + side, fragCoord.y);
        fragColor = texture(iChannel0, outside / iResolution.xy);
    }

    // Glide: rounded block easing from the previous cursor to the current one
    float t = (iTime - iTimeCursorChange) / (6.0 * TAU);  // done when <0.3% of the gap is left
    if (t >= 1.0) return;

    // Hide the native cursor until the glide arrives (like Rex: one moving cursor,
    // not a ghost chasing a cursor that's already there). Cursor-coloured pixels in
    // the cell become the background just left of it.
    // ponytail: the glyph under a block cursor may vanish for the glide's duration.
    if (all(lessThan(abs(p), half_)) &&
        distance(fragColor.rgb, iCurrentCursorColor.rgb) < 0.2) {
        vec2 outside = vec2(center(cur).x - half_.x - 1.0, fragCoord.y);
        fragColor = texture(iChannel0, outside / iResolution.xy);
    }

    float ease = 1.0 - exp(-6.0 * t);  // exponential approach, like Rex
    vec4 prev = iPreviousCursor;
    vec2 c = mix(center(prev), center(cur), ease);
    vec2 h = 0.5 * mix(prev.zw, cur.zw, ease);
    float d = roundBox(fragCoord - c, h, min(RADIUS, min(h.x, h.y)));
    float alpha = 1.0 - smoothstep(-0.5, 0.5, d);
    fragColor.rgb = mix(fragColor.rgb, iCurrentCursorColor.rgb, alpha);
}
