#!/usr/bin/env python3
"""Clouva desktoptheme generator — rounded M3 surfaces with soft shadows, no hairlines.

Writes into a theme dir (default ~/.local/share/plasma/desktoptheme/Clouva):
  dialogs/background.svg          popups/tray/calendar/notifications  r=16 (= window)
  widgets/background.svg          desktop widgets                     r=24
  widgets/tooltip.svg             tooltips                            r=8
  widgets/listitem.svg            notif/tray rows  r = dialog R - dialog pad = 16-8 = 8
  Concentric rule (Apple): inner radius = outer radius - padding; controls = capsule (h/2).
  See ../RADIUS.md
  widgets/panel-background.svg    top bar = fully transparent (north/unprefixed), Clouva style
                                  shelf   = rounded pill (south/west/east) r=24 + shadow
  solid/... and translucent/...   same shapes (solid = opaque fill)
All fills use KSvg ColorScheme classes -> follow Material You light/dark automatically.
"""
import os, sys

THEME = os.path.expanduser(sys.argv[1] if len(sys.argv) > 1 else
                           "~/.local/share/plasma/desktoptheme/Clouva")
STYLE = ('<style type="text/css" id="current-color-scheme">'
         '.ColorScheme-Background{color:#eceaef;}.ColorScheme-Text{color:#1b1b1f;}'
         '.ColorScheme-Highlight{color:#565e77;}</style>')
BG = 'class="ColorScheme-Background" fill="currentColor"'


class Svg:
    def __init__(self):
        self.out, self.defs, self.gid = [], [], 0

    def add(self, s):
        self.out.append(s)

    def grad(self, kind, a, **kw):
        self.gid += 1
        gid = f"g{self.gid}"
        if kind == "v":   # transparent top -> a bottom
            self.defs.append(f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1">'
                             f'<stop offset="0" stop-color="#000" stop-opacity="0"/>'
                             f'<stop offset="1" stop-color="#000" stop-opacity="{a}"/></linearGradient>')
        elif kind == "h":
            self.defs.append(f'<linearGradient id="{gid}" x1="0" y1="0" x2="1" y2="0">'
                             f'<stop offset="0" stop-color="#000" stop-opacity="0"/>'
                             f'<stop offset="1" stop-color="#000" stop-opacity="{a}"/></linearGradient>')
        else:             # radial from (cx,cy) user space
            cx, cy, r = kw["cx"], kw["cy"], kw["r"]
            self.defs.append(f'<radialGradient id="{gid}" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="{r}">'
                             f'<stop offset="0" stop-color="#000" stop-opacity="{a}"/>'
                             f'<stop offset="0.45" stop-color="#000" stop-opacity="{a*0.45}"/>'
                             f'<stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>')
        return gid

    def write(self, path, w, h):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as f:
            f.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}">\n{STYLE}\n'
                    f'<defs>{"".join(self.defs)}</defs>\n' + "\n".join(self.out) + "\n</svg>\n")


def shade_rad(svg, cx, cy, R, S, A):
    """Radial shadow centred on a rounded-corner arc centre: A at the arc, 0 at R+S.
    Same profile as the straight shadow edges -> one continuous rounded shadow."""
    svg.gid += 1
    gid = f"g{svg.gid}"
    o = lambda t: f"{(R + t) / (R + S):.4f}"
    svg.defs.append(f'<radialGradient id="{gid}" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="{R + S}">'
                    f'<stop offset="{o(0)}" stop-color="#000" stop-opacity="{A}"/>'
                    f'<stop offset="{o(0.45 * S)}" stop-color="#000" stop-opacity="{A*0.35:.3f}"/>'
                    f'<stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>')
    return gid

def frame(svg, p, ox, oy, R, opacity, pad, T=4, sh=None):
    """Rounded 9-slice frame with prefix p ('' or 'south-'), top-left at ox,oy.
    sh=(S,A): paint the shadow into the transparent area outside each corner arc, so the
    window-rect corners continue the KWin shadow instead of leaving a square notch."""
    fo = f'fill-opacity="{opacity}"'
    x1, x2, y1, y2 = ox + R, ox + R + T, oy + R, oy + R + T

    def corner(name, cx, cy, sx, sy):
        ex, ey = cx + sx * R, cy + sy * R
        sweep = 1 if sx * sy > 0 else 0
        arc = f'<path d="M{cx},{cy} L{ex},{cy} A{R},{R} 0 0 {sweep} {cx},{ey} Z" {BG} {fo}/>'
        if sh:
            g = shade_rad(svg, cx, cy, R, sh[0], sh[1])
            rx, ry = min(cx, ex), min(cy, ey)
            svg.add(f'<g id="{p}{name}"><rect x="{rx}" y="{ry}" width="{R}" height="{R}" fill="url(#{g})"/>{arc}</g>')
        else:
            svg.add(arc.replace('<path ', f'<path id="{p}{name}" ', 1))
    corner("topleft", x1, y1, -1, -1)
    corner("topright", x2, y1, 1, -1)
    corner("bottomleft", x1, y2, -1, 1)
    corner("bottomright", x2, y2, 1, 1)
    svg.add(f'<rect id="{p}top" x="{x1}" y="{oy}" width="{T}" height="{R}" {BG} {fo}/>')
    svg.add(f'<rect id="{p}bottom" x="{x1}" y="{y2}" width="{T}" height="{R}" {BG} {fo}/>')
    svg.add(f'<rect id="{p}left" x="{ox}" y="{y1}" width="{R}" height="{T}" {BG} {fo}/>')
    svg.add(f'<rect id="{p}right" x="{x2}" y="{y1}" width="{R}" height="{T}" {BG} {fo}/>')
    svg.add(f'<rect id="{p}center" x="{x1}" y="{y1}" width="{T}" height="{T}" {BG} {fo}/>')
    hx = ox + 2 * R + T + 4
    t, b, l, r = pad
    svg.add(f'<rect id="{p}hint-top-margin" x="{hx}" y="{oy}" width="1" height="{t}" fill="none"/>')
    svg.add(f'<rect id="{p}hint-bottom-margin" x="{hx+2}" y="{oy}" width="1" height="{b}" fill="none"/>')
    svg.add(f'<rect id="{p}hint-left-margin" x="{hx+4}" y="{oy}" width="{l}" height="1" fill="none"/>')
    svg.add(f'<rect id="{p}hint-right-margin" x="{hx+4}" y="{oy+2}" width="{r}" height="1" fill="none"/>')
    return 2 * R + T + 4 + max(l, r) + 8


def shadow(svg, p, ox, oy, S, A, ext, R):
    """Rounded soft shadow, Breeze-style overlap: every tile is C = S + R thick but the
    hint margins (KWindowShadow padding) are only S, so tiles reach R under the window.
    Corner tiles are radials centred on the corner-arc centre -> shadow follows the curve
    and fills the transparent rounded corners. Edge tiles: 0 outside -> A at the window
    edge -> A underneath (hidden by the opaque surface)."""
    T = 4
    C = S + R
    k = S / C          # window edge position inside a tile, from the outside
    def lin(kind):
        svg.gid += 1
        gid = f"g{svg.gid}"
        x2, y2 = ("0", "1") if kind == "v" else ("1", "0")
        svg.defs.append(f'<linearGradient id="{gid}" x1="0" y1="0" x2="{x2}" y2="{y2}">'
                        f'<stop offset="0" stop-color="#000" stop-opacity="0"/>'
                        f'<stop offset="{k*0.55:.4f}" stop-color="#000" stop-opacity="{A*0.35:.3f}"/>'
                        f'<stop offset="{k:.4f}" stop-color="#000" stop-opacity="{A}"/>'
                        f'<stop offset="1" stop-color="#000" stop-opacity="{A}"/></linearGradient>')
        return gid
    a1, a2 = ox + C, ox + C + T
    b1, b2 = oy + C, oy + C + T
    gv, gh = lin("v"), lin("h")
    svg.add(f'<rect id="{p}top" x="{a1}" y="{oy}" width="{T}" height="{C}" fill="url(#{gv})"/>')
    svg.add(f'<rect id="{p}bottom" x="{a1}" y="{b2}" width="{T}" height="{C}" fill="url(#{gv})" '
            f'transform="rotate(180 {a1+T/2} {b2+C/2})"/>')
    svg.add(f'<rect id="{p}left" x="{ox}" y="{b1}" width="{C}" height="{T}" fill="url(#{gh})"/>')
    svg.add(f'<rect id="{p}right" x="{a2}" y="{b1}" width="{C}" height="{T}" fill="url(#{gh})" '
            f'transform="rotate(180 {a2+C/2} {b1+T/2})"/>')
    for name, x, y, cx, cy in (("topleft", ox, oy, a1, b1), ("topright", a2, oy, a2, b1),
                               ("bottomleft", ox, b2, a1, b2), ("bottomright", a2, b2, a2, b2)):
        svg.add(f'<rect id="{p}{name}" x="{x}" y="{y}" width="{C}" height="{C}" '
                f'fill="url(#{shade_rad(svg, cx, cy, R, S, A)})"/>')
    svg.add(f'<rect id="{p}center" x="{a1}" y="{b1}" width="{T}" height="{T}" fill="none"/>')
    hx = ox + 2 * C + T + 4
    for i, side in enumerate(("top", "bottom", "left", "right")):
        svg.add(f'<rect id="{p}hint-{side}-margin" x="{hx + i*3}" y="{oy}" width="{S}" height="{S}" fill="none"/>')

def surface(path, R, opacity, pad, S, A, ext):
    s = Svg()
    # sh: KWin 6 clips shadows to outside the window rect, so the transparent area outside
    # each rounded corner must carry the shadow itself (else square shadow notch)
    w = frame(s, "", 0, 0, R, opacity, pad, sh=None)
    shadow(s, "shadow-", 0, 2 * R + 12, S, A, ext, R)
    # mask-* = exact rounded shape for KWin blur/contrast, so no glass halo outside the surface
    my = 2 * R + 12 + 2 * (S + R) + 90
    frame(s, "mask-", 0, my, R, 1.0, pad)
    s.write(path, max(w, 2 * (S + R) + 60), my + 2 * R + 12)


def panel(path, scrim_op, shelf_op):
    scrim_op = 0  # Clouva: top bar has no background at all
    s = Svg()
    # top bar scrim: flat full-bleed, zero margins, no edge
    for pre, ox in (("", 0), ("north-", 40)):
        for r, row in enumerate([["topleft", "top", "topright"], ["left", "center", "right"],
                                 ["bottomleft", "bottom", "bottomright"]]):
            for c, n in enumerate(row):
                s.add(f'<rect id="{pre}{n}" x="{ox + c*6}" y="{r*6}" width="4" height="4" {BG} fill-opacity="{scrim_op}"/>')
        for i, side in enumerate(("top", "bottom", "left", "right")):
            v = 14 if side in ("left", "right") else 2
            s.add(f'<rect id="{pre}hint-{side}-margin" x="{ox + 20 + i*3}" y="0" width="{v}" height="{v}" fill="none"/>')
    # shelf pill + shadow for each non-top edge
    oy = 40
    for i, pre in enumerate(("south-", "west-", "east-")):
        ox = i * 140
        frame(s, pre, ox, oy, 26, shelf_op, (6, 6, 12, 12))
        shadow(s, pre + "shadow-", ox, oy + 70, 12, 0.18, None, 26)
    # also floating-* aliases used by the panel for floating margins (8px each side)
    for i, side in enumerate(("top", "bottom", "left", "right")):
        s.add(f'<rect id="floating-hint-{side}-margin" x="{320 + i*10}" y="0" width="8" height="8" fill="none"/>')
    s.write(path, 480, 220)


def tasks(path):
    """Task-manager indicators: running = small dot, focused = wider primary pill,
    hover = soft rounded tonal plate. Bottom edge carries the dot and is stretched
    (hint-stretch-borders) so it stays centred under the icon."""
    s = Svg()
    C, E = 12, 24          # corner size, edge length
    W = 2 * C + E
    HL = 'class="ColorScheme-Highlight" fill="currentColor"'
    TX = 'class="ColorScheme-Text" fill="currentColor"'
    states = {
        #           plate opacity, dot w, dot h, dot class, dot opacity
        "normal":    (0.0, 6, 3, TX, 0.55),
        "minimized": (0.0, 6, 3, TX, 0.30),
        "focus":     (0.10, 14, 3, HL, 1.0),
        "hover":     (0.08, 6, 3, TX, 0.55),
        "attention": (0.0, 10, 3, 'fill="#e8710a"', 1.0),
        "progress":  (0.0, 0, 0, TX, 0),
    }
    row = 0
    for name, (pop, dw, dh, dcls, dop) in states.items():
        for pre in ("", "south-", "north-", "west-", "east-"):
            p = f"{pre}{name}-"
            oy = row * (W + 6); row += 1
            ox = 0
            plate = (f'{TX} fill-opacity="{pop}"' if pop else 'fill="none"')
            # corners (quarter rounded plate)
            def corner(n, cx, cy, sx, sy):
                ex, ey = cx + sx * C, cy + sy * C
                sweep = 1 if sx * sy > 0 else 0
                s.add(f'<path id="{p}{n}" d="M{cx},{cy} L{ex},{cy} A{C},{C} 0 0 {sweep} {cx},{ey} Z" {plate}/>')
            corner("topleft", ox + C, oy + C, -1, -1)
            corner("topright", ox + C + E, oy + C, 1, -1)
            corner("bottomleft", ox + C, oy + C + E, -1, 1)
            corner("bottomright", ox + C + E, oy + C + E, 1, 1)
            s.add(f'<rect id="{p}top" x="{ox+C}" y="{oy}" width="{E}" height="{C}" {plate}/>')
            s.add(f'<rect id="{p}left" x="{ox}" y="{oy+C}" width="{C}" height="{E}" {plate}/>')
            s.add(f'<rect id="{p}right" x="{ox+C+E}" y="{oy+C}" width="{C}" height="{E}" {plate}/>')
            s.add(f'<rect id="{p}center" x="{ox+C}" y="{oy+C}" width="{E}" height="{E}" {plate}/>')
            # bottom edge with centred dot (at 3px from the bottom)
            bx, by = ox + C, oy + C + E
            dot = ""
            if dw:
                dot = (f'<rect x="{bx + (E - dw)/2}" y="{by + C - dh - 2}" width="{dw}" height="{dh}" '
                       f'rx="{dh/2}" {dcls} fill-opacity="{dop}"/>')
            s.add(f'<g id="{p}bottom"><rect x="{bx}" y="{by}" width="{E}" height="{C}" {plate}/>{dot}</g>')
            hx = W + 10
            s.add(f'<rect id="{p}hint-top-margin" x="{hx}" y="{oy}" width="1" height="3" fill="none"/>')
            s.add(f'<rect id="{p}hint-bottom-margin" x="{hx+2}" y="{oy}" width="1" height="5" fill="none"/>')
            s.add(f'<rect id="{p}hint-left-margin" x="{hx+4}" y="{oy}" width="4" height="1" fill="none"/>')
            s.add(f'<rect id="{p}hint-right-margin" x="{hx+4}" y="{oy+2}" width="4" height="1" fill="none"/>')
    s.add('<rect id="hint-stretch-borders" x="0" y="0" width="1" height="1" fill="none"/>')
    s.write(path, W + 30, row * (W + 6))


DIALOG = dict(R=16, pad=(8, 8, 8, 8), S=8, A=0.10, ext=(10, 22, 16, 16))
WIDGET = dict(R=24, pad=(14, 14, 14, 14), S=20, A=0.20, ext=(8, 20, 14, 14))
TOOLTIP = dict(R=8, pad=(8, 8, 10, 10), S=12, A=0.22, ext=(4, 12, 8, 8))

# opaque Material surfaces everywhere (user: no glass look)
for sub, op in (("", 1.0), ("translucent/", 1.0), ("solid/", 1.0)):
    surface(f"{THEME}/{sub}dialogs/background.svg", DIALOG["R"], op, DIALOG["pad"], DIALOG["S"], DIALOG["A"], DIALOG["ext"])
    surface(f"{THEME}/{sub}widgets/background.svg", WIDGET["R"], op, WIDGET["pad"], WIDGET["S"], WIDGET["A"], WIDGET["ext"])
    surface(f"{THEME}/{sub}widgets/tooltip.svg", TOOLTIP["R"], min(1, op + 0.04), TOOLTIP["pad"], TOOLTIP["S"], TOOLTIP["A"], TOOLTIP["ext"])
tasks(f"{THEME}/widgets/tasks.svg")
# no blue underline under expanded panel applets (Breeze tabbar active-tab fallback)
_tb = Svg()
for pre in ("", "north-", "south-", "west-", "east-"):
    for n in ("topleft", "top", "topright", "left", "center", "right", "bottomleft", "bottom", "bottomright"):
        _tb.add(f'<rect id="{pre}active-tab-{n}" x="0" y="0" width="4" height="4" fill="none"/>')
_tb.write(f"{THEME}/widgets/tabbar.svg", 8, 8)
panel(f"{THEME}/widgets/panel-background.svg", 0.80, 0.92)
panel(f"{THEME}/translucent/widgets/panel-background.svg", 0.72, 0.86)
panel(f"{THEME}/solid/widgets/panel-background.svg", 1.0, 1.0)
# PlasmoidHeading (popup/notification headers): flat, same surface, no tinted bar or edge
_ph = Svg()
for i, pre in enumerate(("header-", "footer-")):
    oy = i * 30
    for r, row in enumerate([["topleft", "top", "topright"], ["left", "center", "right"],
                             ["bottomleft", "bottom", "bottomright"]]):
        for c, n in enumerate(row):
            _ph.add(f'<rect id="{pre}{n}" x="{c*6}" y="{oy + r*6}" width="4" height="4" fill="none"/>')
for i, side in enumerate(("top", "bottom", "left", "right")):
    _ph.add(f'<rect id="hint-{side}-margin" x="{60 + i*10}" y="0" width="4" height="4" fill="none"/>')
_ph.add('<rect id="hint-stretch-borders" x="100" y="0" width="1" height="1" fill="none"/>')
_ph.write(f"{THEME}/widgets/plasmoidheading.svg", 110, 60)

# hairline separators, soft
_ln = Svg()
TXc = 'class="ColorScheme-Text" fill="currentColor"'
_ln.add(f'<rect id="horizontal-line" x="0" y="0" width="16" height="1" {TXc} fill-opacity="0.10"/>')
_ln.add(f'<rect id="vertical-line" x="20" y="0" width="1" height="16" {TXc} fill-opacity="0.10"/>')
_ln.write(f"{THEME}/widgets/line.svg", 24, 18)

# list items (notification history, tray lists): concentric r8 tonal plates
_li = Svg()
HLc = 'class="ColorScheme-Highlight" fill="currentColor"'
for i, (pre, cls, op) in enumerate((("normal-", TXc, 0.0), ("hover-", HLc, 0.12),
                                     ("pressed-", HLc, 0.20), ("section-", TXc, 0.05))):
    ox = i * 50
    R, T = DIALOG["R"] - DIALOG["pad"][0], 4   # concentric: 16 - 8 = 8
    def q(n, cx, cy, sx, sy):
        ex, ey = cx + sx * R, cy + sy * R
        sw = 1 if sx * sy > 0 else 0
        _li.add(f'<path id="{pre}{n}" d="M{cx},{cy} L{ex},{cy} A{R},{R} 0 0 {sw} {cx},{ey} Z" {cls} fill-opacity="{op}"/>')
    q("topleft", ox + R, R, -1, -1); q("topright", ox + R + T, R, 1, -1)
    q("bottomleft", ox + R, R + T, -1, 1); q("bottomright", ox + R + T, R + T, 1, 1)
    _li.add(f'<rect id="{pre}top" x="{ox+R}" y="0" width="{T}" height="{R}" {cls} fill-opacity="{op}"/>')
    _li.add(f'<rect id="{pre}bottom" x="{ox+R}" y="{R+T}" width="{T}" height="{R}" {cls} fill-opacity="{op}"/>')
    _li.add(f'<rect id="{pre}left" x="{ox}" y="{R}" width="{R}" height="{T}" {cls} fill-opacity="{op}"/>')
    _li.add(f'<rect id="{pre}right" x="{ox+R+T}" y="{R}" width="{R}" height="{T}" {cls} fill-opacity="{op}"/>')
    _li.add(f'<rect id="{pre}center" x="{ox+R}" y="{R}" width="{T}" height="{T}" {cls} fill-opacity="{op}"/>')
    for j, side in enumerate(("top", "bottom", "left", "right")):
        v = 8 if side in ("left", "right") else 6
        _li.add(f'<rect id="{pre}hint-{side}-margin" x="{ox + j*3}" y="40" width="{v}" height="{v}" fill="none"/>')
_li.add(f'<rect id="separator" x="0" y="60" width="16" height="1" {TXc} fill-opacity="0.08"/>')
_li.write(f"{THEME}/widgets/listitem.svg", 210, 70)
print("written to", THEME)
