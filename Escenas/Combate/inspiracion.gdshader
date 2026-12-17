shader_type canvas_item;

// Inspiración: el personaje brilla en blanco (sin tocar la transparencia).
// combate.gd anima "brillo" para que parpadee suave mientras dura la Inspiración.
uniform float brillo : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	COLOR = vec4(mix(c.rgb, vec3(1.0), brillo), c.a);
}
