// Corner track: sits in an inside corner and lights out at 45 degrees.
//
// Drawn with the corner pointing down: the two walls are the lines
// y = |x| - corner_gap, and the track's back flat is at y = 0. The space
// between the flat and the corner holds the mount.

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
// Extra width between the locating ribs so the strip drops in
strip_clear = 0.6;
// Strip to diffuser
depth = 10;

/* [Body] */
// Thickness of the two legs that lie on the walls
leg = 5;
// Wall corner to the track's back flat
corner_gap = 14;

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

s2 = sqrt(2);
h0 = corner_gap;
inner_w = strip_w + strip_clear;
fw = 2 * h0 - 2 * (leg * s2 - floor_t());  // floor width inside
vs = leg_len + 0.5;                        // straight face the diffuser legs run down
yd = floor_t() + depth;                    // underside of the diffuser
H = yd + diff_t;
xv = fw / 2 + depth - vs;
xt = xv + ledge + 1.6;
xtip = (H + xt + h0) / 2;                  // where each leg ends on its wall

// One connector in the middle of each leg, lying along it.
xk = (h0 + xtip) / 2;
conn_pos = [for (s = [-1, 1]) [s * xk, xk - h0 + leg / s2, -s * 45]];

assert(fw >= inner_w, "strip does not fit: raise corner_gap or lower leg");
assert(depth >= vs + 1, "depth is too small for the diffuser legs");
assert((xtip - h0) * s2 >= conn_span() + 2,
       "legs are too short for this connector: raise depth");
assert(leg - conn_width() >= 1.6, "leg is too thin for this connector: raise leg");
assert(2 * h0 - mount_w - 2 * lip_o >= 3,
       "corner_gap is too small for the mount channel");

module profile() {
    difference() {
        polygon([[-h0, 0], [h0, 0], [xtip, xtip - h0], [xt, H],
                 [-xt, H], [-xtip, xtip - h0]]);
        polygon([[-fw / 2, floor_t()], [fw / 2, floor_t()], [xv, yd - vs],
                 [xv, H + 1], [-xv, H + 1], [-xv, yd - vs]]);
        translate([0, yd]) diffuser_seat_2d(2 * xv);
        mount_channel_2d();
    }
    // ribs that centre the strip on the wide floor
    if (fw >= inner_w + 2.4)
        for (s = [0, 1]) mirror([s, 0])
            translate([inner_w / 2, floor_t() - eps]) square([0.8, 0.6]);
}

// --------------------------------------------------------------- mount

tb = 2.8;                   // cradle thickness under the screws
tb_thin = 1.6;              // and around the prongs, so they can flex
xr = mount_w / 2 + 1.2;     // where the thick part starts
xs = (xr + h0 - 0.3) / 2;   // screw position along each wall

module band(t) {
    X = h0 + 5;
    polygon([[0, -h0], [X, X - h0], [X, X - h0 + t * s2], [0, -h0 + t * s2],
             [-X, X - h0 + t * s2], [-X, X - h0]]);
}

module cradle_2d() {
    x1 = mount_w / 2 - fit;
    x0 = x1 - 1.1;
    yh = lip_t + 0.15;
    hk = 0.5;
    intersection() {
        union() {
            band(tb_thin);
            difference() {
                band(tb);
                square([2 * xr, 100], center = true);
            }
        }
        // stay clear of the track's back flat, and of the corner itself
        translate([-50, -h0 + 0.8]) square([100, h0 - 0.8 - 0.3]);
    }
    // prongs that hook inside the mount channel
    for (s = [0, 1]) mirror([s, 0])
        polygon([[x0, x0 - h0 + 0.5], [x1, x1 - h0 + 0.5], [x1, yh],
                 [x1 + hk, yh], [x1 + hk, yh + 0.4], [x1 - 0.2, yh + 1.1],
                 [x0, yh + 1.1]]);
}

// As installed, centred on the joint at x = 0. One screw into each wall;
// the bores for the screwdriver notch the prongs in the middle.
module mount() {
    difference() {
        translate([-plate_len / 2, 0, 0]) sweep(plate_len) cradle_2d();
        for (s = [-1, 1])
            translate([0, s * (xs - tb / s2), xs - h0 + tb / s2])
                rotate([s * 45, 0, 0]) csk();
    }
}

// ---------------------------------------------------------------- parts

module body() { track(length, conn_pos) profile(); }
module diffuser() {
    diffuser_body(2 * xv, yd);
    color("dimgray") pattern_inlay(2 * xv, yd);
}
// outer face down
module flip() { translate([0, 0, H]) rotate([180, 0, 0]) children(); }

if (part == "assembly") assembly(conn_pos) { body(); diffuser(); mount(); }
if (part == "section") section(conn_pos, -8) { body(); diffuser(); mount(); }
if (part == "clash") clash(conn_pos) { body(); diffuser(); mount(); }
// lying on one leg, so nothing overhangs past 45 degrees
if (part == "track") translate([0, 0, h0 / s2]) rotate([-45, 0, 0]) body();
if (part == "diffuser") flip() diffuser_body(2 * xv, yd);
if (part == "pattern") flip() pattern_inlay(2 * xv, yd);
if (part == "key") snap_key();
// standing on end, so the prongs flex along the layers
if (part == "mount") translate([0, 0, plate_len / 2]) rotate([0, -90, 0]) mount();
