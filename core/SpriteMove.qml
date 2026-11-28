import QtQuick

// One animation in a sprite switch (SpriteSwitch): running in, firing a web,
// swinging, flying with a jetpack... A mode lists its moves in order; each
// says when it ends and what the figure looks like meanwhile, so a new
// animation is a new file and no other move changes.
//
// `c` (the moment's context, from SpriteSwitch):
//   w, h        the screen
//   dir         1 = going right (the next workspace), -1 = left
//   quick       a quick press: the switch is already out, no windup
//   ground      y of the figure's feet on the ground
//   anchorY     y where a line from the figure sticks to the seam
//   seam(t)     x of the incoming workspace's edge at time t
//   carry       null, or a function giving the window going along with the
//               switch: { x, y, w, h, old } (see SpriteSwitch.carryRect)
//   tSlide      when Hyprland's slide starts; slide = its length (ms)
//   t0          when this move started; start = the pose then (null at the
//               very start of a fresh switch)
//   scale       screen px per sprite px
//   roles, rotate, tip, tipEnd: the figure's frames.json (roles null when
//               no figure is built: draw nothing, but keep the timing)
//   metric(n)   { w, h, hx, hy } of frame n in sprite px (hx, hy: the raised
//               hand); a stand-in when no figure is built
// All times are ms from the start of the switch, already scaled by Motion
// speed.
//
// A pose: { role (frame name, "" = none), by ("hand": x, y is the raised
// hand; "feet": the bottom centre; "top": the frame's topmost visible pixel,
// the end of a hanging figure's web), x, y, angle (radians), alpha,
// lines ([{ from, to, alpha }]: webs or trails, drawn with the figure's web
// tile), splats ([{ name, x, y, angle?, alpha? }]: frames drawn at a point,
// e.g. a web's splat), word ({ text, x, y, t: 0..1 } or null), sound
// ({ name, at, cooldownMs }: played once per `at`, see Sounds) }. Drawn by
// SpriteLayer.
QtObject {
    // The windup ends with this move: the switch is dispatched then.
    property bool fires: false
    // How long it lasts, when end() isn't overridden.
    property real duration: 0

    function end(c: var): real {
        return c.t0 + duration;
    }

    function pose(c: var, t: real): var {
        return c.start;
    }
}
