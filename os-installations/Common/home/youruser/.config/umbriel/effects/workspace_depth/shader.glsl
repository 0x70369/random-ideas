// Workspace switch as a camera flight through glass, like Smash Hit's zen
// mode, where nothing breaks (preset "workspace_depth", effect.toml).
//
// The workspaces are panes of tinted, scratched glass in a row along the
// camera's line of sight, GAP apart, and the camera flies from one to the
// next without colliding. Forward (higher index): the old pane comes at the
// camera and its content fades, leaving the glass: thick, coloured glass
// with an uneven surface. It tints what is behind it and bends it in waves,
// frosts it where the surface is smudged, splits the colours, reflects more
// towards the edges of the view (Fresnel) and shows smudges and scratches,
// which grow and fly past as it comes closer. The camera then passes through
// it. The far pane is a glass slab too: while it is smaller than the view,
// its edges show a bevel that is tinted and catches the light from the top
// left. Backward (lower index): the same flight in reverse.
//
// Perspective: a pane at distance d from the camera looks 1/d times its real
// size; at rest a pane is at d = 1 and fills the output.
//
// Umbriel's interface (GLSL ES 1.00, no #version, main or precision):
//   - entry point vec4 animation(vec2 uv), uv over the whole output, (0, 0)
//     at the top left; returns premultiplied RGBA;
//   - umbriel_sample(uv) / umbriel_sample_incoming(uv): outgoing / incoming
//     workspace; umbriel_clamped_progress: 0 -> 1 along the configured curve;
//     umbriel_size: output size in logical pixels;
//   - umbriel_workspace_axis: +1 towards the next workspace, -1 towards the
//     previous one, on the x (horizontal) or y (vertical) component. It is
//     only in Umbriel's source (src/workspace/workspace_group.cpp), not in
//     the docs, so check it if a future version breaks the direction.
//
/// https://docs.noctalia.dev/umbriel/effects/
/// https://github.com/noctalia-dev/umbriel/blob/b8694bb/src/workspace/workspace_group.cpp#L846
//
// While the far pane is smaller than the output, BACKDROP shows around it.

uniform vec2 umbriel_workspace_axis;

const float GAP = 1.0;          // distance between panes; 1.0 or more, so the
                                // camera really passes the near one
const float GLASS_FROM = 0.6;   // distance where the content starts to fade
const float GLASS_TO = 0.12;    // distance where only the glass is left
const float PASS = 0.08;        // distance over which the glass fades as the
                                // camera goes through it
const vec3 TINT = vec3(0.45, 0.62, 0.82); // light the glass lets through
const float SCATTER = 0.08;     // glow of the glass's own colour
const float WAVES = 0.008;      // how much the uneven surface bends the view
const float WAVE_SIZE = 5.0;    // waves per pane height (more: smaller ones)
const float FROST = 0.006;      // blur behind the smudges (0.0 to disable)
const float SMUDGE = 0.06;      // brightness of the smudges
const float DISPERSION = 0.016; // colour split at the glass (0.0 to disable)
const float SHEEN = 0.18;       // brightness of the diagonal reflection
const float FRESNEL = 0.25;     // extra reflection towards the view's edges
const float RIM = 0.02;         // width of the far pane's bevel, pane units
const float RIM_LIGHT = 0.5;    // brightness of the bevel's highlight
const float SCRATCH = 0.35;     // brightness of the scratches (0.0: none)
const float SCRATCH_CELL = 0.05; // spacing of the scratches, in pane units
const float SCRATCH_PX = 1.0;   // width of a scratch, in pixels
const vec3 BACKDROP = vec3(0.180, 0.204, 0.251); // void (Nord #2E3440)

bool forward;

// The pane the camera passes through and the one it flies towards.
vec4 near_pane(vec2 p) {
    return forward ? umbriel_sample(p) : umbriel_sample_incoming(p);
}

vec4 far_pane(vec2 p) {
    vec2 s = step(vec2(0.0), p) * step(p, vec2(1.0)); // 1 inside the pane
    vec4 pane = forward ? umbriel_sample_incoming(p) : umbriel_sample(p);
    return mix(vec4(BACKDROP, 1.0), pane, s.x * s.y);
}

// Random value in [0, 1) for a grid cell (Dave Hoskins' sine-free hash, so
// it stays stable at low float precision).
float hash(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

// Smooth random field (value noise, 3 octaves) in [0, 1], the uneven glass
// surface; p in pane units.
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

float surface_height(vec2 p) {
    p *= WAVE_SIZE;
    return 0.57 * noise(p) + 0.29 * noise(p * 2.03 + 11.0)
           + 0.14 * noise(p * 4.01 + 23.0);
}

// Scratches on the glass at point p (pane units, aspect-corrected): some
// grid cells hold a straight scratch of random angle and length that may
// cross into the neighbouring cells. Returns 0.0 to 1.0.
float scratches(vec2 p, float width) {
    vec2 cell = floor(p / SCRATCH_CELL);
    float result = 0.0;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 id = cell + vec2(float(x), float(y));
            if (hash(id) < 0.35) { // only about a third of the cells
                vec2 centre = (id + vec2(hash(id + 17.0), hash(id + 31.0)))
                              * SCRATCH_CELL;
                float angle = hash(id + 47.0) * 3.1416;
                vec2 half_len = vec2(cos(angle), sin(angle))
                                * SCRATCH_CELL * (0.3 + 1.2 * hash(id + 59.0));
                // Distance from p to the segment centre +- half_len.
                vec2 rel = p - centre;
                float t = clamp(dot(rel, half_len) / dot(half_len, half_len),
                                -1.0, 1.0);
                float dist = length(rel - half_len * t);
                float fade = 1.0 - t * t; // thinner towards the ends
                float line = (1.0 - smoothstep(0.0, width, dist)) * fade;
                result = max(result, line * (0.4 + 0.6 * hash(id + 71.0)));
            }
        }
    }
    return result;
}

vec4 animation(vec2 uv) {
    forward = umbriel_workspace_axis.x + umbriel_workspace_axis.y > 0.0;
    float travel = forward ? umbriel_clamped_progress
                           : 1.0 - umbriel_clamped_progress;
    float d_near = 1.0 - GAP * travel;
    float d_far = 1.0 + GAP * (1.0 - travel);
    vec2 c = uv - 0.5;

    // 1.0 while the near pane's content is solid, 0.0 once only glass is left.
    float solid = smoothstep(GLASS_TO, GLASS_FROM, d_near);
    // 1.0 while there is glass in front of the camera, 0.0 once through it.
    float glass = smoothstep(0.0, PASS, d_near);
    // The glass shows its surface (scratches, reflection) as it comes closer.
    float surface = glass * smoothstep(1.0, GLASS_FROM, d_near);

    // Point on the near pane, in pane units; it scales with d_near, so the
    // surface, scratches and reflection grow and sweep past as it comes closer.
    vec2 q = c * d_near;
    float aspect = umbriel_size.x / umbriel_size.y;
    vec2 qa = q * vec2(aspect, 1.0);

    // The surface's slope bends the view; its high spots are the smudges.
    float h = surface_height(qa);
    float e = 0.01;
    vec2 slope = vec2(surface_height(qa + vec2(e, 0.0)) - h,
                      surface_height(qa + vec2(0.0, e)) - h) / e;
    float smudge = smoothstep(0.5, 0.8, h);

    // The far pane through the glass: bent, frosted (4 samples spread by the
    // smudges), colour-split and tinted.
    vec2 p_far = c * d_far + 0.5 + slope * WAVES * glass / WAVE_SIZE;
    vec2 split = (slope * 0.1 + c) * DISPERSION * glass;
    float blur = FROST * glass * (0.3 + smudge);
    vec4 far = 0.25 * (far_pane(p_far + vec2(blur, blur))
                       + far_pane(p_far + vec2(-blur, blur))
                       + far_pane(p_far + vec2(blur, -blur))
                       + far_pane(p_far + vec2(-blur, -blur)));
    far.r = far_pane(p_far + split).r;
    far.b = far_pane(p_far - split).b;
    // Bevel on the far pane's edges; it fades out as the pane reaches the
    // view, so the last frame is the plain workspace.
    vec2 pf = c * d_far + 0.5;
    vec2 to_edge = min(pf, 1.0 - pf) * vec2(aspect, 1.0); // in pane heights
    float edge_dist = min(to_edge.x, to_edge.y);
    vec2 normal = to_edge.x < to_edge.y ? vec2(sign(pf.x - 0.5), 0.0)
                                        : vec2(0.0, sign(pf.y - 0.5));
    float lit = 0.5 + 0.5 * dot(normal, vec2(-0.6, -0.8)); // top left light
    float bevel = (1.0 - smoothstep(0.0, RIM, edge_dist))
                  * step(0.0, edge_dist) * smoothstep(1.0, 1.15, d_far);
    far.rgb = mix(far.rgb, far.rgb * TINT + TINT * 0.25, bevel)
              + RIM_LIGHT * bevel * bevel * (0.3 + 0.7 * lit);

    far.rgb = far.rgb * mix(vec3(1.0), TINT, glass) + TINT * SCATTER * glass;

    float width = SCRATCH_PX / umbriel_size.y * d_near;
    float scratch = SCRATCH * scratches(qa, width);
    float band = (q.x - q.y) * 8.0;
    float sheen = SHEEN * exp(-band * band);
    float fresnel = FRESNEL * pow(min(length(c) * 1.6, 1.0), 3.0);
    float light = surface * (scratch + sheen + fresnel + SMUDGE * smudge);

    vec4 near = near_pane(q + 0.5);
    return mix(far, near, solid) + vec4(vec3(light), 0.0);
}
