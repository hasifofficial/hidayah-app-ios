# Draws the What's New illustrations (320x220, light and dark) from the
# 3D-style feature illustrations that gen.py writes, so both sets match.
# Run from this folder after gen.py:  python3 gen.py && python3 gen_whatsnew.py
import math, os, re

W, H = 320, 220
OUT = 'whatsnew'

THEMES = {
    'light': dict(blob='#E6F4EC', blob2='#D3ECDF', phone='#1C2420', screen=('#FFFFFF', '#EEF5F0'),
                  card=('#FFFFFF', '#F1F6F3'), line='#D5E2DA', line2='#E4EDE7', ground='#0F2A1C', ground_op=0.10, ink='#1C2420'),
    'dark': dict(blob='#16291F', blob2='#1C3528', phone='#0B0F0D', screen=('#24302A', '#18211C'),
                 card=('#2C3832', '#202A25'), line='#3E4C45', line2='#34413A', ground='#000000', ground_op=0.35, ink='#E8EFEA'),
}

def read_art(name):
    """The inner defs and body of a gen.py illustration, with its ids prefixed."""
    s = open(f'{name}.svg').read()
    inner = re.sub(r'^<svg[^>]*>|</svg>$', '', s)
    p = name.lower() + '_'
    inner = re.sub(r'id="([^"]+)"', lambda m: f'id="{p}{m.group(1)}"', inner)
    inner = re.sub(r'url\(#([^)]+)\)', lambda m: f'url(#{p}{m.group(1)})', inner)
    return inner

def art(name, x, y, size):
    """Places a 120x120 illustration with its top-left at (x, y), `size` points wide."""
    return f'<g transform="translate({x:.1f} {y:.1f}) scale({size / 120:.4f})">{read_art(name)}</g>'

def lg(id, c1, c2, x1=0, y1=0, x2=0, y2=1):
    return f'<linearGradient id="{id}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="{c1}"/><stop offset="1" stop-color="{c2}"/></linearGradient>'

def sparkle(x, y, r, c='#E6B54A', op=1):
    return f'<path d="M{x} {y-r} Q{x} {y} {x+r} {y} Q{x} {y} {x} {y+r} Q{x} {y} {x-r} {y} Q{x} {y} {x} {y-r} Z" fill="{c}" fill-opacity="{op}"/>'

def backdrop(t):
    return (f'<ellipse cx="160" cy="118" rx="138" ry="92" fill="{t["blob"]}"/>'
            f'<ellipse cx="206" cy="78" rx="62" ry="44" fill="{t["blob2"]}" opacity="0.8"/>'
            f'<ellipse cx="160" cy="200" rx="104" ry="8" fill="{t["ground"]}" opacity="{t["ground_op"]}"/>')

def sparkles(points):
    return ''.join(sparkle(*p) for p in points)

def doc(t, defs, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
            f'<defs>{defs}</defs>{backdrop(t)}{body}</svg>')

def phone(t, x, y, w, h, uid):
    """A phone with a soft bezel and an empty screen; returns (defs, body, screen rect)."""
    defs = lg(f'{uid}scr', *t['screen']) + lg(f'{uid}rim', '#5B6660', '#1A201D', 0, 0, 1, 1)
    r = w * 0.2
    body = (f'<rect x="{x+3}" y="{y+6}" width="{w}" height="{h}" rx="{r}" fill="#000" fill-opacity="0.18"/>'
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="url(#{uid}rim)"/>'
            f'<rect x="{x+2}" y="{y+2}" width="{w-4}" height="{h-4}" rx="{r-2}" fill="{t["phone"]}"/>')
    sx, sy, sw, sh = x + 6, y + 6, w - 12, h - 12
    body += f'<rect x="{sx}" y="{sy}" width="{sw}" height="{sh}" rx="{r-6}" fill="url(#{uid}scr)"/>'
    body += f'<rect x="{x + w/2 - w*0.16}" y="{y + 10}" width="{w*0.32}" height="{h*0.045}" rx="{h*0.0225}" fill="#000"/>'
    return defs, body, (sx, sy, sw, sh)

def card(t, x, y, w, h, uid, r=12):
    defs = lg(f'{uid}c', *t['card'])
    body = (f'<rect x="{x+2}" y="{y+5}" width="{w}" height="{h}" rx="{r}" fill="#000" fill-opacity="0.14"/>'
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="url(#{uid}c)"/>')
    return defs, body

def ring(cx, cy, r, frac, uid, width=6):
    defs = lg(f'{uid}ring', '#5ADB98', '#139454', 0, 0, 1, 1)
    a = math.radians(-90 + 360 * frac)
    x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
    large = 1 if frac > 0.5 else 0
    body = (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#5ADB98" stroke-opacity="0.22" stroke-width="{width}"/>'
            f'<path d="M{cx} {cy - r} A{r} {r} 0 {large} 1 {x:.2f} {y:.2f}" fill="none" stroke="url(#{uid}ring)" stroke-width="{width}" stroke-linecap="round"/>')
    return defs, body

def lines(t, x, y, widths, gap=8, h=4.5):
    return ''.join(f'<rect x="{x}" y="{y + i*gap}" width="{w}" height="{h}" rx="{h/2}" fill="{t["line"] if i == 0 else t["line2"]}"/>'
                   for i, w in enumerate(widths))

def flame(x, y, s):
    defs = lg('flo', '#FFB347', '#F2541B') + lg('fli', '#FFF3B0', '#FFC23A')
    body = (f'<g transform="translate({x} {y}) scale({s})">'
            '<path d="M0 -26 C10 -14 18 -6 18 6 C18 17 10 24 0 24 C-10 24 -18 17 -18 6 C-18 -3 -12 -9 -8 -14 C-7 -6 -4 -3 -1 -3 C-2 -11 -2 -19 0 -26 Z" fill="url(#flo)"/>'
            '<path d="M0 -2 C6 4 9 8 9 13 C9 19 5 22 0 22 C-5 22 -9 19 -9 13 C-9 8 -4 5 0 -2 Z" fill="url(#fli)"/>'
            '<path d="M-12 2 C-12 -4 -8 -9 -5 -12" stroke="#fff" stroke-opacity="0.45" stroke-width="2.5" fill="none" stroke-linecap="round"/></g>')
    return defs, body

def check_badge(cx, cy, r, uid):
    defs = lg(f'{uid}ok', '#5ADB98', '#139454', 0, 0, 1, 1)
    body = (f'<circle cx="{cx}" cy="{cy}" r="{r + 3}" fill="#fff"/><circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#{uid}ok)"/>'
            f'<path d="M{cx - r*0.45} {cy} l{r*0.32} {r*0.34} l{r*0.58} {-r*0.64}" stroke="#fff" stroke-width="{r*0.24:.1f}" fill="none" stroke-linecap="round" stroke-linejoin="round"/>')
    return defs, body

scenes = {}

# Mathurat: the morning and evening scenes side by side, with a ticked dhikr card.
def mathurat(t):
    cd, cb = card(t, 112, 146, 96, 40, 'm', 12)
    kd, kb = check_badge(190, 166, 9, 'm')
    body = art('Mathurat', 34, 26, 140) + art('MathuratEvening', 146, 26, 140)
    body += cb + lines(t, 124, 156, (46, 34), 9) + kb
    body += sparkles([(36, 56, 6), (290, 148, 5), (162, 30, 4, '#E6B54A', 0.8)])
    return doc(t, cd + kd, body)
scenes['mathurat'] = mathurat

# Mushaf: the open Quran on its stand, large, with a red bookmark ribbon.
def mushaf(t):
    # The ribbon is drawn last so it hangs in front, over the top of the
    # right page.
    body = art('Quran', 70, 4, 180) + art('Bookmark', 192, 40, 42)
    body += sparkles([(58, 60, 7), (272, 140, 5), (92, 160, 4, '#E6B54A', 0.8)])
    return doc(t, '', body)
scenes['mushaf'] = mushaf

# A fresh new look: a phone showing the new feature tiles.
def refresh(t):
    pd, pb, (sx, sy, sw, sh) = phone(t, 112, 14, 96, 186, 'r')
    defs = pd + lg('rhead', '#45C98A', '#167049', 0, 0, 1, 1)
    body = pb
    body += f'<rect x="{sx+8}" y="{sy+22}" width="{sw-16}" height="26" rx="8" fill="url(#rhead)"/>'
    body += f'<rect x="{sx+15}" y="{sy+30}" width="34" height="4" rx="2" fill="#fff" fill-opacity="0.9"/><rect x="{sx+15}" y="{sy+38}" width="22" height="3.5" rx="1.75" fill="#fff" fill-opacity="0.6"/>'
    tiles = ['Quran', 'Mathurat', 'Tasbih', 'Tracker']
    tw = (sw - 16 - 6) / 2
    for i, name in enumerate(tiles):
        tx, ty = sx + 8 + (i % 2) * (tw + 6), sy + 56 + (i // 2) * (tw + 6)
        d, b = card(t, tx, ty, tw, tw, f'r{i}', 8)
        defs += d
        body += b + art(name, tx + 3, ty + 3, tw - 6)
    body += lines(t, sx + 8, sy + 56 + 2 * (tw + 6) + 2, (sw - 16, sw - 30), 9)
    body += art('All', 44, 64, 70) + art('Search', 216, 92, 62)
    body += sparkles([(60, 46, 7), (262, 56, 5), (240, 176, 4, '#E6B54A', 0.8)])
    return doc(t, defs, body)
scenes['refresh'] = refresh

# Tasbih: the bead loop with its tassel, and a counter card filling up.
def tasbih(t):
    cd, cb = card(t, 210, 116, 62, 62, 't', 16)
    rd, rb = ring(241, 147, 18, 0.36, 't', 7)
    body = art('Tasbih', 70, 6, 180) + cb + rb + f'<circle cx="241" cy="147" r="5" fill="#E6B54A"/>'
    body += sparkles([(64, 54, 7), (268, 66, 5), (96, 170, 4, '#E6B54A', 0.8)])
    return doc(t, cd + rd, body)
scenes['tasbih'] = tasbih

# Istiqamah tracker: the clipboard, a calendar behind it and a streak flame.
def tracker(t):
    fd, fb = flame(92, 132, 1.25)
    body = art('Calendar', 176, 46, 108) + art('Tracker', 92, 22, 160) + fb
    body += sparkles([(56, 58, 7), (282, 152, 5), (170, 28, 4, '#E6B54A', 0.8)])
    return doc(t, fd, body)
scenes['tracker'] = tracker

# Widgets: a phone with the tracker and Quick Surahs widgets lifting off it.
def widgets(t):
    pd, pb, (sx, sy, sw, sh) = phone(t, 124, 14, 96, 186, 'w')
    defs = pd
    body = pb
    # Home Screen app icons, faint.
    for r in range(3):
        for c in range(4):
            ix, iy = sx + 9 + c * 19, sy + 104 + r * 21
            body += f'<rect x="{ix}" y="{iy}" width="13" height="13" rx="4" fill="{t["line2"]}"/>'
    # Tracker widget, front left.
    d, b = card(t, 48, 50, 118, 58, 'wt', 14); defs += d; body += b
    d, b = ring(76, 79, 15, 0.72, 'wt', 6); defs += d; body += b
    d, b = check_badge(76, 79, 6.5, 'wt2'); defs += d
    body += b + lines(t, 102, 66, (50, 40, 46), 9)
    # Quick Surahs widget, front right.
    d, b = card(t, 172, 112, 118, 58, 'wq', 14); defs += d; body += b
    body += art('QuranClosed', 178, 116, 50) + lines(t, 228, 126, (48, 36, 42), 9)
    body += sparkles([(40, 140, 7), (290, 58, 5), (110, 186, 4, '#E6B54A', 0.8)])
    return doc(t, defs, body)
scenes['widgets'] = widgets

# Qibla: the gold compass pointing to the Kaaba, with a map pin and Makkah's distance arc.
def qibla(t):
    defs = lg('qpin', '#FF6B63', '#B8232B', 0, 0, 1, 1)
    body = art('Qibla', 84, 14, 156)
    # A dashed route from a pin to the compass.
    body += '<path d="M64 158 Q70 112 104 96" stroke="#E6B54A" stroke-width="3" stroke-dasharray="2 7" stroke-linecap="round" fill="none"/>'
    body += ('<g transform="translate(60 162)"><ellipse cx="0" cy="12" rx="10" ry="3" fill="#000" fill-opacity="0.18"/>'
             '<path d="M0 10 C-4 4 -12 -2 -12 -10 A12 12 0 0 1 12 -10 C12 -2 4 4 0 10 Z" fill="url(#qpin)"/>'
             '<circle cx="0" cy="-10" r="4.5" fill="#fff"/></g>')
    body += sparkles([(270, 56, 7), (262, 160, 5), (100, 40, 4, '#E6B54A', 0.8)])
    return doc(t, defs, body)
scenes['qibla'] = qibla

# Rakaat counter: the prayer mat, and a phone lying beside it showing the
# count ring and the two sujood dots, one filled.
def rakaat(t):
    pd, pb, (sx, sy, sw, sh) = phone(t, 190, 34, 86, 160, 'k')
    defs = pd
    body = art('Rakaat', 30, 14, 176) + pb
    cx, cy = sx + sw / 2, sy + sh * 0.44
    rd, rb = ring(cx, cy, 24, 0.5, 'k', 7)
    defs += rd
    body += rb
    # The count, a "2" drawn as a stroke (SVG text isn't reliable in the
    # catalogue), with a short line for "of 4" under it.
    body += (f'<path d="M{cx-6} {cy-7} Q{cx-6} {cy-13} {cx} {cy-13} Q{cx+6} {cy-13} {cx+6} {cy-7} '
             f'Q{cx+6} {cy-3} {cx-6} {cy+5} L{cx+7} {cy+5}" stroke="{t["ink"]}" stroke-width="3.2" '
             f'fill="none" stroke-linecap="round" stroke-linejoin="round"/>')
    body += f'<rect x="{cx-9}" y="{cy+10}" width="18" height="3.5" rx="1.75" fill="{t["line"]}"/>'
    # Sujood dots: one done, one to go.
    body += f'<circle cx="{cx-6}" cy="{cy+40}" r="4" fill="#2FB872"/><circle cx="{cx+6}" cy="{cy+40}" r="4" fill="{t["line"]}"/>'
    body += lines(t, sx + 12, sy + sh - 30, (sw - 24, sw - 40), 8)
    body += sparkles([(46, 50, 7), (288, 60, 5), (176, 182, 4, '#E6B54A', 0.8)])
    return doc(t, defs, body)
scenes['rakaat'] = rakaat

# Qada fasting: the bowl of dates, and a phone showing the night-sky card
# with its waxing crescent above the day beads, some made up.
def qada(t):
    pd, pb, (sx, sy, sw, sh) = phone(t, 190, 34, 86, 160, 'q')
    defs = pd + lg('qnight', '#0D3329', '#13664B', 0, 0, 1, 1) + lg('qmoon', '#FFF0B0', '#F2B437', 0, 0, 1, 1)
    body = art('Qada', 22, 26, 168) + pb
    # The night card across the top of the screen.
    nx, ny, nw, nh = sx + 5, sy + 16, sw - 10, 60
    body += f'<rect x="{nx}" y="{ny}" width="{nw}" height="{nh}" rx="9" fill="url(#qnight)"/>'
    for px, py, pr in ((nx + 44, ny + 10, 1.2), (nx + 62, ny + 20, 1), (nx + 54, ny + 46, 1.1), (nx + 70, ny + 8, 0.9)):
        body += f'<circle cx="{px:.1f}" cy="{py:.1f}" r="{pr}" fill="#fff" fill-opacity="0.8"/>'
    # Crescent from two circles, opening to the upper right like the app's.
    c1, r1 = (nx + 20, ny + 31), 13
    c2, r2 = (nx + 27, ny + 25), 11
    d = math.dist(c1, c2); a = (r1*r1 - r2*r2 + d*d) / (2*d); h = math.sqrt(r1*r1 - a*a)
    mx, my = c1[0] + a*(c2[0]-c1[0])/d, c1[1] + a*(c2[1]-c1[1])/d
    p1 = (mx + h*(c2[1]-c1[1])/d, my - h*(c2[0]-c1[0])/d); p2 = (mx - h*(c2[1]-c1[1])/d, my + h*(c2[0]-c1[0])/d)
    body += f'<circle cx="{c1[0]}" cy="{c1[1]}" r="{r1}" fill="#fff" fill-opacity="0.08"/>'
    body += f'<path d="M{p1[0]:.2f} {p1[1]:.2f} A{r1} {r1} 0 1 0 {p2[0]:.2f} {p2[1]:.2f} A{r2} {r2} 0 0 1 {p1[0]:.2f} {p1[1]:.2f} Z" fill="url(#qmoon)"/>'
    # The count: a big "3" as a stroke, with a short label line.
    tx, ty = nx + 50, ny + 30
    body += (f'<path d="M{tx-5} {ty-9} Q{tx} {ty-13} {tx+5} {ty-9} Q{tx+8} {ty-5} {tx+1} {ty-2} '
             f'Q{tx+9} {ty} {tx+5} {ty+6} Q{tx} {ty+10} {tx-5} {ty+6}" stroke="#fff" stroke-width="2.8" '
             f'fill="none" stroke-linecap="round" stroke-linejoin="round"/>')
    body += f'<rect x="{tx-6}" y="{ty+14}" width="18" height="3" rx="1.5" fill="#FFE18A" fill-opacity="0.8"/>'
    # Day beads: three made up, two still owed.
    by = ny + nh + 22
    for i in range(5):
        bx = sx + 14 + i * 14
        if i < 3:
            body += f'<circle cx="{bx}" cy="{by}" r="5.2" fill="#2FB872"/>'
            body += f'<path d="M{bx-2.3} {by} l1.6 1.7 l3 -3.3" stroke="#fff" stroke-width="1.4" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
        else:
            body += f'<circle cx="{bx}" cy="{by}" r="4.6" fill="none" stroke="#2FB872" stroke-opacity="0.55" stroke-width="1.2" stroke-dasharray="2 1.6"/>'
    body += lines(t, sx + 10, by + 16, (sw - 20, sw - 36), 8)
    body += lines(t, sx + 10, by + 40, (sw - 28, sw - 44), 8)
    body += sparkles([(48, 46, 7), (290, 58, 5), (176, 186, 4, '#E6B54A', 0.8)])
    return doc(t, defs, body)
scenes['qada'] = qada

# Prayer Times: the mosque clock with a gold bell for the azan, and a phone
# showing the next prayer's scene above the day's list, Maghrib next.
def bell(x, y, s, uid):
    defs = lg(f'{uid}bl', '#FFE28A', '#E39A1B', 0, 0, 1, 1) + lg(f'{uid}bc', '#E0991C', '#A86408')
    cup = 'M0 -22 C10 -22 15 -14 15 -4 C15 6 18 10 21 14 L-21 14 C-18 10 -15 6 -15 -4 C-15 -14 -10 -22 0 -22 Z'
    body = (f'<g transform="translate({x} {y}) scale({s}) rotate(-12)">'
            f'<circle cx="0" cy="19" r="6" fill="url(#{uid}bc)"/>'
            f'<path d="{cup}" transform="translate(1.5 3.5)" fill="#A8650C"/>'
            f'<circle cx="0" cy="-24" r="4" fill="#E9A92C"/>'
            f'<path d="{cup}" fill="url(#{uid}bl)"/>'
            f'<path d="M-9 -8 C-9 -14 -6 -17 -2 -18" stroke="#fff" stroke-opacity="0.65" stroke-width="3" fill="none" stroke-linecap="round"/>'
            f'<path d="M-16 9 L16 9" stroke="#fff" stroke-opacity="0.35" stroke-width="1.8" stroke-linecap="round"/></g>'
            f'<path d="M{x - 27*s:.1f} {y - 16*s:.1f} Q{x - 33*s:.1f} {y - 4*s:.1f} {x - 29*s:.1f} {y + 8*s:.1f} '
            f'M{x + 25*s:.1f} {y - 22*s:.1f} Q{x + 33*s:.1f} {y - 12*s:.1f} {x + 32*s:.1f} {y}" '
            f'stroke="#E6B54A" stroke-width="{2.8*s:.1f}" fill="none" stroke-linecap="round"/>')
    return defs, body

def prayer(t):
    pd, pb, (sx, sy, sw, sh) = phone(t, 190, 22, 90, 174, 'y')
    defs = pd + lg('ysky', '#7A3B8C', '#FF9A5A') + lg('ynow', '#45C98A', '#167049', 0, 0, 1, 1)
    body = art('Prayer', 26, 26, 160) + pb
    # The next prayer's card: Maghrib's sky, its tile, and the countdown.
    nx, ny, nw, nh = sx + 5, sy + 17, sw - 10, 54
    body += f'<rect x="{nx}" y="{ny}" width="{nw}" height="{nh}" rx="10" fill="url(#ysky)"/>'
    body += art('PrayerMaghrib', nx + 2, ny + 6, 40)
    body += f'<rect x="{nx+44}" y="{ny+14}" width="15" height="3.5" rx="1.75" fill="#fff" fill-opacity="0.65"/>'
    body += f'<rect x="{nx+44}" y="{ny+21}" width="20" height="5" rx="2.5" fill="#fff"/>'
    for i in range(3):
        body += f'<rect x="{nx+44+i*7.5}" y="{ny+31}" width="5.5" height="7" rx="1.8" fill="#FFE18A"/>'
    # The five prayers; Maghrib, the fourth, is highlighted.
    for i, name in enumerate(('PrayerFajr', 'PrayerDhuhr', 'PrayerAsr', 'PrayerMaghrib', 'PrayerIsha')):
        ry = ny + nh + 6 + i * 16
        on = i == 3
        if on:
            body += f'<rect x="{sx+4}" y="{ry}" width="{sw-8}" height="15" rx="6" fill="url(#ynow)"/>'
        body += art(name, sx + 7, ry + 0.5, 14)
        body += f'<rect x="{sx+25}" y="{ry+5.2}" width="{(16, 20, 14, 22, 15)[i]}" height="4.5" rx="2.25" fill="{"#FFFFFF" if on else t["line"]}"/>'
        body += f'<rect x="{sx+sw-21}" y="{ry+5.2}" width="13" height="4.5" rx="2.25" fill="{"#FFFFFF" if on else t["line2"]}" fill-opacity="{0.85 if on else 1}"/>'
    bd, bb = bell(157, 160, 0.85, 'y')
    body += bb
    body += sparkles([(42, 44, 7), (296, 60, 5), (74, 182, 4, '#E6B54A', 0.8)])
    return doc(t, defs + bd, body)
scenes['prayer'] = prayer

# Apple Watch: a watch showing the tracker ring, with Tasbih and Qibla beside it.
def watch(t):
    defs = lg('wstrap', '#3B4541', '#1C2220') + lg('wcase', '#6A7470', '#232A27', 0, 0, 1, 1)
    cx, cy, w, h = 160, 108, 92, 108
    x, y = cx - w / 2, cy - h / 2
    # Straps, case, crown and glass.
    body = (f'<rect x="{cx-34}" y="{y-44}" width="68" height="{h+88}" rx="18" fill="url(#wstrap)"/>'
            f'<rect x="{x+w-2}" y="{cy-22}" width="9" height="22" rx="4" fill="#A4ACA8"/>'
            f'<rect x="{x+w-2}" y="{cy+8}" width="6" height="18" rx="3" fill="#7E8682"/>'
            f'<rect x="{x+3}" y="{y+7}" width="{w}" height="{h}" rx="30" fill="#000" fill-opacity="0.22"/>'
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="30" fill="url(#wcase)"/>'
            f'<rect x="{x+7}" y="{y+7}" width="{w-14}" height="{h-14}" rx="24" fill="#05080A"/>')
    rd, rb = ring(cx, cy - 4, 25, 0.27, 'w', 8)
    defs += rd
    body += rb
    body += f'<rect x="{cx-12}" y="{cy-7}" width="24" height="5" rx="2.5" fill="#fff" fill-opacity="0.85"/>'
    body += f'<rect x="{cx-8}" y="{cy+1}" width="16" height="4" rx="2" fill="#fff" fill-opacity="0.45"/>'
    body += f'<rect x="{cx-20}" y="{cy+32}" width="40" height="5" rx="2.5" fill="#5ADB98" fill-opacity="0.8"/>'
    body += art('Tasbih', 34, 70, 84) + art('Qibla', 216, 66, 76)
    body += sparkles([(64, 52, 7), (274, 160, 5), (230, 40, 4, '#E6B54A', 0.8)])
    return doc(t, defs, body)
scenes['watch'] = watch

# Performance and bug fixes: a phone with a speed gauge near full and a list
# of ticked fixes, a gear on the left, and a lightning bolt and a fixed bug
# on the right.
def gear(cx, cy, R, r, teeth, hole, uid):
    """A cog with a darker copy below it for depth."""
    defs = lg(f'{uid}g', '#5ADB98', '#128A4E', 0, 0, 1, 1)
    pts = []
    for i in range(teeth * 4):
        a = math.radians(i * 360 / (teeth * 4) - 90)
        rad = R if i % 4 in (1, 2) else r
        pts.append(f'{cx + math.cos(a) * rad:.2f} {cy + math.sin(a) * rad:.2f}')
    path = 'M' + ' L'.join(pts) + ' Z'
    hole_path = f'M{cx + hole} {cy} A{hole} {hole} 0 1 0 {cx - hole} {cy} A{hole} {hole} 0 1 0 {cx + hole} {cy} Z'
    body = (f'<g transform="translate(0 5)"><path d="{path} {hole_path}" fill="#0C5C34" fill-rule="evenodd"/></g>'
            f'<path d="{path} {hole_path}" fill="url(#{uid}g)" fill-rule="evenodd"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{(r + hole) / 2:.1f}" fill="none" stroke="#fff" stroke-opacity="0.25" stroke-width="2"/>'
            f'<path d="M{cx - r * 0.7:.1f} {cy - r * 0.45:.1f} A{r * 0.85:.1f} {r * 0.85:.1f} 0 0 1 {cx - r * 0.1:.1f} {cy - r * 0.85:.1f}" '
            f'stroke="#fff" stroke-opacity="0.5" stroke-width="3" fill="none" stroke-linecap="round"/>')
    return defs, body

def bolt(x, y, s, uid):
    defs = lg(f'{uid}b', '#FFE68A', '#F2A20F', 0, 0, 1, 1)
    d = 'M14 0 L0 30 L12 30 L6 54 L28 20 L15 20 L22 0 Z'
    body = (f'<g transform="translate({x} {y}) scale({s})">'
            f'<path d="{d}" transform="translate(1.5 3.5)" fill="#B8700A"/>'
            f'<path d="{d}" fill="url(#{uid}b)" stroke="#FFF6CC" stroke-opacity="0.6" stroke-width="1" stroke-linejoin="round"/>'
            f'<path d="M14 4 L5 25" stroke="#fff" stroke-opacity="0.55" stroke-width="2.2" stroke-linecap="round"/></g>')
    return defs, body

def bug(cx, cy, s, uid, ink):
    """A ladybird-style bug with a check badge: fixed. `ink` colours its
    head and legs; the spots stay dark on the red shell."""
    defs = lg(f'{uid}u', '#FF8A78', '#D93A2B', 0, 0, 1, 1)
    legs = ''.join(f'<path d="M{cx + side * 12 * s:.1f} {cy + dy * s:.1f} l{side * 9 * s:.1f} {ly * s:.1f}" stroke="{ink}" '
                   f'stroke-width="{2.2 * s:.1f}" stroke-linecap="round"/>'
                   for side in (-1, 1) for dy, ly in ((-6, -4), (2, 0), (10, 5)))
    body = (legs +
            f'<path d="M{cx - 4 * s:.1f} {cy - 20 * s:.1f} q{-3 * s:.1f} {-7 * s:.1f} {-8 * s:.1f} {-9 * s:.1f} M{cx + 4 * s:.1f} {cy - 20 * s:.1f} '
            f'q{3 * s:.1f} {-7 * s:.1f} {8 * s:.1f} {-9 * s:.1f}" stroke="{ink}" stroke-width="{2 * s:.1f}" fill="none" stroke-linecap="round"/>'
            f'<circle cx="{cx}" cy="{cy - 16 * s:.1f}" r="{7 * s:.1f}" fill="{ink}"/>'
            f'<ellipse cx="{cx + 1.5 * s:.1f}" cy="{cy + 4 * s:.1f}" rx="{14 * s:.1f}" ry="{17 * s:.1f}" fill="#9E2418"/>'
            f'<ellipse cx="{cx}" cy="{cy + 2 * s:.1f}" rx="{14 * s:.1f}" ry="{17 * s:.1f}" fill="url(#{uid}u)"/>'
            f'<path d="M{cx} {cy - 14 * s:.1f} L{cx} {cy + 19 * s:.1f}" stroke="#7A1C12" stroke-width="{1.6 * s:.1f}"/>'
            + ''.join(f'<circle cx="{cx + dx * s:.1f}" cy="{cy + dy * s:.1f}" r="{2.8 * s:.1f}" fill="#3A2A28"/>'
                      for dx, dy in ((-7, -3), (7, -3), (-6, 9), (6, 9)))
            + f'<ellipse cx="{cx - 6 * s:.1f}" cy="{cy - 6 * s:.1f}" rx="{3 * s:.1f}" ry="{5 * s:.1f}" fill="#fff" fill-opacity="0.45"/>')
    kd, kb = check_badge(cx + 14 * s, cy + 15 * s, 8 * s, uid)
    return defs + kd, body + kb

def performance(t):
    pd, pb, (sx, sy, sw, sh) = phone(t, 112, 14, 96, 186, 'p')
    defs = pd + lg('parc', '#5ADB98', '#139454', 0, 0, 1, 0)
    body = pb
    # Speed gauge: a half ring filled most of the way, with the needle high.
    gx, gy, gr = sx + sw / 2, sy + 74, 28
    def at(deg, rad):
        a = math.radians(deg)
        return gx + math.cos(a) * rad, gy + math.sin(a) * rad
    x0, y0 = at(180, gr); x1, y1 = at(360, gr); xe, ye = at(180 + 150, gr)
    body += f'<path d="M{x0:.2f} {y0:.2f} A{gr} {gr} 0 0 1 {x1:.2f} {y1:.2f}" stroke="{t["line2"]}" stroke-width="8" fill="none" stroke-linecap="round"/>'
    body += f'<path d="M{x0:.2f} {y0:.2f} A{gr} {gr} 0 0 1 {xe:.2f} {ye:.2f}" stroke="url(#parc)" stroke-width="8" fill="none" stroke-linecap="round"/>'
    for deg in range(180, 361, 30):
        ax, ay = at(deg, gr - 9); bx, by = at(deg, gr - 13)
        body += f'<path d="M{ax:.2f} {ay:.2f} L{bx:.2f} {by:.2f}" stroke="{t["line"]}" stroke-width="1.6" stroke-linecap="round"/>'
    nx, ny = at(180 + 140, gr - 6)
    body += f'<path d="M{gx} {gy} L{nx:.2f} {ny:.2f}" stroke="{t["ink"]}" stroke-width="3" stroke-linecap="round"/>'
    body += f'<circle cx="{gx}" cy="{gy}" r="5" fill="{t["ink"]}"/><circle cx="{gx}" cy="{gy}" r="2" fill="#5ADB98"/>'
    # Ticked fixes below.
    for i in range(3):
        ry = gy + 22 + i * 18
        body += f'<circle cx="{sx + 15}" cy="{ry}" r="5" fill="#2FB872"/>'
        body += f'<path d="M{sx + 12.7} {ry} l1.6 1.7 l3 -3.3" stroke="#fff" stroke-width="1.4" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
        body += lines(t, sx + 26, ry - 2.5, (sw - 40 - i * 8,), 8)
    gd, gb = gear(70, 116, 30, 23, 8, 9, 'pg')
    bd, bb = bolt(222, 40, 1.15, 'pb')
    ud, ub = bug(254, 146, 1.1, 'pu', '#3A2A28' if t is THEMES['light'] else '#A88A82')
    defs += gd + bd + ud
    body += gb + bb + ub
    body += sparkles([(52, 58, 7), (290, 100, 5), (96, 176, 4, '#E6B54A', 0.8)])
    return doc(t, defs, body)
scenes['performance'] = performance

# --- 2.1 ---

def vibration(x, y, h, side, c='#E6B54A'):
    """Two short zigzags beside something that buzzes; side is -1 (left) or 1 (right)."""
    out = ''
    for i, off in enumerate((6, 13)):
        px = x + side * off
        pts = ' '.join(f'{px + side * (2.2 if k % 2 else -2.2):.1f} {y - h/2 + k * h/4:.1f}' for k in range(5))
        out += f'<polyline points="{pts}" stroke="{c}" stroke-opacity="{0.95 - i*0.35}" stroke-width="2.6" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
    return out

# Haid & Nifas: the rose tracker art, its calendar, and the teal ghusl drops.
def haid(t):
    body = art('HaidCalendar', 188, 18, 96) + art('Haid', 46, 18, 168) + art('Ghusl', 206, 112, 74)
    body += sparkles([(48, 52, 7), (296, 112, 5), (166, 186, 4, '#E6B54A', 0.8)])
    return doc(t, '', body)
scenes['haid'] = haid

# Quran notes: the open mushaf, with the green spiral notepad and its pencil in front.
def notes(t):
    body = art('Quran', 22, 22, 160) + art('NoteAdd', 168, 52, 124)
    body += sparkles([(44, 52, 7), (286, 46, 5), (150, 186, 4, '#E6B54A', 0.8)])
    return doc(t, '', body)
scenes['notes'] = notes

# Continue reading: a closed mushaf with its ribbon, and a phone showing the
# "continue where you stopped" card with a resume arrow and progress.
def continue_reading(t):
    pd, pb, (sx, sy, sw, sh) = phone(t, 186, 22, 90, 174, 'cr')
    defs = pd + lg('crcard', '#45C98A', '#167049', 0, 0, 1, 1)
    body = art('QuranClosed', 28, 40, 132) + art('Bookmark', 120, 36, 46) + pb
    # The resume card.
    cx, cy, cw, ch = sx + 5, sy + 18, sw - 10, 62
    body += f'<rect x="{cx}" y="{cy}" width="{cw}" height="{ch}" rx="10" fill="url(#crcard)"/>'
    body += art('QuranClosed', cx + 2, cy + 4, 34)
    body += f'<rect x="{cx+38}" y="{cy+11}" width="16" height="4" rx="2" fill="#fff" fill-opacity="0.65"/>'
    body += f'<rect x="{cx+38}" y="{cy+19}" width="22" height="5" rx="2.5" fill="#fff"/>'
    # Progress through the surah, about two thirds.
    body += f'<rect x="{cx+8}" y="{cy+44}" width="{cw-36}" height="5" rx="2.5" fill="#fff" fill-opacity="0.3"/>'
    body += f'<rect x="{cx+8}" y="{cy+44}" width="{(cw-36)*0.66:.1f}" height="5" rx="2.5" fill="#FFE18A"/>'
    # Resume button.
    bx, by = cx + cw - 14, cy + 46
    body += f'<circle cx="{bx}" cy="{by}" r="9" fill="#fff"/>'
    body += f'<path d="M{bx-3.5} {by} L{bx+3.5} {by} M{bx+0.5} {by-3} L{bx+3.5} {by} L{bx+0.5} {by+3}" stroke="#167049" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
    # Ayah rows below, the last one read marked.
    for i in range(4):
        ry = cy + ch + 14 + i * 20
        body += f'<circle cx="{sx+14}" cy="{ry}" r="5" fill="none" stroke="{t["line"]}" stroke-width="1.5"/>'
        body += lines(t, sx + 24, ry - 4, (sw - 36 - (i % 2) * 10, sw - 48), 7, 3.5)
    body += f'<rect x="{sx+4}" y="{cy+ch+14+2*20-9}" width="3" height="18" rx="1.5" fill="#E6B54A"/>'
    body += sparkles([(44, 48, 7), (296, 70, 5), (150, 188, 4, '#E6B54A', 0.8)])
    return doc(t, defs, body)
scenes['continue'] = continue_reading

# Watch complications: a watch face with the next prayer's scene and countdown
# in the middle and the day's five prayers along the bottom, the mosque clock beside it.
def complications(t):
    defs = lg('cstrap', '#3B4541', '#1C2220') + lg('ccase', '#6A7470', '#232A27', 0, 0, 1, 1)
    cx, cy, w, h = 196, 108, 104, 120
    x, y = cx - w / 2, cy - h / 2
    body = art('Prayer', 22, 50, 112)
    body += (f'<rect x="{cx-38}" y="{y-40}" width="76" height="{h+80}" rx="20" fill="url(#cstrap)"/>'
             f'<rect x="{x+w-2}" y="{cy-24}" width="9" height="24" rx="4" fill="#A4ACA8"/>'
             f'<rect x="{x+w-2}" y="{cy+8}" width="6" height="20" rx="3" fill="#7E8682"/>'
             f'<rect x="{x+3}" y="{y+7}" width="{w}" height="{h}" rx="32" fill="#000" fill-opacity="0.22"/>'
             f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="32" fill="url(#ccase)"/>'
             f'<rect x="{x+7}" y="{y+7}" width="{w-14}" height="{h-14}" rx="26" fill="#05080A"/>')
    # Time across the top.
    body += f'<rect x="{cx-16}" y="{y+18}" width="32" height="7" rx="3.5" fill="#fff" fill-opacity="0.9"/>'
    # Next prayer: Maghrib's scene inside a countdown ring.
    rd, rb = ring(cx - 18, cy - 4, 17, 0.7, 'c', 4)
    defs += rd
    body += rb + art('PrayerMaghrib', cx - 32, cy - 18, 28)
    body += f'<rect x="{cx+6}" y="{cy-10}" width="26" height="5" rx="2.5" fill="#fff" fill-opacity="0.9"/>'
    body += f'<rect x="{cx+6}" y="{cy-1}" width="20" height="4" rx="2" fill="#5ADB98" fill-opacity="0.85"/>'
    body += f'<rect x="{cx+6}" y="{cy+7}" width="14" height="4" rx="2" fill="#fff" fill-opacity="0.4"/>'
    # The day's five prayers.
    for i, name in enumerate(('PrayerFajr', 'PrayerDhuhr', 'PrayerAsr', 'PrayerMaghrib', 'PrayerIsha')):
        px = cx - 38 + i * 16
        if i == 3:
            body += f'<rect x="{px-1.5}" y="{cy+22}" width="16" height="22" rx="5" fill="#2FB872" fill-opacity="0.35"/>'
        body += art(name, px, cy + 24, 13)
        body += f'<rect x="{px+2}" y="{cy+38}" width="9" height="3" rx="1.5" fill="#fff" fill-opacity="{0.9 if i == 3 else 0.4}"/>'
    body += sparkles([(48, 44, 7), (296, 150, 5), (120, 186, 4, '#E6B54A', 0.8)])
    return doc(t, defs, body)
scenes['complications'] = complications

# Tasbih vibrate: the beads, and a counter card at its full ring with a tick,
# buzzing at the chosen count.
def vibrate(t):
    cd, cb = card(t, 202, 82, 74, 74, 'v', 18)
    rd, rb = ring(239, 119, 22, 0.999, 'v', 8)
    kd, kb = check_badge(239, 119, 9, 'v')
    body = art('Tasbih', 40, 10, 176) + cb + rb + kb
    body += vibration(202, 119, 34, -1) + vibration(276, 119, 34, 1)
    body += sparkles([(52, 54, 7), (292, 56, 5), (232, 186, 4, '#E6B54A', 0.8)])
    return doc(t, cd + rd + kd, body)
scenes['vibrate'] = vibrate

def placeholder(t):
    """Shown while a page's hosted illustration loads: the same backdrop and phone as the
    pages, with skeleton content, so the swap to the real art is calm. Nothing feature-specific."""
    defs, body, (sx, sy, sw, sh) = phone(t, 117, 34, 86, 160, 'ph')
    # Skeleton screen: a hero block and rows.
    body += f'<rect x="{sx + 5}" y="{sy + 16}" width="{sw - 10}" height="44" rx="9" fill="{t["line2"]}"/>'
    body += f'<circle cx="{sx + 22}" cy="{sy + 38}" r="10" fill="{t["line"]}"/>'
    body += lines(t, sx + 38, sy + 32, (sw - 50, sw - 62), 8)
    for i in range(3):
        ry = sy + 74 + i * 22
        body += f'<rect x="{sx + 5}" y="{ry - 7}" width="14" height="14" rx="4" fill="{t["line"]}"/>'
        body += lines(t, sx + 24, ry - 4, (sw - 34 - i * 6, sw - 46 - i * 4), 7, 3.5)
    # Two floating cards either side.
    for uid, x, y, w, h in (('pl', 34, 70, 62, 54), ('pr', 224, 108, 62, 54)):
        cd, cb = card(t, x, y, w, h, uid)
        defs += cd
        body += cb
        body += f'<rect x="{x + 9}" y="{y + 10}" width="16" height="16" rx="5" fill="{t["line"]}"/>'
        body += lines(t, x + 9, y + 33, (w - 18, w - 30), 8)
    body += sparkles([(60, 50, 6, '#E6B54A', 0.55), (270, 74, 5, '#E6B54A', 0.55), (210, 186, 4, '#E6B54A', 0.45)])
    return doc(t, defs, body)
scenes['placeholder'] = placeholder

os.makedirs(OUT, exist_ok=True)
for name, make in scenes.items():
    for theme, t in THEMES.items():
        with open(f'{OUT}/whatsnew_{name}_{theme}.svg', 'w') as f:
            f.write(make(t))
print('wrote', len(scenes) * len(THEMES), 'files to', OUT)
