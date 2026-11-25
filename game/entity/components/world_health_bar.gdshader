// Billboard health bar. The left part (UV.x < ratio) is the fill, the rest is the back.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

instance uniform float ratio : hint_range(0.0, 1.0) = 1.0;
uniform vec4 fill_color : source_color = vec4(0.815686, 0.262745, 0.352941, 1.0);
uniform vec4 back_color : source_color = vec4(0.03, 0.04, 0.05, 0.75);
// Border width in UV units, for the horizontal and the vertical edges.
uniform vec2 border = vec2(0.012, 0.12);

void vertex() {
	// Keep the position, use the camera rotation. The quad always faces the camera.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 inner = (UV - border) / (vec2(1.0) - 2.0 * border);
	bool inside = all(greaterThanEqual(inner, vec2(0.0))) && all(lessThanEqual(inner, vec2(1.0)));
	vec4 color = (inside && inner.x <= ratio) ? fill_color : back_color;
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
