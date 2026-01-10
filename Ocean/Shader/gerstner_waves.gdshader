shader_type spatial;

struct Wave {
	float amplitude;
	float steepness;
	float wave_length;
	vec2 direction;
};

const Wave waves[] = {
	Wave(0.3, 0.4, 10.0, vec2(1.0, 0.0)),
	Wave(0.2, 0.3, 6.0, vec2(0.7, 2.94)),
	Wave(2.0, 0.2, 5.0, vec2(1.2, 0.5)),
	Wave(2.0, 0.4, 4.0, vec2(0.2, 0.8))
};


uniform float time;
uniform float height_scale = 1.0;
uniform sampler2D DEPTH_TEXTURE : hint_depth_texture, filter_linear_mipmap;
uniform float beer_factor = 0.8;
uniform vec4 _DepthGradientShallow: source_color = vec4(0.325, 0.807, 0.971, 0.725);
uniform vec4 _DepthGradientDeep: source_color = vec4(0.086, 0.407, 1, 0.749);
uniform float _DepthMaxDistance: hint_range(0, 1) = 1.0;
uniform float _DepthFactor = 1.0;
uniform vec4 water_colour : source_color;
uniform vec4 deep_water_colour : source_color;
varying float wave_height;
varying vec3 v_normal;


// REGION: Gerstner wave calculation
vec3 gerstnerWave(Wave wave, vec3 p, float t) {
    float k = 2.0 * PI / wave.wave_length;
    float c = sqrt(9.8 / k);
    vec2 d = normalize(wave.direction);
    float f = k * (dot(d, p.xz) - (c * t));
    float a = wave.steepness / k;
    return vec3(d.x * (a * cos(f)), wave.amplitude * a * sin(f), d.y * (a * cos(f)));
}

void computeGerstnerNormal(in Wave wave, in vec3 p, float t, inout vec3 tangent, inout vec3 binormal) {
    float k = 2.0 * PI / wave.wave_length;
    float c = sqrt(9.8 / k);
    vec2 d = normalize(wave.direction);
    float f = k * (dot(d, p.xz) - (c * t));
    float a = wave.steepness / k;
    tangent += normalize(vec3(1.0 - d.x * d.x * wave.steepness * sin(f), d.x * wave.steepness * cos(f), -d.x * d.y * (wave.steepness * sin(f))));
    binormal += normalize(vec3(-d.x * d.y * (wave.steepness * sin(f)), d.y * wave.steepness * cos(f), 1.0 - (d.y * d.y * wave.steepness * sin(f))));
}

void vertex() {
    vec3 original_p = (MODEL_MATRIX * vec4(VERTEX.xyz, 1.0)).xyz;
    vec3 displacement = vec3(0.0);
    vec3 tangent = vec3(1.0, 0.0, 0.0);
    vec3 binormal = vec3(0.0, 0.0, 1.0);
	Wave wave;
	for (int i = 0; i < waves.length(); i++) {
		wave = waves[i];
		displacement += gerstnerWave(wave, original_p, time / 2.0);
		computeGerstnerNormal(wave, original_p, time / 2.0, tangent, binormal);
	}
    VERTEX.y += height_scale * displacement.y;
    vec3 normal = normalize(cross(binormal, tangent));
    v_normal = normal;
    wave_height = VERTEX.y;
}
// END REGION: Gerstner wave calculation

// REGION: Surface material fragment calculation
vec4 alphaBlend(vec4 top, vec4 bottom) {
    vec3 color = (top.rgb * top.a) + (bottom.rgb * (1.0 - top.a));
    float alpha = top.a + bottom.a * (1.0 - top.a);
    return vec4(color, alpha);
}

void fragment() {
    float depthVal = texture(DEPTH_TEXTURE, SCREEN_UV).r;
    float depth = PROJECTION_MATRIX[3][2] / (depthVal + PROJECTION_MATRIX[2][2]);
    depth = depth + VERTEX.z;
    depth = exp(-depth * beer_factor);
    depth = 1.0 - depth;

    float waterDepth = clamp(depth / _DepthMaxDistance, 0.0, 1.0) * _DepthFactor;
    vec4 waterColor = mix(_DepthGradientShallow, _DepthGradientDeep, waterDepth);

    vec4 color = alphaBlend(waterColor, waterColor);

    NORMAL = v_normal;
    float wave_peak = clamp((wave_height - 2.8) * 2.0, 0.0, 4.0); // Adjust the threshold and scaling as needed
    vec3 peak_color = mix(color.rgb, vec3(1.0, 1.0, 1.0), wave_peak);

    ALBEDO = peak_color;
    EMISSION = peak_color / 2.0;
    ALPHA = color.a;
	//ALBEDO = color.xyz;
    ROUGHNESS = 0.1;
    CLEARCOAT = 1.0;
    CLEARCOAT_ROUGHNESS = 0.0;
    METALLIC = 0.5;
}