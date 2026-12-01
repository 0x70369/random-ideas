# Per-workspace glass colours (planned)

The workspace switch animation (`effects/workspace_depth`) flies the camera
through panes of tinted, scratched glass, like Smash Hit's zen mode. The plan
is to give every workspace the colour of the Smash Hit checkpoint with the
same number, so the glass tint changes with the workspaces being switched.

## Status

Blocked: a reveal shader only gets the direction of the switch
(`umbriel_workspace_axis`), not which workspaces are involved. Requested
upstream, with the proposed fix (a `umbriel_workspace_indices` uniform with
the source and target indices):
https://github.com/noctalia-dev/umbriel/issues/968

Until then the shader uses a single `TINT`.

## Colours

Taken from gameplay screenshots of each checkpoint (dominant colours, HUD
excluded). Ocean's main cyan (#1AACD2) is almost Holodeck's, so Ocean uses
the lighter cyan of its stairs.

| Workspace | Checkpoint | Colour |
| --------- | ---------- | --------- |
| 1         | Night      | `#566B8F` |
| 2         | Holodeck   | `#1DAACC` |
| 3         | Cave       | `#5E5265` |
| 4         | Canyon     | `#C35E5C` |
| 5         | Ocean      | `#74E6F9` |
| 6         | Pink Cave  | `#C84583` |
| 7         | River      | `#DC380C` |
| 8         | Brownie    | `#842E29` |
| 9         | Geometry   | `#397C56` |

The tint multiplies the light behind the glass, so dark or saturated colours
(Night, Brownie) must be lightened (mixed with white) in the shader, or the
workspace behind the glass turns almost black during the switch.
