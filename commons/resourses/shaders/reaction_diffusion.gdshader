// simulation_shader.gdshader
shader_type spatial;
render_mode unshaded;
uniform sampler2D prev_texture;
uniform vec2 texture_size = vec2(256.0, 256.0);

uniform float diffusion_a = 0.16;
uniform float diffusion_b = 0.08;
uniform float feed = 0.055;
uniform float kill = 0.062;
uniform float dt = 1.0;



vec2 laplacian_ab(sampler2D tex, vec2 uv) {
    vec2 pixel_size = 1.0 / texture_size;
    vec2 sum = -texture(tex, uv).rg;

    // Adjacent
    sum += texture(tex, uv + vec2(1.0, 0.0) * pixel_size).rg * 0.2;
    sum += texture(tex, uv + vec2(-1.0, 0.0) * pixel_size).rg * 0.2;
    sum += texture(tex, uv + vec2(0.0, 1.0) * pixel_size).rg * 0.2;
    sum += texture(tex, uv + vec2(0.0, -1.0) * pixel_size).rg * 0.2;

    // Diagonal
    sum += texture(tex, uv + vec2(1.0, 1.0) * pixel_size).rg * 0.05;
    sum += texture(tex, uv + vec2(-1.0, -1.0) * pixel_size).rg * 0.05;
    sum += texture(tex, uv + vec2(1.0, -1.0) * pixel_size).rg * 0.05;
    sum += texture(tex, uv + vec2(-1.0, 1.0) * pixel_size).rg * 0.05;

    return sum;
}

void fragment() {
    vec2 uv = UV;
    vec4 prev = texture(prev_texture, uv);
    float A = prev.r;
    float B = prev.g;

    // Calculate laplacians without dynamic vector indexing
    vec2 lap = laplacian_ab(prev_texture, uv);
    float lap_A = lap.x;
    float lap_B = lap.y;

    // Reaction calculations
    float reaction = A * B * B;

    // Update values
    A += (diffusion_a * lap_A - reaction + feed * (1.0 - A)) * dt;
    B += (diffusion_b * lap_B + reaction - (kill + feed) * B) * dt;

    // Clamp values
    A = clamp(A, 0.0, 1.0);
    B = clamp(B, 0.0, 1.0);

    ALBEDO = vec3(A, B, 0.0);
}