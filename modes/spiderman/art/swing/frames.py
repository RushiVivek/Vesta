# Your own right arm, seen from behind it as you shoot: inner wrist and palm
# face you, index and pinky point at the target, middle and ring folded onto
# the palm, web-shooter on the inner wrist. Drawn pointing up; the shell
# turns it toward the hook. Two layers so the hand can tip at the wrist.
# Qt's SVG renderer can't do patterns or filters, so it's rendered to PNG
# with rsvg-convert. Run: uv run frames.py (writes next to itself).
# This is placeholder art: to replace the hand, change these drawings and
# set the nozzle in SwingArm.qml.
import os
import subprocess

os.chdir(os.path.dirname(os.path.abspath(__file__)))

W, H = 120, 200
K = 5.0  # PNG scale (2x the 2.5 the shell draws at)

DEFS = '''<defs>
<linearGradient id="red" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#e8303f"/><stop offset="1" stop-color="#b3162a"/></linearGradient>
<linearGradient id="blue" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2a4fb8"/><stop offset="1" stop-color="#132a6e"/></linearGradient>
<linearGradient id="steel" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#4b525a"/><stop offset=".25" stop-color="#c9d0d6"/><stop offset=".45" stop-color="#f6f8fa"/><stop offset=".75" stop-color="#8b949c"/><stop offset="1" stop-color="#3e444b"/></linearGradient>
<!-- Round things (fingers, forearm) are lit across their width. -->
<linearGradient id="cyl" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#000" stop-opacity=".45"/><stop offset=".3" stop-color="#fff" stop-opacity=".2"/><stop offset=".5" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".5"/></linearGradient>
<!-- Folded fingers: light on the knuckle, dark where they press the palm. -->
<linearGradient id="foldShade" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".25"/><stop offset=".45" stop-color="#000" stop-opacity=".1"/><stop offset="1" stop-color="#000" stop-opacity=".45"/></linearGradient>
<!-- The palm: the thumb's base bulges, the middle dips. -->
<radialGradient id="palmShade" cx=".5" cy=".55" r=".6"><stop offset="0" stop-color="#000" stop-opacity=".22"/><stop offset=".7" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".35"/></radialGradient>
<radialGradient id="thenar" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#fff" stop-opacity=".22"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
<pattern id="hex" width="2.4" height="2.08" patternUnits="userSpaceOnUse">
  <path d="M0 1.04L.6 0H1.8L2.4 1.04L1.8 2.08H.6Z" fill="none" stroke="#000" stroke-opacity=".3" stroke-width=".2"/>
</pattern>
<filter id="grain" x="0" y="0" width="1" height="1">
  <feTurbulence type="fractalNoise" baseFrequency="2.2" numOctaves="2" seed="7" result="n"/>
  <feColorMatrix in="n" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 .45 0" result="a"/>
  <feComposite in="a" in2="SourceAlpha" operator="in" result="g"/>
  <feMerge><feMergeNode in="SourceGraphic"/><feMergeNode in="g"/></feMerge>
</filter>
</defs>'''

OUT = 'stroke="#1a0205" stroke-width=".9" stroke-linejoin="round"'

def part(d, fill="url(#red)", shade="url(#cyl)"):
    return (f'<path fill="{fill}" {OUT} d="{d}"/>'
            f'<path fill="url(#hex)" d="{d}"/>'
            f'<path fill="{shade}" d="{d}"/>')

def raised(d, w=.6):
    return (f'<path fill="none" stroke="#0d0103" stroke-width="{w}" stroke-linecap="round" d="{d}"/>'
            f'<path fill="none" stroke="#ff9aa4" stroke-opacity=".5" stroke-width="{w * .45}" stroke-linecap="round" transform="translate(-.2 -.3)" d="{d}"/>')

def crease(d, w=.5, o=.55):
    return f'<path fill="none" stroke="#3b0009" stroke-opacity="{o}" stroke-width="{w}" stroke-linecap="round" d="{d}"/>'

# --- hand (palm and fingers) ---
PALM = "M37 130C33 114 32 96 34 79C35 72 40 68 46 68L74 66C80 66 86 70 86 78C88 92 90 104 86 116C84 124 82 128 80 132L40 132Z"
PINKY = "M35.5 80C33 66 31 53 31 43C31 37.5 39.5 37 40.3 42.5C41.3 52 43 64 45.5 76Z"
INDEX = "M67 70C68 52 68.8 34 69.4 21C69.7 14.5 78.6 14.5 78.8 21C79 34 79.3 52 80.2 70Z"
THUMB = "M79 113C87 107 95 99 103 88.5C106 84.5 112.5 88 110 92.5C103 103 95.5 113 87 123Z"
RING = "M44.8 71C44.8 80 45.6 88 46.6 94.5C47.2 99 54 99 54.6 94.5C55.3 88 55.4 80 55.3 70Z"
MIDDLE = "M55.5 69.5C55.6 79 56.2 89 57 96.5C57.5 101 65.3 101 65.8 96.5C66.6 89 67 79 67 68Z"

PALM_WEB = ("M60 104L38 82M60 104L48 70M60 104L72 68M60 104L85 80M60 104L88 106M60 104L82 128M60 104L40 128M60 104L35 104"
            "M51 96Q60 92 69 96Q71 104 69 112Q60 116 51 112Q49 104 51 96"
            "M43 88Q60 80 77 87Q82 104 77 120Q60 126 43 120Q38 104 43 88")
FINGER_WEB = ("M73.8 22L74 70M70 32L78.6 32M69.6 46L79 46M69 58L79.6 58"
              "M36 42L42 74M32 54L41 52M33.5 65L43 63"
              "M104 90L84 117M98 95L104 101M91 103L97 109"
              "M50 72L50.6 96M45.5 84L55 84M61 70L61.4 98M56 84L66.6 84")
PALM_LINES = ("M38 91Q55 84 73 89"          # heart line
              "M40 100Q58 97 79 104"        # head line
              "M77 80Q69 100 75 127")       # life line round the thumb's base
JOINTS = ("M69.5 51Q74 52.5 78.8 51M69.2 35Q74 36.5 78.7 35"   # index
          "M32.4 60Q37 60.5 41.4 59M31.6 50Q35.5 50.5 40 49"    # pinky
          "M89 111Q93 113 95 116")                               # thumb

hand = (part(PALM, shade="url(#palmShade)")
        + '<ellipse cx="78" cy="108" rx="10" ry="15" fill="url(#thenar)"/>'
        + part(PINKY) + part(INDEX) + part(THUMB)
        + crease(PALM_LINES, .7, .5)
        + raised(PALM_WEB)
        + part(RING, shade="url(#foldShade)") + part(MIDDLE, shade="url(#foldShade)")
        + crease(JOINTS)
        + raised(FINGER_WEB, .5)
        # Pads where the folded fingertips press the palm, and a sheen on the
        # straight fingers.
        + '<path d="M47.5 95.5Q50.6 98 53.8 95.5M57.8 97.5Q61.4 100 65 97.5" fill="none" stroke="#2a0006" stroke-opacity=".7" stroke-width=".7"/>'
        + '<path d="M71.6 22Q71 45 71.4 66M33.6 44Q35 60 38 76M96 95Q101 90 106 87" fill="none" stroke="#fff" stroke-opacity=".3" stroke-width=".9" stroke-linecap="round"/>')

# --- forearm, cuff and shooter ---
GLOVE = "M36.5 122C36.2 140 35.6 152 35 165L85 165C84.4 152 83.8 140 83.5 122Z"
SLEEVE = "M35 165C34 180 33 192 32 202L88 202C87 192 86 180 85 165Z"
GLOVE_WEB = "M60 122L60 165M36 150L84 150M38 136Q60 132 82 136M36 160Q60 156 84 160"
# Shooter on the inner wrist, nozzle pointing along the hand at (60, 121).
SHOOTER = ('<g stroke="#15191d" stroke-width=".7">'
           '<rect x="36" y="131" width="48" height="4.5" rx="1.5" fill="#2b3036"/>'
           '<rect x="36" y="141" width="48" height="4.5" rx="1.5" fill="#2b3036"/>'
           '<rect x="45" y="127" width="30" height="21" rx="5" fill="url(#steel)"/>'
           '<rect x="54.5" y="120.5" width="11" height="9" rx="2.5" fill="url(#steel)"/>'
           '</g>'
           '<path d="M50 129V146M70 129V146" stroke="#000" stroke-opacity=".25" stroke-width=".6"/>'
           '<path d="M53 128.5V146.5" stroke="#fff" stroke-opacity=".75" stroke-width=".9" stroke-linecap="round"/>'
           '<circle cx="60" cy="137.5" r="3.2" fill="#22272c" stroke="#8d969e" stroke-width=".6"/>'
           '<circle cx="60" cy="137.5" r="1.2" fill="#c4202f"/>'
           '<ellipse cx="60" cy="121.6" rx="3.2" ry="1.6" fill="#0b0b0b" stroke="#6b737b" stroke-width=".5"/>')
TENDONS = '<path d="M50 150Q51 158 50 165M70 150Q69 158 70 165" fill="none" stroke="#000" stroke-opacity=".18" stroke-width="1.4"/>'

arm = part(SLEEVE, "url(#blue)") + part(GLOVE) + raised(GLOVE_WEB) + TENDONS

def svg(body, after=""):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">{DEFS}'
            f'<g filter="url(#grain)">{body}</g>{after}</svg>\n')

for name, text in {"hand": svg(hand), "arm": svg(arm, SHOOTER)}.items():
    open(name + ".svg", "w").write(text)
    subprocess.run(["rsvg-convert", "-w", str(int(W * K)), "-h", str(int(H * K)), name + ".svg", "-o", name + ".png"], check=True)
    print(name + ".png")
