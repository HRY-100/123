shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Âge V, calculé une fois en petit : distance à la côte, positive en mer, négative à terre.

uniform vec2 R;
uniform sampler2D points : filter_nearest, repeat_disable;   // x, y ; 1 si un trait va au point suivant
uniform int NP = 0;

void fragment() {
	vec2 p = UV * R;
	float d = 1e6;
	bool terre = false;
	vec3 a = texelFetch(points, ivec2(0), 0).xyz;
	for (int i = 1; i < NP; i++) {
		vec3 b = texelFetch(points, ivec2(i, 0), 0).xyz;
		if (a.z > 0.5) {
			vec2 e = b.xy - a.xy;
			vec2 v = p - a.xy;
			vec2 z = v - e * clamp(dot(v, e) / max(dot(e, e), 1e-4), 0.0, 1.0);
			d = min(d, dot(z, z));
			if ((a.y > p.y) != (b.y > p.y) && p.x < e.x * v.y / e.y + a.x) { terre = !terre; }
		}
		a = b;
	}
	COLOR = vec4(sqrt(d) * (terre ? -1.0 : 1.0), 0.0, 0.0, 1.0);
}
