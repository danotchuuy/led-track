// Shared geometry for every track type.
//
// A track type `include`s this file, sets its own parameters, and supplies:
//   - a 2D base profile (x across, y away from the mounting surface),
//     mirror-symmetric about x = 0 so a section can be turned end for end
//   - the connector positions in that profile
//   - a mount that snaps into the mount channel
//
// Conventions: 2D profiles are swept along +X, with profile x -> Y and
// profile y -> Z. Both ends of a section are identical (pockets only); the
// connectors are loose parts. All dimensions in mm.
//
// The type file must define: length, connector, fit, rod_d, screw_d, head_d,
// and the pattern_* parameters.
// Everything below can be overridden after the include, or with -D.

include <pattern.scad>

$fn = 48;
eps = 0.01;

// Diffuser: flat cap with two snap legs
diff_t  = 1.2;   // cap thickness (light passes through this)
ledge   = 1.2;   // how far the cap rests on each side
leg_len = 5;     // snap leg length
leg_t   = 0.8;   // snap leg thickness
snap_r  = 0.45;  // snap bead radius

// Internal snap key: flat double-ended fork, one per pocket pair
key_t     = 1.6;  // thickness
key_h     = 5;    // height
key_len   = 12;   // length inside each section
key_bump  = 0.5;  // detent height
key_prong = 1.2;  // prong thickness

// Rod connector: pin length inside each section (rod_d is set per type)
rod_len = 15;

// Mount channel in the back of every profile, and the plate that fits it
plate_t   = 2.6;  // mount thickness inside the channel
plate_len = 36;   // mount length along the track (half under each section)
mount_w   = 14;   // channel mouth width
lip_t     = 1.0;  // channel lip thickness
lip_o     = 0.5;  // channel lip overhang per side
roof      = 1.2;  // material left between channel and LED floor

function chan_h()  = plate_t + 0.2;
function floor_t() = chan_h() + roof;

// ---------------------------------------------------------------- helpers

// Sweep a 2D profile along +X.
module sweep(len) {
    rotate([90, 0, 90]) linear_extrude(len) children();
}

// Countersunk screw: head flush at the origin, shank toward -Z, and a
// clearance bore toward +Z for the head and the driver.
module csk() {
    c = (head_d - screw_d) / 2;
    translate([0, 0, -20]) cylinder(d = screw_d, h = 20 + eps);
    translate([0, 0, -c]) cylinder(d1 = screw_d, d2 = head_d, h = c + eps);
    cylinder(d = head_d + 1, h = 30);
}

// ---------------------------------------------------------- mount channel

// Negative. Undercut slot cut into the back face (y = 0) of a profile.
module mount_channel_2d() {
    mh = mount_w / 2;
    c = 0.5;  // lead-in chamfer
    w = mh + lip_o;
    polygon([
        [-(mh + c), -1], [mh + c, -1], [mh + c, 0], [mh, c], [mh, lip_t],
        [w, lip_t], [w, chan_h()], [-w, chan_h()], [-w, lip_t],
        [-mh, lip_t], [-mh, c], [-(mh + c), 0],
    ]);
}

// Mount plate for a flat surface, as installed: surface at z = 0, centred on
// the joint at x = 0. Spring arms hook over the channel lips; the track
// presses on, and slides off along its length. Print upside down.
module mount_plate() {
    mh = mount_w / 2 - fit;
    L = plate_len;
    arm_w = 1.4;
    slot = 1.0;
    sp = mh - arm_w - slot;     // spine half width
    root = 6;                   // full-width block that centres the plate
    z1 = lip_t + 0.15;          // underside of the arms
    bump = lip_o + fit - 0.1;   // how far the hooks reach past the mouth
    difference() {
        union() {
            translate([-L / 2, -sp, 0]) cube([L, 2 * sp, plate_t]);
            translate([-root / 2, -mh, 0]) cube([root, 2 * mh, plate_t]);
            for (sx = [0, 1], sy = [0, 1]) mirror([sx, 0, 0]) mirror([0, sy, 0]) {
                translate([root / 2 - eps, mh - arm_w, z1])
                    cube([L / 2 - root / 2, arm_w, plate_t - z1]);
                // hook, chamfered on the side the lips meet first
                translate([L / 2 - 2.5, mh, z1]) hull() {
                    linear_extrude(plate_t - z1 - 0.6)
                        scale([2 / bump, 1]) circle(r = bump);
                    linear_extrude(plate_t - z1)
                        scale([2 / 0.05, 1]) circle(r = 0.05);
                }
            }
        }
        for (sx = [-1, 1]) translate([sx * (L / 2 - 7), 0, plate_t]) csk();
    }
}

// --------------------------------------------------------------- diffuser

// Negative. Seat for the diffuser, with y = 0 at the cap's underside and
// `iw` the inside width between the faces the legs run down.
module diffuser_seat_2d(iw) {
    translate([-(iw / 2 + ledge), 0]) square([iw + 2 * ledge, diff_t + 1]);
    for (s = [-1, 1])
        translate([s * iw / 2, -(leg_len - 0.8)]) circle(r = snap_r + 0.1);
}

module diffuser_2d(iw) {
    w = iw / 2 + ledge - fit;
    x1 = iw / 2 - fit;
    translate([-w, 0]) square([2 * w, diff_t]);
    for (s = [0, 1]) mirror([s, 0]) {
        translate([x1 - leg_t, -leg_len]) square([leg_t, leg_len + eps]);
        intersection() {
            translate([x1, -(leg_len - 0.8)]) circle(r = snap_r);
            translate([x1 - leg_t, -leg_len]) square([leg_t + 1, leg_len]);
        }
    }
}

// The cap's footprint is this wide.
function cap_w(iw) = iw + 2 * (ledge - fit);

// One section's diffuser in place: `iw` as above, `z` the cap's underside.
// With a pattern this is the diffuser without the inlay.
module diffuser_body(iw, z) {
    difference() {
        translate([0, 0, z]) sweep(length) diffuser_2d(iw);
        pattern_inlay(iw, z, cutter = true);
    }
}

// The pattern as its own solid, let into the outer face. It fills exactly
// the space cut from diffuser_body, so the two load as one two-colour object.
module pattern_inlay(iw, z, cutter = false) {
    e = cutter ? 1 : 0;
    w = cap_w(iw) - 2 * pattern_margin;
    if (pattern != "none")
        translate([0, 0, z + diff_t - pattern_depth])
            linear_extrude(pattern_depth + e) intersection() {
                translate([-e, -w / 2]) square([length + 2 * e, w]);
                translate([-pattern_offset, 0])
                    pattern_2d(cap_w(iw), pattern_offset - e, pattern_offset + length + e);
            }
}

// ------------------------------------------------------------- connectors

function key_bx() = key_len - 2.5;  // detent position from the joint

// Outline of the snap key: x along the track, y across the key's height.
module key_2d() {
    L = key_len;
    h = key_h;
    web = 3;                     // solid half-length in the middle
    sr = (h - 2 * key_prong) / 2;
    difference() {
        union() {
            hull() {
                square([2 * L - 2.4, h], center = true);
                square([2 * L - 0.4, h - 1.2], center = true);
            }
            for (sx = [-1, 1], sy = [-1, 1])
                translate([sx * key_bx(), sy * h / 2])
                    scale([1.2 / key_bump, 1]) circle(r = key_bump);
        }
        for (s = [0, 1]) mirror([s, 0]) hull() {
            translate([web + sr, 0]) circle(r = sr);
            translate([L + 1, 0]) square([eps, 2 * sr], center = true);
        }
    }
}

// The key in print orientation (flat).
module snap_key() {
    linear_extrude(key_t) key_2d();
}

// Negative, at the x = 0 end face, running into +X.
module key_pocket() {
    w = key_t + 2 * fit;
    h = key_h + 2 * fit;
    translate([-eps, -w / 2, -h / 2]) cube([key_len + 0.6, w, h]);
    translate([key_bx() - 1.6, -w / 2, -h / 2 - key_bump])
        cube([3.2, w, h + 2 * key_bump]);
}

module rod_pocket() {
    translate([-eps, 0, 0]) rotate([0, 90, 0])
        cylinder(d = rod_d + 2 * fit, h = rod_len + 0.6);
}

// Space a connector pocket needs across the key's height.
function conn_span() =
    connector == "key" ? key_h + 2 * fit + 2 * key_bump
    : connector == "rod" ? rod_d + 2 * fit : 0;

// Space it needs across the key's thickness.
function conn_width() =
    connector == "key" ? key_t + 2 * fit
    : connector == "rod" ? rod_d + 2 * fit : 0;

// pos: list of [y, z, tilt] in the profile; tilt rotates the key about X.
module conn_pockets(pos) {
    for (p = pos) translate([0, p[0], p[1]]) rotate([p[2], 0, 0]) {
        if (connector == "key") key_pocket();
        else if (connector == "rod") rod_pocket();
    }
}

// The loose connectors, placed across a joint at x = 0.
module place_connectors(pos) {
    for (p = pos) translate([0, p[0], p[1]]) rotate([p[2], 0, 0]) {
        if (connector == "key")
            rotate([90, 0, 0]) translate([0, 0, -key_t / 2]) snap_key();
        else if (connector == "rod")
            rotate([0, 90, 0]) cylinder(d = rod_d, h = 2 * rod_len, center = true);
    }
}

// ------------------------------------------------------------------ parts

// One track section from x = 0 to len. children(0) is the 2D base profile.
module track(len, pos) {
    difference() {
        sweep(len) children();
        conn_pockets(pos);
        translate([len, 0, 0]) mirror([1, 0, 0]) conn_pockets(pos);
    }
}

// Two sections joined at x = 0, with a mount at every junction.
// children: 0 = track section, 1 = diffuser in place, 2 = mount in place.
module assembly(pos) {
    for (x = [-length, 0]) translate([x, 0, 0]) {
        color("gainsboro") children(0);
        color("white", 0.6) children(1);
    }
    color("orange") place_connectors(pos);
    for (x = [-length, 0, length]) translate([x, 0, 0])
        color("steelblue") children(2);
}

// Cross-section of the assembly at distance x from the joint.
module section(pos, x) {
    module cut() {
        projection(cut = true) rotate([0, 0, -90]) rotate([0, -90, 0])
            translate([-x, 0, 0]) children();
    }
    color("gainsboro") cut() translate([-length, 0, 0]) children(0);
    color("khaki") cut() translate([-length, 0, 0]) children(1);
    color("orange") cut() place_connectors(pos);
    color("steelblue") cut() children(2);
}

// Everything that overlaps the track bodies in the assembly. Should be empty.
module clash(pos) {
    intersection() {
        union() for (x = [-length, 0]) translate([x, 0, 0]) children(0);
        union() {
            for (x = [-length, 0]) translate([x, 0, 0]) children(1);
            place_connectors(pos);
            children(2);
        }
    }
}
