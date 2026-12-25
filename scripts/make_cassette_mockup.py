#!/usr/bin/env python3
"""Draw what the remix would look like as a boxed C64 cassette game. A mock-up only: there's no tape version.

  python3 scripts/make_cassette_mockup.py

Writes cassette-inlay.png (the whole card, flat) and cassette-boxed.png (the case and the tape) to
docs/mockups/. The layout follows the inlays of my own 1985 C16 games: back flap, spine, cover, then
instructions. Needs Google Chrome to render the pages; the standard library does the rest. The card is in
tenths of a millimetre.
"""
import base64
import os
import subprocess
import tempfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
OUT = os.path.join(ROOT, 'docs', 'mockups')
CHROME = os.environ.get('CHROME', '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome')
YELLOW, CYAN, INK, BLUE = '#ffe81f', '#5ff0d8', '#15132b', '#3a37a6'

# --- the lettering: strokes on a 55x80 cell -------------------------------------------------------
LETTERS = {
    'L': (55, 'M0 0V80H55'), 'I': (0, 'M0 0V80'), 'G': (55, 'M55 0H0V80H55V42H30'),
    'H': (55, 'M0 0V80M55 0V80M0 40H55'), 'T': (58, 'M-4 0H62M29 0V80'), 'C': (55, 'M55 0H0V80H55'),
    'Y': (55, 'M0 0V42H55V0M27.5 42V80'), 'E': (55, 'M55 0H0V80H55M0 40H46'),
}


def word(text, x, y, scale):
    parts, at = [], 0
    for c in text:
        width, path = LETTERS[c]
        parts.append(f'<path transform="translate({at} 0)" d="{path}"/>')
        at += width + 29
    return f'<g transform="translate({x} {y}) scale({scale}) skewX(-9)">' + ''.join(parts) + '</g>'


def logo(ids='', shadow=True):
    """LIGHT over CYCLE, in the colours of the menu's logo. About 420 x 235."""
    body = word('LIGHT', 34, 20, 1.13) + word('CYCLE', 24, 137, 1.0)
    grad = f'''<linearGradient id="g{ids}" x1="0" y1="-12" x2="0" y2="92" gradientUnits="userSpaceOnUse">
      <stop offset="0" stop-color="#fff"/><stop offset=".3" stop-color="#fff6a0"/><stop offset=".5" stop-color="{YELLOW}"/>
      <stop offset=".52" stop-color="#e2571c"/><stop offset=".8" stop-color="#ffb02e"/><stop offset="1" stop-color="#fff3b0"/>
      </linearGradient>'''
    layer = lambda colour, w, move='': (f'<g fill="none" stroke="{colour}" stroke-width="{w}" stroke-linejoin="miter" '
                                       f'stroke-linecap="square" {move}>{body}</g>')
    return (f'<defs>{grad}</defs>' + (layer('#08061c', 27, 'transform="translate(7 8)"') if shadow else '')
            + layer('#08061c', 27) + layer('#fff', 22) + layer('#1b1560', 18.5) + layer(f'url(#g{ids})', 14))


# --- the cover painting ---------------------------------------------------------------------------
W, H, HORIZON, F, EYE = 610, 760, 398, 560, 1.5


def P(x, y, z):
    return W / 2 + F * x / z, HORIZON + F * (EYE - y) / z


def poly(points, **style):
    return ('<polygon points="' + ' '.join('%.1f,%.1f' % P(*p) for p in points) + '" '
            + ' '.join(f'{k.replace("_", "-")}="{v}"' for k, v in style.items()) + '/>')


def light_wall(a, b, colour, height=.72, opacity=.62):
    (x0, z0), (x1, z1) = a, b
    out = poly([(x0, 0, z0), (x1, 0, z1), (x1, height, z1), (x0, height, z0)], fill=colour, fill_opacity=opacity)
    out += poly([(x0, height * .84, z0), (x1, height * .84, z1), (x1, height, z1), (x0, height, z0)], fill='#fff', fill_opacity=.8)
    out += poly([(x0, 0, z0), (x1, 0, z1), (x1, .05, z1), (x0, .05, z0)], fill='#fff', fill_opacity=.7)
    # its reflection in the floor
    return out + poly([(x0, 0, z0), (x1, 0, z1), (x1, -height * .45, z1), (x0, -height * .45, z0)], fill=colour, fill_opacity=.07)


def bike(name, colour, deep):
    """A cycle 240 long and 92 high, heading right: the sprite's shape with a painter's detail."""
    wheel = lambda x: f'''<circle cx="{x}" cy="62" r="30" fill="#0b0b16"/><circle cx="{x}" cy="62" r="29" fill="none" stroke="#6d6f8c" stroke-width="2"/>
      <circle cx="{x}" cy="62" r="20" fill="url(#hub)"/><circle cx="{x}" cy="62" r="20" fill="none" stroke="{colour}" stroke-width="3.5"/>
      <circle cx="{x}" cy="62" r="6" fill="#23233c"/><path d="M{x - 21} 45a27 27 0 0 1 22 -11" stroke="#fff" stroke-width="3" fill="none" opacity=".8"/>'''
    return f'''<g id="{name}"><linearGradient id="{name}b" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff"/>
      <stop offset=".22" stop-color="{colour}"/><stop offset=".62" stop-color="{colour}"/><stop offset="1" stop-color="{deep}"/></linearGradient>
      <ellipse cx="122" cy="93" rx="122" ry="7" fill="#000" opacity=".55"/>{wheel(48)}{wheel(196)}
      <path d="M5 60C8 34 40 24 70 14C104 1 150 3 180 19C208 32 238 40 241 62L231 66A35 35 0 0 0 161 66L158 80H86L83 66A35 35 0 0 0 13 66Z"
        fill="url(#{name}b)" stroke="#0b0b16" stroke-width="2.5" stroke-linejoin="round"/>
      <path d="M88 23C106 6 148 8 170 26C160 39 104 41 88 23Z" fill="#101a3c" stroke="#0b0b16" stroke-width="2"/>
      <circle cx="122" cy="24" r="9.5" fill="#fff"/><path d="M122 20h11v7h-10z" fill="{deep}"/><path d="M112 35q10 -7 26 -1l8 -4" stroke="#fff" stroke-width="4" fill="none"/>
      <path d="M94 20C112 9 144 10 160 21" stroke="#fff" stroke-width="3" fill="none" opacity=".75"/>
      <path d="M90 52H156M93 60H153" stroke="{deep}" stroke-width="3"/><path d="M182 25C204 34 224 40 233 52" stroke="#fff" stroke-width="3.5" fill="none" opacity=".9"/>
      <path d="M88 74H156" stroke="#0b0b16" stroke-width="5"/><ellipse cx="236" cy="56" rx="5" ry="6" fill="#fff"/></g>'''


def glint(x, y, r):
    return (f'<g transform="translate({x} {y}) rotate(12)" fill="#fff"><path d="M0 {-r}L{r * .07} {-r * .07}L{r} 0L{r * .07} {r * .07}L0 {r}'
            f'L{-r * .07} {r * .07}L{-r} 0L{-r * .07} {-r * .07}Z"/><circle r="{r * .4}" opacity=".35"/></g>')


def painting():
    s = f'''<defs><linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0b0930"/><stop offset=".45" stop-color="#2a1f8f"/>
      <stop offset=".8" stop-color="#7a3fc4"/><stop offset="1" stop-color="#ff9ad0"/></linearGradient>
      <linearGradient id="floor" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5a4be0"/><stop offset=".3" stop-color="#1c1a6b"/><stop offset="1" stop-color="#07061f"/></linearGradient>
      <radialGradient id="burst"><stop offset="0" stop-color="#fff"/><stop offset=".2" stop-color="#ffe9f6" stop-opacity=".85"/><stop offset="1" stop-color="#ff9ad0" stop-opacity="0"/></radialGradient>
      <radialGradient id="hub"><stop offset="0" stop-color="#fff"/><stop offset=".6" stop-color="#dfe3f5"/><stop offset="1" stop-color="#8f95b8"/></radialGradient>
      <filter id="glow" x="-40%" y="-40%" width="180%" height="180%"><feGaussianBlur stdDeviation="9"/></filter>
      <filter id="grain"><feTurbulence type="fractalNoise" baseFrequency=".9" numOctaves="2" seed="4"/><feColorMatrix values="0 0 0 0 .5  0 0 0 0 .5  0 0 0 0 .5  0 0 0 .9 -.25"/></filter>
      {bike('yb', YELLOW, '#c25a00')}{bike('cb', CYAN, '#0a6f86')}</defs>
      <rect width="{W}" height="{HORIZON + 1}" fill="url(#sky)"/>'''
    for n in range(90):                                     # stars, scattered by a fixed sum so they never move
        x, y = (n * 197.3) % W, (n * 91.7 + n * n * 3.1) % (HORIZON - 90)
        s += f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{.6 + n % 4 * .4:.1f}" fill="#fff" opacity="{.4 + n % 3 * .25:.2f}"/>'
    for n in range(-7, 8):                                  # searchlight rays from the far wall
        s += f'<polygon points="{W / 2},{HORIZON} {W / 2 + n * 78 - 13},0 {W / 2 + n * 78 + 13},0" fill="#cfc4ff" opacity=".10"/>'
    s += f'<rect y="{HORIZON}" width="{W}" height="{H - HORIZON}" fill="url(#floor)"/>'
    lines = ''
    for x in range(-60, 61):
        (a, b), (c, d) = P(x, 0, 45), P(x, 0, 1.9)
        lines += f'M{a:.1f} {b:.1f}L{c:.1f} {d:.1f}'
    for z in [2 + n * .8 for n in range(12)] + [12 + n * 2.2 for n in range(15)]:
        lines += f'M0 {P(0, 0, z)[1]:.1f}H{W}'
    s += f'<path d="{lines}" stroke="#8f9bff" stroke-width="1.3" opacity=".55" fill="none"/>'
    s += f'<ellipse cx="{W / 2}" cy="{HORIZON}" rx="330" ry="120" fill="url(#burst)"/>'
    for n in range(-14, 14):                                # the studded far wall
        x = n * 2.6
        for level in range(2):
            y = level * 1.45
            s += poly([(x + .1, y, 45), (x + 2.5, y, 45), (x + 2.5, y + 1.3, 45), (x + .1, y + 1.3, 45)], fill='#3f5bff', stroke='#0d0c3a')
            s += poly([(x + .1, y + 1.0, 45), (x + 2.5, y + 1.0, 45), (x + 2.5, y + 1.3, 45), (x + .1, y + 1.3, 45)], fill='#9ff3ff')
    # player 2, crossing in the distance
    cy = [((3.0, 10), (4.5, 10)), ((4.5, 10), (4.5, 40))]
    s += '<g filter="url(#glow)" opacity=".8">' + ''.join(light_wall(*w, CYAN) for w in cy) + '</g>'
    s += ''.join(light_wall(*w, CYAN) for w in reversed(cy))
    x, y = P(.65, 0, 10)
    s += f'<g transform="translate({x + 141:.1f} {y - 54:.1f}) scale(-.585 .585)"><use href="#cb"/></g>'
    # the bolt in its ring
    x, y = P(-.33, .8, 7)
    ring = f'''<circle r="25" fill="#062a12" fill-opacity=".55" stroke="#7dff5a" stroke-width="5"/><circle r="25" fill="none" stroke="#fff" stroke-width="1.5"/>
      <path d="M5 -18L-11 3H-1L-5 18L11 -4H1Z" fill="#fff" stroke="#7dff5a" stroke-width="2"/>'''
    s += f'<g transform="translate({x:.1f} {y:.1f})"><g filter="url(#glow)">{ring}</g>{ring}</g>'
    # player 1, close up
    yw = [((-.9, 3.4), (-1.6, 3.4)), ((-1.6, 3.4), (-1.6, 42))]
    s += '<g filter="url(#glow)" opacity=".9">' + ''.join(light_wall(*w, YELLOW) for w in yw) + '</g>'
    s += ''.join(light_wall(*w, YELLOW) for w in reversed(yw))
    x, y = P(-1.0, 0, 3.4)
    s += f'<g transform="translate({x:.1f} {y - 161:.1f}) scale(1.76)"><g filter="url(#glow)" opacity=".35"><use href="#yb"/></g><use href="#yb"/></g>'
    s += ''.join(f'<path d="M{a} {b}h{c}" stroke="#fff" stroke-width="2.5" opacity=".55" stroke-linecap="round"/>'
                 for a, b, c in [(150, 682, 130), (350, 692, 170), (60, 716, 90), (430, 728, 120)])
    s += glint(x + 415, y - 62, 50) + glint(*P(-1.6, .72, 3.4), 36) + glint(*P(4.5, .72, 10), 20)
    s += f'<g transform="translate(50 26) scale(1.2)">{logo("p")}</g>'
    return f'<svg viewBox="0 0 {W} {H}" width="{W}" height="{H}">{s}<rect width="{W}" height="{H}" filter="url(#grain)" opacity=".10"/></svg>'


# --- the card -------------------------------------------------------------------------------------
def data(name):
    with open(os.path.join(ROOT, 'docs', 'images', name), 'rb') as f:
        return 'data:image/png;base64,' + base64.b64encode(f.read()).decode()


def shot(name):
    return f'<div class="shot"><img src="{data(name)}"></div>'


def key(text):
    return f'<b class="key">{text}</b>'


CARD_CSS = f'''*{{box-sizing:border-box;margin:0}} body{{background:#fff}}
.card{{position:relative;width:2045px;height:1010px;background:{BLUE};color:{INK};font-family:"Gill Sans",sans-serif;overflow:hidden}}
.p{{position:absolute;top:0;height:1010px}} .fold{{position:absolute;top:0;width:3px;height:1010px;background:linear-gradient(90deg,#0004,#fff3)}}
.panel{{position:absolute;background:#fffef6;border:4px solid {INK};border-radius:26px}}
.turn{{position:absolute;transform-origin:0 0;transform:rotate(90deg)}}
.shot{{width:262px;height:176px;overflow:hidden;border:4px solid {INK};position:relative;background:#000}}
.shot img{{position:absolute;width:318px;left:-32px;top:-26px;image-rendering:pixelated}}
.key{{display:inline-block;background:{YELLOW};border:2px solid {INK};padding:0 8px;min-width:30px;text-align:center;line-height:21px;font-size:18px}}
.slab{{font-family:Rockwell,serif;font-weight:bold}} h3{{font-size:22px;line-height:24px;margin:9px 0 1px}} .ins p{{font-size:21px;line-height:24.5px}}
td{{font-size:19px;padding:1px 22px 1px 0;white-space:nowrap}} .hole{{position:absolute;width:118px;height:118px;border-radius:50%;background:#fff}}'''


def card():
    back = f'''<div class="p" style="left:0;width:640px">
      <div class="turn" style="left:240px;top:38px;display:flex;gap:74px">{shot('block-arena.png')}{shot('arena-duel.png')}{shot('readme-menu.png')}</div>
      <div class="panel" style="left:285px;top:24px;width:325px;height:962px"></div>
      <div class="turn" style="left:590px;top:58px;width:895px;font-size:29px;line-height:35px">
        <div class="slab" style="font-size:37px;line-height:44px;text-align:center;margin-bottom:8px">You can't stop. You can't go back.</div>
        The gates are shut and there are two cycles in the arena. Behind each one runs a solid wall of light, and it stays
        there until somebody hits it. Every turn you make leaves less room to ride in, for the other rider and for you.
        Box them in before they box you in, and keep some boost for when it goes wrong.</div>
      <div class="turn" style="left:38px;top:30px;width:960px;font-size:18px;color:#fff">© 2026 A.J. Clarke. All rights reserved. Unauthorised copying, lending or resale by any means strictly prohibited.</div>
      <div class="hole" style="left:226px;top:262px"></div><div class="hole" style="left:226px;top:630px"></div></div>'''
    spine = f'''<div class="p" style="left:640px;width:115px"><div class="turn slab" style="left:93px;top:40px;width:640px;font-size:70px;line-height:76px;color:{YELLOW};white-space:nowrap">Light Cycle</div>
      <div class="panel" style="left:14px;top:716px;width:87px;height:270px;background:{YELLOW}"></div>
      <div class="turn slab" style="left:93px;top:720px;width:262px;text-align:center;font-size:29px;line-height:35px">Commodore 64<br>1 or 2 players</div></div>'''
    front = f'''<div class="p" style="left:755px;width:650px"><div style="position:absolute;left:16px;top:16px;width:618px;height:768px;border:4px solid {INK};background:#000">{painting()}</div>
      <div class="panel" style="left:16px;top:806px;width:618px;height:180px;background:{YELLOW}"></div>
      <div class="slab" style="position:absolute;left:44px;top:826px;font-size:41px;line-height:46px">Commodore<br>64</div>
      <div style="position:absolute;left:44px;top:930px;font-size:26px;font-weight:bold">1 or 2 players · Joysticks or keys</div>
      <svg style="position:absolute;left:330px;top:826px" width="285" height="108" viewBox="0 0 285 108"><g stroke="{INK}" stroke-width="4"><path d="M0 40h40M10 60h32M0 80h36"/></g>
      <use href="#cb" transform="translate(42 6)"/></svg></div>'''
    row = lambda name, one, two: f'<tr><td><b>{name}</b><td>{one}<td>{two}'
    ins = f'''<div class="p" style="left:1405px;width:640px"><div class="panel ins" style="left:20px;top:24px;width:596px;height:962px;padding:16px 26px">
      <div class="slab" style="font-size:54px;line-height:54px;text-align:center">Light Cycle</div>
      <div class="slab" style="background:{YELLOW};border:solid {INK};border-width:3px 0;margin:6px -26px;text-align:center;font-size:35px;line-height:44px">Commodore 64</div>
      <div style="display:flex;justify-content:space-between;font-weight:bold;font-size:26px"><span>5 lives</span><span>10 arenas</span><span>1 or 2 players</span></div>
      <h3>To Load</h3><p>Rewind the tape. Hold {key('SHIFT')} and press {key('RUN/STOP')}, then press PLAY on the recorder. The game starts by itself.</p>
      <h3>To Start</h3><p>{key('1')} play the computer &nbsp; {key('2')} two players &nbsp; {key('M')} sound<br>PACE is SLOW, NORMAL or FAST. {key('RUN/STOP')} quits.</p>
      <h3>How to Ride</h3><table cellspacing="0">{row('', '<b>Player 1, yellow</b>', '<b>Player 2, cyan</b>')}
      {row('Up / Down', key('2') + ' / ' + key('A'), key('@') + ' / ' + key('Right SHIFT'))}{row('Left / Right', key('W') + ' / ' + key('E'), key(':') + ' / ' + key(';'))}
      {row('Boost', key('R'), key('L'))}{row('Joystick', 'Port 2, fire is boost', 'Port 1, fire is boost')}</table>
      <h3>The Arena</h3><p>Walls, blocks and both trails are solid. Touch one and you crash. Keep clear of the spinning blade in the later rounds too. A new arena follows every crash, and the pace goes up until it reaches top speed.</p>
      <h3>Boost</h3><p>The bar under your lives drains as you boost and fills when you let go. Run it dry and boost cuts out until you release the button. Ride over a bolt in a ring for half a bar more.</p>
      <h3>How to Score</h3><p>When a cycle crashes the other rider scores the TIME plus 200. When either rider has no lives left the higher score wins.</p>
      <p style="text-align:center;margin-top:11px"><b>Written by A.J. Clarke</b><br>From the original Oric-1 game, 1983</p></div></div>'''
    folds = ''.join(f'<div class="fold" style="left:{x}px"></div>' for x in (639, 754, 1404))
    return f'<style>{CARD_CSS}</style><div class="card">{front}{back}{spine}{ins}{folds}</div>'


# --- the tape and the box -------------------------------------------------------------------------
def tape():
    reel = lambda x: (f'<circle cx="{x}" cy="262" r="58" fill="#e9e6da"/><circle cx="{x}" cy="262" r="40" fill="#17161c"/>'
                      + ''.join(f'<rect x="{x - 6}" y="216" width="12" height="24" fill="#e9e6da" transform="rotate({a} {x} 262)"/>' for a in range(0, 360, 60)))
    screw = lambda x, y: f'<circle cx="{x}" cy="{y}" r="13" fill="#0d0d11" stroke="#4a4a55" stroke-width="2"/><path d="M{x - 8} {y}h16M{x} {y - 8}v16" stroke="#6a6a78" stroke-width="4"/>'
    return f'''<svg viewBox="0 0 1000 640" width="1000" height="640"><defs><linearGradient id="shell" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3b3b44"/><stop offset=".1" stop-color="#26262d"/><stop offset="1" stop-color="#17171c"/></linearGradient>
      <clipPath id="lab"><path d="M80 50H920L945 76V446Q945 462 929 462H71Q55 462 55 446V76Z"/></clipPath></defs>
      <rect x="2" y="2" width="996" height="636" rx="26" fill="url(#shell)" stroke="#55555f" stroke-width="3"/>{screw(30, 32)}{screw(970, 32)}{screw(30, 606)}{screw(970, 606)}
      <g clip-path="url(#lab)"><rect width="1000" height="470" fill="#fffef6"/><rect y="338" width="1000" height="15" fill="{YELLOW}"/><rect y="359" width="1000" height="9" fill="#ff8a2a"/><rect y="374" width="1000" height="15" fill="{BLUE}"/></g>
      <text x="92" y="146" font-family="Rockwell" font-weight="bold" font-size="76" fill="{BLUE}">Light Cycle</text><text x="908" y="112" text-anchor="end" font-family="Rockwell" font-weight="bold" font-size="40" fill="{INK}">Commodore 64</text>
      <text x="908" y="150" text-anchor="end" font-family="Gill Sans" font-size="29" fill="{INK}">1 or 2 players</text>
      <text x="92" y="436" font-family="Gill Sans" font-size="27" fill="{INK}">© 2026 A.J. Clarke</text><text x="908" y="436" text-anchor="end" font-family="Gill Sans" font-size="27" fill="{INK}">Hold SHIFT and press RUN/STOP</text>
      <text x="92" y="300" font-family="Rockwell" font-weight="bold" font-size="92" fill="{INK}">A</text>
      <rect x="215" y="180" width="570" height="164" rx="82" fill="#121217" stroke="#000" stroke-width="3"/><rect x="392" y="204" width="216" height="116" rx="8" fill="#3a2a22"/><path d="M392 204h70a120 120 0 0 1 0 116h-70z" fill="#1a100c"/><path d="M400 212L470 212L430 312L400 312Z" fill="#fff" opacity=".13"/>
      {reel(302)}{reel(698)}<path d="M205 638L232 492H768L795 638Z" fill="#202027" stroke="#4a4a55" stroke-width="3"/>
      {''.join(f'<circle cx="{x}" cy="{y}" r="22" fill="#d8cbb4" stroke="#000" stroke-width="3"/>' for x, y in ((290, 598), (385, 584), (615, 584), (710, 598)))}</svg>'''


def boxed(inlay):
    face = lambda x, w: f'width:{w}px;height:1010px;background:url({inlay}) -{x}px 0/2045px 1010px'
    return f'''<style>*{{box-sizing:border-box;margin:0}} body{{width:1900px;height:1320px;overflow:hidden;background:radial-gradient(1200px 800px at 45% 35%,#e9d6b4,#c9a873 70%,#a5814f)}}
      .set{{position:absolute;inset:0;left:-110px;perspective:3200px;perspective-origin:50% 35%}} .case{{position:absolute;left:330px;top:120px;width:690px;height:1060px;transform-style:preserve-3d;transform:rotateX(4deg) rotateY(27deg)}}
      .face{{position:absolute;backface-visibility:hidden}} .clear{{border:solid #f4f8fb66;border-width:25px 20px;background:#e9eff366;background-clip:padding-box;border-radius:7px;box-shadow:inset 0 0 0 3px #ffffffcc,inset 0 0 0 8px #8fa0ac55,0 0 0 2px #ffffff88}}
      .shine{{position:absolute;inset:0;background:linear-gradient(112deg,#fff0 24%,#fff5 31%,#fff1 40%,#fff0 41%,#fff0 70%,#fff2 76%,#fff0 84%)}}</style>
      <div style="position:absolute;left:140px;top:1090px;width:1250px;height:120px;background:#3a230a;filter:blur(38px);opacity:.55;border-radius:50%"></div>
      <div class="set"><div class="case"><div class="face clear" style="width:690px;height:1060px;transform:translateZ(82px)"><div style="{face(755, 650)}"></div><div class="shine"></div></div>
      <div class="face clear" style="width:165px;height:1060px;left:-82px;transform:rotateY(-90deg);border-width:25px"><div style="{face(640, 115)}"></div><div class="shine" style="background:linear-gradient(90deg,#0006,#0001)"></div></div></div>
      <div style="position:absolute;left:1035px;top:660px;transform:rotateZ(-7deg) scale(.81);transform-origin:0 0;filter:drop-shadow(16px 24px 16px #2a180680)">{tape()}</div></div>'''


def render(html, name, width, height, folder, scale):
    page = os.path.join(folder, 'page.html')
    with open(page, 'w') as f:
        f.write('<!doctype html><meta charset="utf-8">' + html)
    path = os.path.join(OUT, name)
    subprocess.run([CHROME, '--headless', '--hide-scrollbars', '--allow-file-access-from-files', f'--force-device-scale-factor={scale}',
                    f'--user-data-dir={folder}/profile', f'--window-size={width},{height}', f'--screenshot={path}', 'file://' + page],
                   check=True, stderr=subprocess.DEVNULL, timeout=60)
    print(os.path.relpath(path, ROOT))
    return path


if __name__ == '__main__':
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        flat = render(card(), 'cassette-inlay.png', 2045, 1010, tmp, 2)
        render(boxed('file://' + flat), 'cassette-boxed.png', 1900, 1320, tmp, 1)
