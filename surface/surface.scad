// Surface track: a U channel that sits flat on a wall, ceiling or shelf.

include <../lib/track.scad>

/* [Part] */
// What to render. Single parts come out in print orientation.
part = "assembly"; // [assembly, track, diffuser, pattern, key, mount, section, clash]
// Length of this section
length = 200;
// How sections join end to end
connector = "key"; // [key, rod, none]

/* [LED strip] */
// Strip width (WS2814 is usually 12, some are 10)
strip_w = 12;
// Extra channel width so the strip drops in
strip_clear = 0.6;
// Strip to diffuser. Close to the LED pitch hides hot spots.
depth = 14;

/* [Body] */
// Side wall thickness
wall = 4;

/* [Diffuser pattern] */
// Pattern let into the diffuser's outer face, as a second part
pattern = "none"; // [none, stripes, chevron, diamonds, dots, hex, waves]
// Repeat distance along the run
pattern_pitch = 16;
// Roughly how much of the face the pattern covers, 0 to 1
pattern_fill = 0.4;
// How deep the pattern goes (diff_t = right through)
pattern_depth = 0.4;
// Distance from the start of the run to the start of this section
pattern_offset = 0;
// Plain border along each edge
pattern_margin = 0.6;

/* [Hardware and fit] */
// Rod diameter (1.75 = a filament offcut)
rod_d = 1.75;
// Mount screw shank clearance
screw_d = 3.6;
// Mount screw head diameter (countersunk)
head_d = 7.2;
// Clearance per side on every mating face
fit = 0.15;

inner_w = strip_w + strip_clear;
outer_w = inner_w + 2 * wall;
yd = floor_t() + depth;     // underside of the diffuser
H = yd + diff_t;

// Connectors sit in the side walls, between the floor and the snap groove.
conn_lo = floor_t() + 0.8;
conn_hi = yd - (leg_len - 0.8) - snap_r - 0.7;
conn_pos = [for (s = [-1, 1]) [s * (inner_w + wall) / 2, (conn_lo + conn_hi) / 2, 0]];

assert(conn_hi - conn_lo >= conn_span(),
       "depth is too small for this connector: raise depth or use connector=\"none\"");
assert(wall - conn_width() >= 1.6,
       "wall is too thin for this connector: raise wall");
assert(outer_w - mount_w - 2 * lip_o >= 3,
       "track is too narrow for the mount channel: raise wall or lower mount_w");

module profile() {
    difference() {
        translate([-outer_w / 2, 0]) square([outer_w, H]);
        translate([-inner_w / 2, floor_t()]) square([inner_w, H]);
        translate([0, yd]) diffuser_seat_2d(inner_w);
        mount_channel_2d();
    }
}

module body() { track(length, conn_pos) profile(); }
module diffuser() {
    diffuser_body(inner_w, yd);
    color("dimgray") pattern_inlay(inner_w, yd);
}
// outer face down
module flip() { translate([0, 0, H]) rotate([180, 0, 0]) children(); }

if (part == "assembly") assembly(conn_pos) { body(); diffuser(); mount_plate(); }
if (part == "section") section(conn_pos, -8) { body(); diffuser(); mount_plate(); }
if (part == "clash") clash(conn_pos) { body(); diffuser(); mount_plate(); }
if (part == "track") body();
if (part == "diffuser") flip() diffuser_body(inner_w, yd);
if (part == "pattern") flip() pattern_inlay(inner_w, yd);
if (part == "key") snap_key();
if (part == "mount") translate([0, 0, plate_t]) rotate([180, 0, 0]) mount_plate();
