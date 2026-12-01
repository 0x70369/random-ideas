// Workspace switch as a camera flight (preset "workspace_depth", effect.toml).
//
// The workspaces are glass panes in a row along the camera's line of sight,
// GAP apart, and the camera flies from one to the next without colliding.
// Forward (higher index): the old pane comes at the camera, turns to glass
// (it fades, bends and splits the colours of what is behind it, and catches
// a reflection) and is passed through; the new one waits in the distance.
// Backward (lower index): the same flight in reverse; the camera backs out
// through the new pane, which goes from glass to solid.
//
// Perspective: a pane at distance d from the camera looks 1/d times its real
// size; at rest a pane is at d = 1 and fills the output.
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
// While the far pane is smaller than the output, its uncovered edge is dark.

uniform vec2 umbriel_workspace_axis;

const float GAP = 1.0;          // distance between panes; 1.0 or more, so the
                                // camera really passes the near one
const float GLASS_FROM = 0.6;   // distance where the near pane starts to clear
const float GLASS_TO = 0.12;    // distance where it is fully clear
const float REFRACTION = 0.07;  // how much the glass bends the far pane
const float DISPERSION = 0.016; // colour split at the glass (0.0 to disable)
const float SHEEN = 0.18;       // brightness of the reflection on the glass

bool forward;

// The pane the camera passes through and the one it flies towards.
vec4 near_pane(vec2 p) {
  return forward ? umbriel_sample(p) : umbriel_sample_incoming(p);
}

vec4 far_pane(vec2 p) {
  vec2 s = step(vec2(0.0), p) * step(p, vec2(1.0)); // dark outside the pane
  return (forward ? umbriel_sample_incoming(p) : umbriel_sample(p)) * s.x * s.y;
}

vec4 animation(vec2 uv) {
  forward = umbriel_workspace_axis.x + umbriel_workspace_axis.y > 0.0;
  float travel = forward ? umbriel_clamped_progress
                         : 1.0 - umbriel_clamped_progress;
  float d_near = 1.0 - GAP * travel;
  float d_far = 1.0 + GAP * (1.0 - travel);
  vec2 c = uv - 0.5;

  // 1.0 while the near pane is solid, 0.0 once the camera is through it.
  float solid = smoothstep(GLASS_TO, GLASS_FROM, d_near);
  // The glass effects peak halfway through clearing and vanish at both ends.
  float glass = 4.0 * solid * (1.0 - solid);

  vec2 p_far = c * d_far + 0.5 + c * REFRACTION * glass;
  vec2 split = c * DISPERSION * glass;
  vec4 far = far_pane(p_far);
  far.r = far_pane(p_far + split).r;
  far.b = far_pane(p_far - split).b;

  // A diagonal reflection fixed on the near pane, so it grows and sweeps
  // outwards as the pane comes closer.
  float band = (c.x - c.y) * d_near * 8.0;
  float sheen = SHEEN * glass * exp(-band * band);

  vec4 near = near_pane(c * d_near + 0.5);
  return mix(far, near, solid) + vec4(vec3(sheen), 0.0);
}
