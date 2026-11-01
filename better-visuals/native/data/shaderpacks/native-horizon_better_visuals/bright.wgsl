fn bright_source(uv: vec2<f32>) -> vec3<f32> {
    let depth = depth_at(uv);
    // Sky/sun and distant clouds are not light emitters.
    if depth <= 0.0 {
        return vec3<f32>(0.0);
    }
    if length(view_position(uv, depth)) > 64.0 {
        return vec3<f32>(0.0);
    }
    let c = textureSampleLevel(scene_color, linear_sampler, uv, 0.0).rgb;
    let peak = max(c.r, max(c.g, c.b));
    let low = min(c.r, min(c.g, c.b));
    // Prefer coloured lights over sunlit white surfaces in this LDR input.
    let chroma = (peak - low) / max(peak, 0.001);
    let source = smoothstep(0.78, 0.98, peak) * smoothstep(0.10, 0.28, chroma);
    return c * source;
}

fn post(input: PostInput) -> vec4<f32> {
    // Horizontal Gaussian: a filled kernel, not samples on an empty ring.
    let weights = array<f32, 5>(0.227027, 0.1945946, 0.1216216, 0.054054, 0.016216);
    let step = vec2<f32>(2.5 / frame.resolution.x, 0.0);
    var glow = bright_source(input.uv) * weights[0];
    for (var i = 1u; i < 5u; i++) {
        let offset = step * f32(i);
        glow += (bright_source(input.uv + offset) + bright_source(input.uv - offset)) * weights[i];
    }
    return vec4<f32>(glow, 1.0);
}
