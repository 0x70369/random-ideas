// Workspace switch with depth (preset "workspace_depth", see effect.toml).
//
// Forward (higher index): the old workspace grows past the camera while it
// fades, and the new one comes from the distance, growing to full size.
// Backward (lower index): the old workspace shrinks into the distance, and
// the new one comes from behind the camera, shrinking to full size.
//
// Umbriel's interface (GLSL ES 1.00, no #version, main or precision):
//   - entry point vec4 animation(vec2 uv), uv over the whole output, (0, 0)
//     at the top left; returns premultiplied RGBA;
//   - umbriel_sample(uv) / umbriel_sample_incoming(uv): outgoing / incoming
//     workspace; umbriel_clamped_progress: 0 -> 1 along the configured curve;
//   - umbriel_workspace_axis: +1 towards the next workspace, -1 towards the
//     previous one, on the x (horizontal) or y (vertical) component. It is
//     only in Umbriel's source (src/workspace/workspace.cpp), not in the
//     docs, so check it if a future version breaks the direction.
//
// Tuning: the two scales below set the depth. Closer to 1.0 is subtler;
// further from it is more dramatic. While a workspace is smaller than the
// output, the uncovered edge is dark: that is part of the effect.

uniform vec2 umbriel_workspace_axis;

const float NEAR_SCALE = 1.2; // a workspace close to the camera
const float FAR_SCALE = 0.8;  // a workspace in the distance

// Maps uv to the coordinates of a scene drawn at the given scale, centered.
vec2 scaled(vec2 uv, float scale) {
  return (uv - 0.5) / scale + 0.5;
}

// 1.0 inside the scene, 0.0 outside it (transparent instead of stretching).
float inside(vec2 p) {
  vec2 s = step(vec2(0.0), p) * step(p, vec2(1.0));
  return s.x * s.y;
}

vec4 animation(vec2 uv) {
  float t = umbriel_clamped_progress;
  bool forward = umbriel_workspace_axis.x + umbriel_workspace_axis.y > 0.0;
  float out_scale = mix(1.0, forward ? NEAR_SCALE : FAR_SCALE, t);
  float in_scale = mix(forward ? FAR_SCALE : NEAR_SCALE, 1.0, t);
  vec2 p_out = scaled(uv, out_scale);
  vec2 p_in = scaled(uv, in_scale);
  vec4 outgoing = umbriel_sample(p_out) * inside(p_out);
  vec4 incoming = umbriel_sample_incoming(p_in) * inside(p_in);
  return mix(outgoing, incoming, smoothstep(0.0, 1.0, t));
}
