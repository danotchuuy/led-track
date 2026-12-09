// Patterns for the diffuser's outer face.
//
// A pattern is drawn in run coordinates: u is the distance from the start of
// the whole run, v is across the diffuser (|v| <= w/2). Each section cuts its
// own window out of that one drawing, so the pattern carries on across every
// joint whatever the section lengths are.
//
// Uses: pattern, pattern_pitch, pattern_fill (set in the type file).

// The pattern over u0..u1 for a diffuser of width w. May overshoot the
// window; the caller clips it.
module pattern_2d(w, u0, u1) {
    p = pattern_pitch;
    f = pattern_fill;
    k0 = floor((u0 - w) / p) - 1;
    k1 = ceil((u1 + w) / p) + 1;

    if (pattern == "stripes") {
        // diagonal bars at 45 degrees
        for (k = [k0:k1]) translate([k * p, 0])
            polygon([[-w / 2, -w / 2], [-w / 2 + p * f, -w / 2],
                     [w / 2 + p * f, w / 2], [w / 2, w / 2]]);
    } else if (pattern == "chevron") {
        for (k = [k0:k1]) translate([k * p, 0])
            polygon([[0, -w / 2], [p * f, -w / 2], [p * f + w / 2, 0],
                     [p * f, w / 2], [0, w / 2], [w / 2, 0]]);
    } else if (pattern == "diamonds") {
        s = min(1, sqrt(2 * f));
        for (k = [k0:k1]) translate([k * p, 0])
            polygon([[-p / 2 * s, 0], [0, w / 2 * s], [p / 2 * s, 0], [0, -w / 2 * s]]);
    } else if (pattern == "dots") {
        dv = p * sqrt(3) / 2;
        r = min(0.48 * p, p * sqrt(f * sqrt(3) / (2 * PI)));
        nj = ceil(w / 2 / dv) + 1;
        for (k = [k0:k1], j = [-nj:nj])
            translate([k * p + (abs(j) % 2) * p / 2, j * dv]) circle(r = r);
    } else if (pattern == "hex") {
        // honeycomb walls
        R = p / 3;
        dv = sqrt(3) * R;
        i0 = floor(u0 / (1.5 * R)) - 2;
        i1 = ceil(u1 / (1.5 * R)) + 2;
        nj = ceil(w / 2 / dv) + 1;
        difference() {
            translate([u0 - 1, -w / 2 - 1]) square([u1 - u0 + 2, w + 2]);
            for (i = [i0:i1], j = [-nj:nj])
                translate([1.5 * R * i, dv * (j + (abs(i) % 2) / 2)])
                    circle(r = R * sqrt(1 - f), $fn = 6);
        }
    } else if (pattern == "waves") {
        t = w * f;
        A = (w - t) / 2 * 0.9;
        n = 32;
        us = [for (i = [k0 * n:k1 * n]) i * p / n];
        polygon(concat(
            [for (u = us) [u, A * sin(360 * u / p) + t / 2]],
            [for (i = [len(us) - 1:-1:0]) [us[i], A * sin(360 * us[i] / p) - t / 2]]));
    } else {
        assert(pattern == "none", str("unknown pattern: ", pattern));
    }
}
