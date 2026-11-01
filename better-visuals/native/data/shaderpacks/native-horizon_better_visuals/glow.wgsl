fn post(input: PostInput) -> vec4<f32> {
    // Vertical Gaussian over the extracted lights; composite onto the original scene once.
    let weights = array<f32, 5>(0.227027, 0.1945946, 0.1216216, 0.054054, 0.016216);
    let step = vec2<f32>(0.0, 2.5 / frame.resolution.y);
    var halo = textureSampleLevel(previous, linear_sampler, input.uv, 0.0).rgb * weights[0];
    for (var i = 1u; i < 5u; i++) {
        let offset = step * f32(i);
        halo += (textureSampleLevel(previous, linear_sampler, input.uv + offset, 0.0).rgb
            + textureSampleLevel(previous, linear_sampler, input.uv - offset, 0.0).rgb) * weights[i];
    }
    let scene = textureSampleLevel(scene_color, linear_sampler, input.uv, 0.0);
    return vec4<f32>(scene.rgb + halo * 0.55, scene.a);
}
