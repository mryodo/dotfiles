// Cursor trail: on a jump, a fading streak in the cursor colour shrinks from
// the old position into the new one. Small moves (typing, `l`) draw nothing.
const float DURATION = 0.12;  // seconds the trail stays visible
const float OPACITY = 0.5;    // trail strength at the start
const float MIN_CELLS = 2.0;  // ignore moves shorter than this many cell widths

// Distance from `p` to the segment `a`-`b`
float segment(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a, ba = b - a;
    return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    fragColor = texture(iChannel0, fragCoord / iResolution.xy);

    float t = (iTime - iTimeCursorChange) / DURATION;
    if (t >= 1.0) return;

    // `xy` is the top-left corner, `zw` the size; y grows upwards
    vec2 cur = iCurrentCursor.xy + vec2(0.5, -0.5) * iCurrentCursor.zw;
    vec2 prev = iPreviousCursor.xy + vec2(0.5, -0.5) * iPreviousCursor.zw;
    if (distance(cur, prev) < MIN_CELLS * iCurrentCursor.z) return;

    float ease = 1.0 - pow(1.0 - t, 3.0);  // tail catches up fast, then slows
    vec2 tail = mix(prev, cur, ease);
    float radius = 0.5 * min(iCurrentCursor.z, iCurrentCursor.w);
    float d = segment(fragCoord, tail, cur) - radius;
    float alpha = (1.0 - smoothstep(-1.0, 1.0, d)) * OPACITY * (1.0 - t);
    fragColor.rgb = mix(fragColor.rgb, iCurrentCursorColor.rgb, alpha);
}
