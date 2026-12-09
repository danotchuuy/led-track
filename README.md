# led-track

Parametric, 3D-printable diffuser tracks for WS2814 LED strip, in OpenSCAD.

Each track type lives in its own folder. A run is made of sections printed to
whatever lengths fit the space, joined end to end, with a mount at every
junction.

| Type | Folder | Where it goes | Size at defaults |
| --- | --- | --- | --- |
| Surface | `surface/` | Flat on a wall, ceiling or shelf | 20.6 mm wide, 19.2 mm tall |
| Corner | `corner/` | In an inside corner, lighting out at 45° | 33.5 mm along each wall |

| Surface | Corner |
| --- | --- |
| ![Surface track](docs/surface.png) | ![Corner track](docs/corner.png) |
| ![Surface cross-section](docs/surface-section.png) | ![Corner cross-section](docs/corner-section.png) |

In the cross-sections: track body grey, diffuser yellow, snap keys orange,
mount blue.

> **Not yet test-printed.** The parts render cleanly and are checked for
> overlaps, but the snap fits have not been tried on a printer. Print a 40 mm
> section with its diffuser, key and mount first, and adjust `fit`.

## How it goes together

- **Track section.** A plain extrusion with the same pockets in both ends, and
  a profile that is mirror-symmetric. Either end mates with either end of the
  next section, so a section can be turned around freely.
- **Connectors**, chosen with `connector`:
  - `key`: an internal snap key, a flat double-ended fork. Two per joint. The
    prongs click into detents inside the pockets.
  - `rod`: two rods per joint, a push fit in round holes. `rod_d = 1.75` takes
    an offcut of filament; set it to 2 or 3 for steel rod (3 needs a thicker
    `wall` or `leg`).
  - `none`: plain ends, held only by the mounts.
- **Diffuser.** A flat cap with two legs that snap into grooves at the top of
  the channel. Same length as its section.
- **Pattern** (optional). A pattern let into the diffuser's outer face as a
  second part, for a second filament. See [Diffuser patterns](#diffuser-patterns).
- **Mount.** Every profile has an undercut channel along its back. The mount
  screws to the wall first and the track presses onto it. Put one across each
  junction, half under each section, and one at each end of the run. Because
  the channel runs the full length, more can go anywhere along a long section.
  - Surface: a flat plate with four spring arms that hook over the channel
    lips. Two countersunk screws.
  - Corner: a V-shaped cradle that sits in the gap behind the track, with two
    prongs that hook inside the channel. One screw into each wall.

  A snapped-on track does not pull straight off. Slide it along the mount to
  remove it.

## Making parts

Open `surface/surface.scad` or `corner/corner.scad` in OpenSCAD, set the
parameters in the Customizer, pick a `part`, render and export. Or from a
shell:

```sh
./build.sh surface                           # out/surface/*.stl at defaults
./build.sh corner length=310 connector=rod   # any parameter as name=value
./build.sh surface pattern=hex run=310,310,180   # a whole run, see below
```

`build.sh` uses a local `openscad` if there is one, otherwise Docker
(`openscad/openscad:dev`, or the image named in `$OPENSCAD_IMAGE`). Packing a
patterned diffuser into a `.3mf` also needs `python3`.

`part` is one of:

| `part` | What you get |
| --- | --- |
| `track`, `diffuser`, `key`, `mount` | One part, in print orientation |
| `pattern` | The pattern inlay on its own, in the same position as `diffuser` |
| `assembly` | Two sections joined, with connectors and three mounts |
| `section` | Cross-section through the joint |
| `clash` | Whatever overlaps in the assembly. Should be empty apart from zero-thickness faces. |

### Main parameters

| Parameter | Default | Meaning |
| --- | --- | --- |
| `length` | 200 | Length of this section |
| `connector` | `key` | `key`, `rod` or `none` |
| `strip_w` | 12 | Strip width. Most WS2814 strip is 12 mm, some is 10. Measure yours. |
| `depth` | 14 surface, 10 corner | Strip to diffuser. More depth hides the individual LEDs better. |
| `wall` (surface) | 4 | Side wall thickness |
| `leg`, `corner_gap` (corner) | 5, 14 | Leg thickness, and wall corner to the track's back |
| `rod_d` | 1.75 | Rod diameter |
| `screw_d`, `head_d` | 3.6, 7.2 | Mount screw shank clearance and head diameter |
| `fit` | 0.15 | Clearance per side on every mating face |

Less common ones (diffuser thickness, key size, mount size) are at the top of
`lib/track.scad`; override them with `-D` or `name=value`. A combination that
leaves no room for a connector or the mount channel stops with a message
saying which parameter to change.

To fill a space: divide it into sections no longer than your printer's bed,
and give each its own `length`. Only `track` and `diffuser` depend on
`length`.

## Diffuser patterns

Set `pattern` to put a pattern in the diffuser's outer face:

| `pattern` | Two sections joined (surface track, defaults) |
| --- | --- |
| `stripes` | ![stripes](docs/pattern-stripes.png) |
| `chevron` | ![chevron](docs/pattern-chevron.png) |
| `diamonds` | ![diamonds](docs/pattern-diamonds.png) |
| `dots` | ![dots](docs/pattern-dots.png) |
| `hex` | ![hex](docs/pattern-hex.png) |
| `waves` | ![waves](docs/pattern-waves.png) |

The pattern is a separate solid that fills a recess of the same shape in the
diffuser, so the two print together in two filaments: an opaque pattern on a
translucent diffuser shows as a silhouette when the strip is lit, or the other
way round. `build.sh` writes them as `diffuser.3mf`, one object with a
`diffuser` part and a `pattern` part, and also as `diffuser-body.stl` and
`diffuser-pattern.stl` for slicers that would rather have those. In the slicer,
give each part its own filament.

| Parameter | Default | Meaning |
| --- | --- | --- |
| `pattern` | `none` | One of the names above |
| `pattern_pitch` | 16 | Repeat distance along the run |
| `pattern_fill` | 0.4 | Roughly how much of the face the pattern covers |
| `pattern_depth` | 0.4 | Depth from the outer face. The diffuser prints face down, so 0.4 is the first two 0.2 mm layers. Set it to `diff_t` (1.2) to go right through. |
| `pattern_margin` | 0.6 | Plain border along each edge |
| `pattern_offset` | 0 | Distance from the start of the run to the start of this section |

**Carrying the pattern across joints.** The pattern is drawn once for the
whole run and each section takes its own slice of it, starting at
`pattern_offset`. Give `build.sh` the section lengths in order and it works
the offsets out:

```sh
./build.sh surface pattern=hex run=310,310,180
```

writes `diffuser-1.3mf`, `diffuser-2.3mf`, `diffuser-3.3mf` and a
`track-<length>.stl` for each different length. Fit the diffusers in that
order, all the same way round (the start of each is the end at x = 0 in the
file). If every length is a multiple of `pattern_pitch`, the diffusers are
identical and the order stops mattering.

A new pattern is one more branch in `pattern_2d()` in `lib/pattern.scad`.

## Examples

Ready-made files, 96 mm long, to look at or to print as a fit test:

| Folder | What |
| --- | --- |
| [`examples/surface/`](examples/surface) | Surface track, `hex` diffuser, key, mount |
| [`examples/corner/`](examples/corner) | Corner track, `chevron` diffuser (`pattern_pitch=24`), key, mount |
| [`examples/surface-run/`](examples/surface-run) | A two-section run (96 + 64 mm) with `waves` carried across the joint |

## Printing

| Part | Orientation (as exported) | Notes |
| --- | --- | --- |
| Surface track | Back on the bed | The mount channel bridges 15 mm; no supports |
| Corner track | Lying on one leg | Every face is then at 45° or steeper; no supports |
| Diffuser | Outer face on the bed | White or natural, 100% infill. `diff_t` sets how much light it passes. With a pattern, the colour change is only in the first layers. |
| Key | Flat | |
| Surface mount | Arms on the bed | |
| Corner mount | Standing on end | So the prongs flex along the layers, not across them |

PETG is the safer choice for the keys, mounts and diffuser, which all flex
when they snap. A white track body reflects more light than a dark one.

## Adding a track type

Make a folder with a `.scad` file that includes `lib/track.scad` and provides:

1. A 2D base profile, drawn with x across and y away from the mounting
   surface, **symmetric about x = 0**. Subtract `mount_channel_2d()` from its
   back (y = 0) and `diffuser_seat_2d(w)` where the diffuser sits.
2. `conn_pos`: where the connectors go in that profile, as `[x, y, tilt]`,
   mirrored left and right.
3. A mount that engages the channel: `mount_plate()` from the library if the
   back is flat on the surface, or its own.

`track(length, conn_pos) profile();` then makes the section, and `assembly`,
`section` and `clash` work as they do for the existing types. `surface.scad`
is the shortest example.
