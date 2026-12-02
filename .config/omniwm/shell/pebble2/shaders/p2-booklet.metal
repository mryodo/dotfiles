#define OMNI_TEXTURE
// Pebble 2 "booklet" now-playing card, run as an `effect` over a stack holding the square artwork at
// its top: the art fades at its foot into a dark tint averaged from the art itself, and the whole
// card is vignetted at the edges.
// values.x = art height / card height, values.y = vignette strength 0-1, values.z = tint brightness 0-1.
float4 shade(float2 uv, constant OmniShader& shader, texture2d<float> image) {
    float a = clamp(shader.values.x, 0.05, 1.0);
    float3 tint = float3(0.0); // mean of a 6x6 grid over the art (fps = 0: runs once per art change)
    for (int i = 0; i < 6; ++i)
        for (int j = 0; j < 6; ++j)
            tint += omni_sample(image, (float2(i, j) + 0.5) / 6.0 * float2(1.0, a)).rgb;
    tint *= clamp(shader.values.z, 0.0, 1.0) / 36.0;
    float3 art = omni_sample(image, float2(uv.x, min(uv.y, a - 0.002))).rgb;
    float3 col = mix(art, tint, smoothstep(0.5 * a, a, uv.y)); // art melts into the tint over its lower half
    float2 d = (uv - 0.5) * float2(1.5, 1.2);
    col *= 1.0 - smoothstep(0.3, 1.0, length(d)) * clamp(shader.values.y, 0.0, 1.0);
    return float4(col, 1.0);
}
