.pragma library

// Haste 2 style mouse shell, laid out on a 12 x 18 grid (top center at 6,1,
// bottom center at 6,17). Each builder scales the grid by `u`, shifts it by
// (ox, oy), and returns a PathSvg string, so callers can draw it at any
// pixel size without scaling the Shape item itself.

function point(x, y, u, ox, oy) {
  return (ox + x * u).toFixed(3) + " " + (oy + y * u).toFixed(3)
}

// The whole outline, clockwise from the top center.
function body(u, ox, oy) {
  var p = function (x, y) { return point(x, y, u, ox, oy) }
  return "M" + p(6, 1) +
    "C" + p(9.1, 1) + " " + p(10.7, 3.3) + " " + p(10.9, 6.6) +
    "L" + p(11, 11.6) +
    "C" + p(11, 15) + " " + p(8.9, 17) + " " + p(6, 17) +
    "C" + p(3.1, 17) + " " + p(1, 15) + " " + p(1, 11.6) +
    "L" + p(1.1, 6.6) +
    "C" + p(1.3, 3.3) + " " + p(2.9, 1) + " " + p(6, 1) + "Z"
}

// One side of the outline, from the bottom center up to the top center. Two
// of these trimmed to the same fraction make a level that rises evenly up
// both sides.
function half(mirrored, u, ox, oy) {
  var p = function (x, y) { return point(mirrored ? 12 - x : x, y, u, ox, oy) }
  return "M" + p(6, 17) +
    "C" + p(3.1, 17) + " " + p(1, 15) + " " + p(1, 11.6) +
    "L" + p(1.1, 6.6) +
    "C" + p(1.3, 3.3) + " " + p(2.9, 1) + " " + p(6, 1)
}

// Scroll-wheel slot as a rounded rect, for cutting out of a solid body with
// ShapePath.OddEvenFill.
function slot(u, ox, oy) {
  var p = function (x, y) { return point(x, y, u, ox, oy) }
  var r = (1.2 * u).toFixed(3)
  return "M" + p(4.8, 4.3) +
    "A" + r + " " + r + " 0 0 1 " + p(7.2, 4.3) +
    "L" + p(7.2, 5.9) +
    "A" + r + " " + r + " 0 0 1 " + p(4.8, 5.9) + "Z"
}
