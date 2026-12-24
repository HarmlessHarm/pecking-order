"""Pecking Order icon: a bird made of two windows, centred on its visual weight.
`logo` has the ring (store page); `game` is bolder, without ring, for the addon list.
Run: python3 generate_icon.py  (writes the two SVGs beside it)"""
import os
OUT = os.path.dirname(os.path.abspath(__file__))
L, D = "#F4B942", "#A9651D"
FRONT = "M72 88H184A14 14 0 0 1 198 102V198A14 14 0 0 1 184 212H72A14 14 0 0 1 58 198V102A14 14 0 0 1 72 88Z"
SHADE = "M198 116V198A14 14 0 0 1 184 212H72C150 206 188 176 198 116Z"
COMB = "M-32 8C-42 -22 -22 -34 -12 -18C-10 -46 14 -46 14 -18C26 -34 42 -18 32 8Z"
COMB_SHADE = "M1 8V-39C10 -38 14 -30 14 -18C26 -34 42 -18 32 8Z"

def bird(gap, bar, eye, comb, beak_w, beak_h):
    """gap: space between parts, bar: space under the title bar, eye: radius, comb: scale."""
    def hole(d, extra=""):
        return f'<path d="{d}" {extra} fill="#000" stroke="#000" stroke-width="{2*gap}" stroke-linejoin="round"/>'
    def mask(name, holes):
        return (f'<mask id="{name}" maskUnits="userSpaceOnUse" x="-50" y="-50" width="400" height="400">'
                f'<rect x="-50" y="-50" width="400" height="400" fill="#fff"/>{holes}</mask>')
    at = f'transform="translate(140 84) scale({comb})"'
    comb_hole = f'<path d="{COMB}" {at} fill="#000" stroke="#000" stroke-width="{2*gap/comb:.1f}" stroke-linejoin="round"/>'
    x, y = 190, 156
    return (mask("back", hole(FRONT) + comb_hole) + mask("extras", hole(FRONT))
            + mask("face", f'<rect x="40" y="{116-bar/2}" width="180" height="{bar}" fill="#000"/><circle cx="160" cy="150" r="{eye}" fill="#000"/>')
            + f'<rect x="32" y="58" width="140" height="124" rx="14" fill="{D}" mask="url(#back)"/>'
            + f'<g mask="url(#extras)"><g {at}><path d="{COMB}" fill="{L}"/><path d="{COMB_SHADE}" fill="{D}"/></g>'
            + f'<path d="M{x} {y-beak_h/2}L{x+beak_w} {y}H{x}Z" fill="{L}"/><path d="M{x} {y+beak_h/2}L{x+beak_w} {y}H{x}Z" fill="{D}"/></g>'
            + f'<g mask="url(#face)"><path d="{FRONT}" fill="{L}"/><path d="{SHADE}" fill="{D}"/></g>')

def svg(inner, centre, scale, ring):
    r, k = 111, 111 * .70711
    circle = (f'<path d="M{128-k:.1f} {128+k:.1f}A{r} {r} 0 0 1 {128+k:.1f} {128-k:.1f}" fill="none" stroke="{L}" stroke-width="7"/>'
              f'<path d="M{128+k:.1f} {128-k:.1f}A{r} {r} 0 0 1 {128-k:.1f} {128+k:.1f}" fill="none" stroke="{D}" stroke-width="7"/>') if ring else ""
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256">'
            '<radialGradient id="navy" cx=".4" cy=".35" r=".8"><stop offset="0" stop-color="#1B3050"/><stop offset="1" stop-color="#0A1422"/></radialGradient>'
            f'<rect width="256" height="256" fill="url(#navy)"/>{circle}'
            f'<g transform="translate(128 128) scale({scale}) translate({-centre[0]} {-centre[1]})">{inner}</g></svg>')

for name, image in (("logo", svg(bird(9, 8, 11, 1.1, 48, 52), (122, 135), .80, True)),
                    ("game", svg(bird(12, 13, 15, 1.2, 52, 66), (126, 136), .92, False))):
    with open(f"{OUT}/{name}.svg", "w") as f: f.write(image)
