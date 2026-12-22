.pragma library
// Outlines as corners [x, y, size], clockwise. A sized corner is a cut, or an arc
// of that reach when `round`; `soft` is the reach a plain corner takes then.
function trace(corners, round, soft) {
    const n = corners.length;
    let d = "";
    for (let i = 0; i < n; ++i) {
        const [x, y, own] = corners[i], from = corners[(i + n - 1) % n], to = corners[(i + 1) % n];
        const ax = from[0] - x, ay = from[1] - y, bx = to[0] - x, by = to[1] - y;
        const al = Math.hypot(ax, ay) || 1, bl = Math.hypot(bx, by) || 1;
        const reach = Math.min(own || (round ? soft : 0), al / 2, bl / 2);
        const head = i === 0 ? "M" : "L";
        if (reach <= 0) {
            d += head + x + " " + y;
            continue;
        }
        const ex = x + bx / bl * reach, ey = y + by / bl * reach;
        d += head + (x + ax / al * reach) + " " + (y + ay / al * reach);
        if (round) {
            const half = Math.acos(Math.max(-1, Math.min(1, (ax * bx + ay * by) / (al * bl)))) / 2;
            const r = reach * Math.tan(half);
            d += "A" + r + " " + r + " 0 0 " + (ay * bx - ax * by > 0 ? 1 : 0) + " " + ex + " " + ey;
        } else
            d += "L" + ex + " " + ey;
    }
    return d + "Z";
}
