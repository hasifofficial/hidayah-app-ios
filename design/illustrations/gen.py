import math
def shadow(cx=60, cy=108, rx=38, ry=6):
    return f'''<radialGradient id="sh" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="#000" stop-opacity="0.28"/><stop offset="1" stop-color="#000" stop-opacity="0"/></radialGradient>''', f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="url(#sh)"/>'
def lg(id, c1, c2, x1=0, y1=0, x2=0, y2=1):
    return f'<linearGradient id="{id}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="{c1}"/><stop offset="1" stop-color="{c2}"/></linearGradient>'
def svg(defs, body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="120" height="120" viewBox="0 0 120 120"><defs>{defs}</defs>{body}</svg>'

out = {}
# Quran: open book on a rehal
sd, se = shadow(60, 108, 34, 5)
defs = sd + lg('wood', '#C98A4E', '#7A4520') + lg('cover', '#38B47A', '#156447') + lg('pl', '#FFFDF6', '#E9DDBF', 0, 0, 1, 0) + lg('pr', '#EFE3C6', '#FFFCF2', 0, 0, 1, 0) + lg('gold', '#F3CF6A', '#C08A1E')
body = se
for a in (38, -38):
    body += f'<rect x="55" y="60" width="10" height="50" rx="3" fill="url(#wood)" transform="rotate({a} 60 86)"/>'
body += '<path d="M10 46 Q36 37 60 50 Q84 37 110 46 L110 86 Q84 77 60 90 Q36 77 10 86 Z" fill="url(#cover)"/>'
body += '<path d="M14 45 Q38 36 60 49 L60 86 Q38 74 14 82 Z" fill="#DCCBA4"/><path d="M106 45 Q82 36 60 49 L60 86 Q82 74 106 82 Z" fill="#DCCBA4"/>'
body += '<path d="M16 41 Q38 32 60 45 L60 82 Q38 70 16 78 Z" fill="url(#pl)"/><path d="M104 41 Q82 32 60 45 L60 82 Q82 70 104 78 Z" fill="url(#pr)"/>'
for dy in (0, 7, 14, 21):
    body += f'<path d="M24 {50+dy} Q40 {43+dy} 54 {52+dy}" stroke="#C7B48A" stroke-width="1.8" fill="none" stroke-linecap="round"/>'
    body += f'<path d="M96 {50+dy} Q80 {43+dy} 66 {52+dy}" stroke="#C7B48A" stroke-width="1.8" fill="none" stroke-linecap="round"/>'
body += '<path d="M60 45 L60 82" stroke="#BFAE86" stroke-width="1.2"/>'
body += '<path d="M57.5 80 L57.5 98 L60.25 94.5 L63 98 L63 80 Z" fill="url(#gold)"/>'
body += '<path d="M12 47 Q36 38.5 60 51" stroke="#fff" stroke-opacity="0.35" stroke-width="1.2" fill="none"/>'
out['Quran'] = svg(defs, body)

# Mathurat: sunrise over hills
sd, se = shadow(60, 108, 40, 5)
defs = sd + '<radialGradient id="sun" cx="40%" cy="35%" r="65%"><stop offset="0" stop-color="#FFF1B8"/><stop offset="0.45" stop-color="#FFC23A"/><stop offset="1" stop-color="#F27A12"/></radialGradient>' + lg('hb', '#A5E8C4', '#5CC593') + lg('hf', '#3FBF82', '#17714B') + lg('cl', '#FFFFFF', '#DCE8F5')
body = se
c = (60, 66)
for th in (180, 150, 120, 90, 60, 30, 0):
    r = math.radians(th); x1, y1 = c[0]+math.cos(r)*37, c[1]-math.sin(r)*37; x2, y2 = c[0]+math.cos(r)*47, c[1]-math.sin(r)*47
    body += f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="#FFB43A" stroke-width="5.5" stroke-linecap="round"/>'
body += '<circle cx="60" cy="66" r="30" fill="url(#sun)"/><ellipse cx="50" cy="52" rx="9" ry="5" fill="#fff" fill-opacity="0.45" transform="rotate(-30 50 52)"/>'
body += '<path d="M8 82 Q46 60 86 74 Q100 78 112 72 L112 98 L8 98 Z" fill="url(#hb)"/>'
body += '<path d="M6 88 Q36 70 66 84 Q90 96 114 82 L114 100 Q60 112 6 100 Z" fill="url(#hf)"/>'
body += '<path d="M10 86 Q36 72 62 82" stroke="#fff" stroke-opacity="0.35" stroke-width="1.5" fill="none" stroke-linecap="round"/>'
body += '<g><circle cx="84" cy="40" r="8" fill="url(#cl)"/><circle cx="94" cy="36" r="10" fill="url(#cl)"/><circle cx="104" cy="41" r="7" fill="url(#cl)"/><rect x="80" y="40" width="30" height="8" rx="4" fill="url(#cl)"/></g>'
out['Mathurat'] = svg(defs, body)

# Tasbih: loop of beads with a gold tassel
sd, se = shadow(60, 112, 30, 4)
defs = sd + '<radialGradient id="bead" cx="35%" cy="30%" r="75%"><stop offset="0" stop-color="#B9FFF0"/><stop offset="0.35" stop-color="#2FC7A9"/><stop offset="1" stop-color="#0B5F55"/></radialGradient>' + '<radialGradient id="gb" cx="35%" cy="30%" r="75%"><stop offset="0" stop-color="#FFF4C4"/><stop offset="0.4" stop-color="#E9B840"/><stop offset="1" stop-color="#8E5F10"/></radialGradient>' + lg('tas', '#F2C756', '#A9740F')
body = se
cx, cy, R = 60, 50, 31
body += f'<circle cx="{cx}" cy="{cy}" r="{R}" fill="none" stroke="#0E6E62" stroke-width="1.5"/>'
body += '<path d="M60 81 L60 90" stroke="#8E5F10" stroke-width="2"/>'
n = 16
for i in range(n):
    a = math.radians(90 + i*360/n)
    if i == 0: continue
    x, y = cx + math.cos(a)*R, cy + math.sin(a)*R
    body += f'<circle cx="{x:.1f}" cy="{y:.1f}" r="7.2" fill="url(#bead)"/>'
body += '<ellipse cx="60" cy="86" rx="6.5" ry="8" fill="url(#gb)"/>'
body += '<path d="M55 94 L65 94 L71 113 Q60 116 49 113 Z" fill="url(#tas)"/>'
for x in (54, 58, 62, 66):
    body += f'<path d="M60 96 L{x + (x-60)*0.4:.1f} 112" stroke="#8E5F10" stroke-opacity="0.45" stroke-width="1"/>'
body += '<rect x="54" y="92.5" width="12" height="4" rx="2" fill="url(#gb)"/>'
out['Tasbih'] = svg(defs, body)

# Qibla: pocket compass with a needle pointing to the Kaaba
sd, se = shadow(60, 110, 36, 5)
defs = sd + lg('rim', '#F8DC86', '#B47C14') + lg('bev', '#A9720F', '#F4D274') + '<radialGradient id="face" cx="40%" cy="35%" r="70%"><stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#DCE4EC"/></radialGradient>' + lg('nn', '#47D093', '#137049') + lg('ns', '#D3D9DF', '#8A96A2') + lg('kb', '#3A3A3A', '#0E0E0E')
body = se
body += '<circle cx="60" cy="14" r="7" fill="none" stroke="url(#rim)" stroke-width="4"/>'
body += '<circle cx="60" cy="62" r="44" fill="url(#rim)"/><circle cx="60" cy="62" r="38.5" fill="url(#bev)"/><circle cx="60" cy="62" r="35" fill="url(#face)"/>'
for k in range(12):
    a = math.radians(k*30); r1 = 30 if k % 3 == 0 else 32; 
    body += f'<line x1="{60+math.sin(a)*r1:.1f}" y1="{62-math.cos(a)*r1:.1f}" x2="{60+math.sin(a)*34:.1f}" y2="{62-math.cos(a)*34:.1f}" stroke="#9AA6B2" stroke-width="{2.2 if k%3==0 else 1.2}" stroke-linecap="round"/>'
ang = 40
body += f'<g transform="rotate({ang} 60 62)"><path d="M60 43 L65.5 62 L54.5 62 Z" fill="url(#nn)"/><path d="M60 84 L65.5 62 L54.5 62 Z" fill="url(#ns)"/><path d="M60 43 L60 62 L54.5 62 Z" fill="#fff" fill-opacity="0.18"/></g>'
body += '<circle cx="60" cy="62" r="4.5" fill="url(#rim)"/>'
a = math.radians(ang); kx, ky = 60 + math.sin(a)*25, 62 - math.cos(a)*25
body += f'<g transform="translate({kx:.1f} {ky:.1f})"><rect x="-6" y="-6" width="12" height="12" rx="1.5" fill="url(#kb)"/><rect x="-6" y="-3" width="12" height="2.2" fill="#E2B13C"/></g>'
body += '<path d="M32 46 A32 32 0 0 1 58 30" stroke="#fff" stroke-opacity="0.8" stroke-width="3" fill="none" stroke-linecap="round"/>'
out['Qibla'] = svg(defs, body)

# Tracker: clipboard checklist with a check badge
sd, se = shadow(58, 110, 34, 5)
defs = sd + lg('board', '#A78BFF', '#6A45E0') + lg('paper', '#FFFFFF', '#ECE7FF') + lg('clip', '#EEF1F5', '#A9B2BF') + lg('ok', '#5ADB98', '#139454') + lg('okb', '#58D894', '#178F55')
body = se
body += '<rect x="20" y="24" width="68" height="82" rx="13" fill="#4B2BB0"/><rect x="20" y="20" width="68" height="82" rx="13" fill="url(#board)"/>'
body += '<rect x="28" y="32" width="52" height="62" rx="7" fill="url(#paper)"/>'
body += '<rect x="41" y="13" width="26" height="13" rx="5.5" fill="url(#clip)"/><circle cx="54" cy="19" r="2.5" fill="#8C96A4"/>'
for i, y in enumerate((46, 62, 78)):
    if i < 2:
        body += f'<circle cx="38" cy="{y}" r="5.5" fill="url(#ok)"/><path d="M35.3 {y} l2 2.2 l3.6 -4" stroke="#fff" stroke-width="1.8" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
        body += f'<rect x="48" y="{y-2.5}" width="24" height="5" rx="2.5" fill="#CFC6EE"/>'
    else:
        body += f'<circle cx="38" cy="{y}" r="5" fill="none" stroke="#B6ABE2" stroke-width="1.8"/><rect x="48" y="{y-2.5}" width="18" height="5" rx="2.5" fill="#DDD7F3"/>'
body += '<circle cx="88" cy="92" r="17" fill="#fff"/><circle cx="88" cy="92" r="14" fill="url(#okb)"/><path d="M81.5 92 l4.5 4.8 l8 -9" stroke="#fff" stroke-width="3.4" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
body += '<path d="M24 34 Q24 24 34 24 L60 24" stroke="#fff" stroke-opacity="0.35" stroke-width="2" fill="none" stroke-linecap="round"/>'
out['Tracker'] = svg(defs, body)

# All: four little tiles in the features' colours
sd, se = shadow(60, 108, 38, 5)
cols = [('#4FD08F', '#1D8A58', '#13603D'), ('#FFCB5C', '#F08A1C', '#B4600B'), ('#5FE0C8', '#139A85', '#0B6457'), ('#A78BFF', '#6A45E0', '#4B2BB0')]
defs = sd + ''.join(lg(f't{i}', a, b) for i, (a, b, _) in enumerate(cols))
body = se
for i, (x, y) in enumerate([(22, 20), (62, 20), (22, 60), (62, 60)]):
    body += f'<rect x="{x}" y="{y+5}" width="36" height="36" rx="10" fill="{cols[i][2]}"/><rect x="{x}" y="{y}" width="36" height="36" rx="10" fill="url(#t{i})"/>'
    body += f'<path d="M{x+6} {y+14} Q{x+6} {y+6} {x+14} {y+6} L{x+24} {y+6}" stroke="#fff" stroke-opacity="0.5" stroke-width="2.4" fill="none" stroke-linecap="round"/>'
out['All'] = svg(defs, body)


def star8(cx, cy, r, fill):
    # Rub el Hizb: two overlapping squares
    pts = []
    for rot in (0, 45):
        corners = []
        for k in range(4):
            a = math.radians(rot + 45 + k*90)
            corners.append(f"{cx + math.cos(a)*r:.2f},{cy + math.sin(a)*r:.2f}")
        pts.append(f'<polygon points="{" ".join(corners)}" fill="{fill}"/>')
    return ''.join(pts)

# Bookmark: a red ribbon with a gold star
sd, se = shadow(62, 110, 30, 4)
defs = sd + lg('rib', '#FF6B63', '#B8232B', 0, 0, 1, 1) + lg('gold', '#F6D77A', '#C08A1E')
body = se
rib = 'M{x0} 14 Q{x0} 9 {x1} 9 L{x2} 9 Q{x3} 9 {x3} 14 L{x3} 106 L{xm} 86 L{x0} 106 Z'
body += f'<path d="{rib.format(x0=40, x1=45, x2=83, x3=88, xm=64)}" fill="#7E141B"/>'
body += f'<path d="{rib.format(x0=34, x1=39, x2=77, x3=82, xm=58)}" fill="url(#rib)"/>'
body += '<path d="M40 14 L40 92" stroke="#fff" stroke-opacity="0.35" stroke-width="3" stroke-linecap="round"/>'
body += star8(58, 44, 14, '#E9BF4C') + '<circle cx="58" cy="44" r="5.5" fill="#B8232B"/>'
body += '<path d="M34 20 L82 20" stroke="#7E141B" stroke-opacity="0.25" stroke-width="2"/>'
out['Bookmark'] = svg(defs, body)

# Closed Quran: green cover with a gold frame and star, readable when small
sd, se = shadow(60, 110, 32, 4)
defs = sd + lg('cov', '#3FC283', '#13623F', 0, 0, 1, 1) + lg('pg', '#FFFBEF', '#E3D3AE', 0, 0, 1, 0) + lg('gold', '#F6D77A', '#C08A1E')
body = se
body += '<rect x="32" y="20" width="62" height="86" rx="7" fill="url(#pg)"/>'
for y in (30, 50, 70, 90):
    body += f'<path d="M90 {y} L93 {y}" stroke="#CDBB92" stroke-width="1"/>'
body += '<rect x="24" y="12" width="64" height="88" rx="7" fill="url(#cov)"/>'
body += '<rect x="24" y="12" width="10" height="88" rx="5" fill="#0F5537" fill-opacity="0.45"/>'
body += '<rect x="40" y="22" width="40" height="68" rx="4" fill="none" stroke="url(#gold)" stroke-width="2.5"/>'
body += star8(60, 56, 12, '#E9BF4C') + '<circle cx="60" cy="56" r="5" fill="#1D7A50"/>'
body += '<path d="M38 16 L84 16" stroke="#fff" stroke-opacity="0.35" stroke-width="2" stroke-linecap="round"/>'
out['QuranClosed'] = svg(defs, body)

# Evening Mathurat: crescent moon and stars over dusky hills
sd, se = shadow(60, 108, 40, 5)
defs = sd + lg('moon', '#FFF0B0', '#F2B437', 0, 0, 1, 1) + lg('eb', '#7E8FD6', '#4A5BA8') + lg('ef', '#2F9A70', '#124D36')
body = se
# crescent from two circles
c1, r1, c2, r2 = (58, 50), 26, (70, 42), 22
d = math.dist(c1, c2); a = (r1*r1 - r2*r2 + d*d) / (2*d); h = math.sqrt(r1*r1 - a*a)
mx, my = c1[0] + a*(c2[0]-c1[0])/d, c1[1] + a*(c2[1]-c1[1])/d
p1 = (mx + h*(c2[1]-c1[1])/d, my - h*(c2[0]-c1[0])/d); p2 = (mx - h*(c2[1]-c1[1])/d, my + h*(c2[0]-c1[0])/d)
body += f'<path d="M{p1[0]:.2f} {p1[1]:.2f} A{r1} {r1} 0 1 0 {p2[0]:.2f} {p2[1]:.2f} A{r2} {r2} 0 0 1 {p1[0]:.2f} {p1[1]:.2f} Z" fill="url(#moon)"/>'
def sparkle(x, y, r, c):
    return f'<path d="M{x} {y-r} Q{x} {y} {x+r} {y} Q{x} {y} {x} {y+r} Q{x} {y} {x-r} {y} Q{x} {y} {x} {y-r} Z" fill="{c}"/>'
body += sparkle(92, 28, 7, '#FFE48A') + sparkle(100, 52, 4.5, '#FFF3C4') + sparkle(22, 34, 5, '#FFF3C4') + sparkle(84, 62, 3.5, '#FFE48A')
body += '<path d="M8 82 Q46 60 86 74 Q100 78 112 72 L112 98 L8 98 Z" fill="url(#eb)"/>'
body += '<path d="M6 88 Q36 70 66 84 Q90 96 114 82 L114 100 Q60 112 6 100 Z" fill="url(#ef)"/>'
body += '<path d="M10 86 Q36 72 62 82" stroke="#fff" stroke-opacity="0.3" stroke-width="1.5" fill="none" stroke-linecap="round"/>'
out['MathuratEvening'] = svg(defs, body)


# Calendar: a desk calendar with gold rings and a ticked day
sd, se = shadow(60, 110, 36, 5)
defs = sd + lg('calh', '#45C98A', '#167049') + lg('calb', '#FFFFFF', '#E9EEF2') + lg('gold', '#F6D77A', '#C08A1E') + lg('ok', '#5ADB98', '#139454')
body = se
body += '<rect x="18" y="26" width="84" height="80" rx="13" fill="#B9C3CC"/><rect x="18" y="22" width="84" height="80" rx="13" fill="url(#calb)"/>'
body += '<path d="M18 35 Q18 22 31 22 L89 22 Q102 22 102 35 L102 44 L18 44 Z" fill="url(#calh)"/>'
for x in (40, 80):
    body += f'<rect x="{x-3.5}" y="12" width="7" height="18" rx="3.5" fill="url(#gold)"/>'
for r in range(3):
    for c in range(4):
        x, y = 32 + c*19, 56 + r*15
        if (r, c) == (1, 2):
            body += f'<circle cx="{x}" cy="{y}" r="7.5" fill="url(#ok)"/><path d="M{x-3.5} {y} l2.5 2.6 l4.5 -5" stroke="#fff" stroke-width="2.2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
        else:
            body += f'<rect x="{x-5}" y="{y-3.5}" width="10" height="7" rx="3" fill="#D3DAE1"/>'
body += '<path d="M24 32 Q24 27 30 27 L60 27" stroke="#fff" stroke-opacity="0.4" stroke-width="2" fill="none" stroke-linecap="round"/>'
out['Calendar'] = svg(defs, body)

# Search: a magnifying glass with a gold rim
sd, se = shadow(62, 110, 34, 5)
defs = sd + lg('rimg', '#F8DC86', '#B47C14', 0, 0, 1, 1) + '<radialGradient id="lens" cx="35%" cy="30%" r="80%"><stop offset="0" stop-color="#E8FFF4"/><stop offset="1" stop-color="#8FD9B5"/></radialGradient>' + lg('hdl', '#2FA36C', '#0F5537', 0, 0, 1, 1)
body = se
body += '<g transform="rotate(45 50 50)"><rect x="86" y="41" width="30" height="18" rx="8" fill="url(#hdl)"/><rect x="78" y="43.5" width="12" height="13" rx="3" fill="url(#rimg)"/><rect x="92" y="44" width="20" height="3" rx="1.5" fill="#fff" fill-opacity="0.3"/></g>'
body += '<circle cx="50" cy="50" r="32" fill="url(#rimg)"/><circle cx="50" cy="50" r="25" fill="url(#lens)"/>'
body += '<path d="M33 44 A18 18 0 0 1 46 31" stroke="#fff" stroke-opacity="0.9" stroke-width="4.5" fill="none" stroke-linecap="round"/><circle cx="31" cy="53" r="2.4" fill="#fff" fill-opacity="0.8"/>'
out['Search'] = svg(defs, body)

# Kaaba: seen from the left, so the door wall faces you and the Black Stone
# (Hajar Aswad) shows in its silver frame on the corner left of the door
sd, se = shadow(60, 108, 40, 5)
defs = sd + lg('kf', '#2E2E2E', '#0B0B0B') + lg('ks', '#1B1B1B', '#050505') + lg('kt', '#4A4A4A', '#2A2A2A', 0, 0, 1, 0) + lg('gold', '#F6D77A', '#C08A1E') + lg('golds', '#D9B456', '#8E6312') + lg('door', '#F3CF6A', '#A9740F') + lg('silver', '#F4F6F8', '#9AA3AD', 0, 0, 1, 1) + '<radialGradient id="stone" cx="40%" cy="35%" r="70%"><stop offset="0" stop-color="#5A4A44"/><stop offset="1" stop-color="#1C1412"/></radialGradient>'
body = se
# faces: left side, front (the door wall), top
body += '<path d="M20 26 L44 36 L44 104 L20 94 Z" fill="url(#ks)"/>'
body += '<path d="M44 36 L100 36 L100 104 L44 104 Z" fill="url(#kf)"/>'
body += '<path d="M20 26 L76 26 L100 36 L44 36 Z" fill="url(#kt)"/>'
# gold band (hizam) on the side and front
body += '<path d="M20 38 L44 48 L44 57 L20 47 Z" fill="url(#golds)"/>'
body += '<rect x="44" y="48" width="56" height="9" fill="url(#gold)"/>'
for x in range(48, 98, 6):
    body += f'<rect x="{x}" y="51" width="3.5" height="3" rx="1" fill="#8E5F10" fill-opacity="0.45"/>'
for i in range(3):
    x = 24 + i * 6.5
    y = 40.2 + i * 2.7
    body += f'<path d="M{x} {y} L{x+3.5} {y+1.4} L{x+3.5} {y+4.4} L{x} {y+3} Z" fill="#5E3F08" fill-opacity="0.45"/>'
# door, raised on the front wall toward the Black Stone corner
body += '<rect x="51" y="62" width="13" height="28" rx="2" fill="url(#door)"/>'
body += '<rect x="53.5" y="65" width="8" height="22" rx="1.2" fill="none" stroke="#8E5F10" stroke-opacity="0.55" stroke-width="1"/>'
body += '<path d="M57.5 65 L57.5 87" stroke="#8E5F10" stroke-opacity="0.55" stroke-width="1"/>'
# the Black Stone in its silver frame, on the corner and a little lower
body += '<ellipse cx="44" cy="83" rx="3.6" ry="4.8" fill="url(#silver)"/>'
body += '<ellipse cx="44" cy="83.4" rx="2" ry="2.9" fill="url(#stone)"/>'
# a soft highlight on the front edge
body += '<path d="M46 38 L98 38" stroke="#fff" stroke-opacity="0.18" stroke-width="1.5" stroke-linecap="round"/>'
out['Kaaba'] = svg(defs, body)

# Rakaat: a prayer mat with a mihrab arch and a badge counting rakaat
sd, se = shadow(60, 110, 36, 5)
defs = sd + lg('mat', '#3FC283', '#13623F', 0, 0, 1, 1) + lg('gold', '#F6D77A', '#C08A1E') + lg('arch', '#1D7A50', '#0F5537') + lg('okb', '#58D894', '#178F55')
body = se
body += '<rect x="26" y="16" width="62" height="90" rx="7" fill="#0F4E33"/><rect x="26" y="12" width="62" height="90" rx="7" fill="url(#mat)"/>'
body += '<rect x="32" y="18" width="50" height="78" rx="4" fill="none" stroke="url(#gold)" stroke-width="2.5"/>'
body += '<path d="M40 60 L40 40 Q40 30 57 22 Q74 30 74 40 L74 60 Z" fill="url(#arch)"/>'
body += '<path d="M40 60 L40 40 Q40 30 57 22 Q74 30 74 40 L74 60" fill="none" stroke="url(#gold)" stroke-width="1.8"/>'
body += star8(57, 44, 6, '#E9BF4C')
for x in range(30, 86, 6):
    body += f'<path d="M{x} 102 L{x} 108" stroke="#C08A1E" stroke-width="1.6" stroke-linecap="round"/>'
body += '<path d="M30 70 L84 70 M30 76 L84 76" stroke="#fff" stroke-opacity="0.18" stroke-width="1.5"/>'
body += '<path d="M30 20 Q30 15 36 15 L60 15" stroke="#fff" stroke-opacity="0.35" stroke-width="2" fill="none" stroke-linecap="round"/>'
body += '<circle cx="88" cy="90" r="17" fill="#fff"/><circle cx="88" cy="90" r="14" fill="url(#okb)"/>'
for i, (dx, dy) in enumerate([(-4.5, -4.5), (4.5, -4.5), (-4.5, 4.5), (4.5, 4.5)]):
    if i < 3:
        body += f'<circle cx="{88+dx}" cy="{90+dy}" r="3" fill="#fff"/>'
    else:
        body += f'<circle cx="{88+dx}" cy="{90+dy}" r="2.4" fill="none" stroke="#fff" stroke-width="1.4"/>'
out['Rakaat'] = svg(defs, body)

# Qada: a bowl of dates under a crescent, with a badge ticking off a fast
sd, se = shadow(58, 110, 38, 5)
defs = sd + lg('moon', '#FFF0B0', '#F2B437', 0, 0, 1, 1) + lg('bowl', '#3FC283', '#13623F') + lg('rim', '#F6D77A', '#C08A1E') + lg('date', '#B5652E', '#5E2A10', 0, 0, 1, 1) + lg('ok', '#5ADB98', '#139454')
body = se
# crescent from two circles
c1, r1, c2, r2 = (40, 34), 20, (50, 28), 17
d = math.dist(c1, c2); a = (r1*r1 - r2*r2 + d*d) / (2*d); h = math.sqrt(r1*r1 - a*a)
mx, my = c1[0] + a*(c2[0]-c1[0])/d, c1[1] + a*(c2[1]-c1[1])/d
p1 = (mx + h*(c2[1]-c1[1])/d, my - h*(c2[0]-c1[0])/d); p2 = (mx - h*(c2[1]-c1[1])/d, my + h*(c2[0]-c1[0])/d)
body += f'<path d="M{p1[0]:.2f} {p1[1]:.2f} A{r1} {r1} 0 1 0 {p2[0]:.2f} {p2[1]:.2f} A{r2} {r2} 0 0 1 {p1[0]:.2f} {p1[1]:.2f} Z" fill="url(#moon)"/>'
body += sparkle(74, 20, 5, '#FFE48A') + sparkle(86, 38, 3.5, '#FFF3C4') + sparkle(16, 58, 3.5, '#FFF3C4')
# dates heaped in the bowl
for x, y, rot in [(38, 66, -25), (52, 62, 10), (66, 64, 30), (78, 69, -10), (45, 72, 20), (60, 71, -15), (72, 74, 5)]:
    body += f'<ellipse cx="{x}" cy="{y}" rx="8" ry="5" fill="url(#date)" transform="rotate({rot} {x} {y})"/>'
    body += f'<ellipse cx="{x-2}" cy="{y-1.5}" rx="3" ry="1.2" fill="#fff" fill-opacity="0.3" transform="rotate({rot} {x} {y})"/>'
# bowl
body += '<path d="M24 74 L96 74 Q94 104 60 104 Q26 104 24 74 Z" fill="url(#bowl)"/>'
body += '<rect x="20" y="71" width="80" height="7" rx="3.5" fill="url(#rim)"/>'
body += '<path d="M32 84 Q36 96 50 99" stroke="#fff" stroke-opacity="0.3" stroke-width="2.5" fill="none" stroke-linecap="round"/>'
# tick badge
body += '<circle cx="92" cy="92" r="15" fill="#fff"/><circle cx="92" cy="92" r="12" fill="url(#ok)"/>'
body += '<path d="M86 92 l4 4 l8 -8" stroke="#fff" stroke-width="3" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
out['Qada'] = svg(defs, body)

# Qada year cards: a crescent for a Ramadan still being made up, and a full
# moon with a tick once it's complete. Bold shapes so they read at 44pt.
def crescent_path(c1, r1, c2, r2):
    d = math.dist(c1, c2); a = (r1*r1 - r2*r2 + d*d) / (2*d); h = math.sqrt(r1*r1 - a*a)
    mx, my = c1[0] + a*(c2[0]-c1[0])/d, c1[1] + a*(c2[1]-c1[1])/d
    p1 = (mx + h*(c2[1]-c1[1])/d, my - h*(c2[0]-c1[0])/d); p2 = (mx - h*(c2[1]-c1[1])/d, my + h*(c2[0]-c1[0])/d)
    return f'M{p1[0]:.2f} {p1[1]:.2f} A{r1} {r1} 0 1 0 {p2[0]:.2f} {p2[1]:.2f} A{r2} {r2} 0 0 1 {p1[0]:.2f} {p1[1]:.2f} Z'

sd, se = shadow(56, 108, 30, 5)
defs = sd + lg('moon', '#FFF0B0', '#F2B437', 0, 0, 1, 1) + lg('moond', '#E0A12C', '#B87414', 0, 0, 1, 1)
body = se
body += f'<path d="{crescent_path((54, 62), 40, (74, 48), 33)}" fill="url(#moond)" transform="translate(3 4)"/>'
body += f'<path d="{crescent_path((54, 62), 40, (74, 48), 33)}" fill="url(#moon)"/>'
body += '<path d="M24 52 Q26 34 42 26" stroke="#fff" stroke-opacity="0.55" stroke-width="4" fill="none" stroke-linecap="round"/>'
body += sparkle(92, 30, 9, '#F6C94C') + sparkle(100, 58, 5, '#FFE48A') + sparkle(80, 88, 4, '#FFE48A')
out['QadaMoon'] = svg(defs, body)

sd, se = shadow(58, 110, 34, 5)
defs = sd + '<radialGradient id="fm" cx="38%" cy="32%" r="75%"><stop offset="0" stop-color="#FFF6CC"/><stop offset="0.55" stop-color="#FFD25C"/><stop offset="1" stop-color="#E39A1E"/></radialGradient>' + lg('ok', '#5ADB98', '#139454')
body = se
body += '<circle cx="58" cy="58" r="42" fill="#C98312"/><circle cx="56" cy="55" r="42" fill="url(#fm)"/>'
for cx, cy, r in [(42, 46, 7), (66, 70, 9), (70, 40, 4.5), (44, 74, 4)]:
    body += f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#E7A93A" fill-opacity="0.28"/>'
body += '<path d="M28 44 Q34 26 52 20" stroke="#fff" stroke-opacity="0.6" stroke-width="4" fill="none" stroke-linecap="round"/>'
body += '<circle cx="90" cy="88" r="18" fill="#fff"/><circle cx="90" cy="88" r="14.5" fill="url(#ok)"/>'
body += '<path d="M83 88 l5 5 l9.5 -9.5" stroke="#fff" stroke-width="3.4" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
out['QadaMoonFull'] = svg(defs, body)

# Rakaat setup rows: a phone lying face up on a prayer mat ("How to place
# your phone"), and a phone gone dark with only a faint count (focus mode).
sd, se = shadow(60, 110, 40, 5)
defs = sd + lg('mat', '#3FC283', '#13623F', 0, 0, 1, 1) + lg('gold', '#F6D77A', '#C08A1E') + lg('rim', '#5B6660', '#1A201D', 0, 0, 1, 1) + lg('scr', '#FFFFFF', '#E6F2EB') + lg('ring', '#5ADB98', '#139454', 0, 0, 1, 1)
body = se
# mat in slight perspective
body += '<path d="M30 30 L90 30 L104 104 L16 104 Z" fill="#0F4E33" transform="translate(0 4)"/>'
body += '<path d="M30 30 L90 30 L104 104 L16 104 Z" fill="url(#mat)"/>'
body += '<path d="M36 36 L84 36 L95 98 L25 98 Z" fill="none" stroke="url(#gold)" stroke-width="2.2"/>'
# mihrab arch at the head of the mat, peeking out around the phone
body += '<path d="M38 70 L38 48 Q38 36 60 28 Q82 36 82 48 L82 70" fill="#1D7A50" fill-opacity="0.55" stroke="url(#gold)" stroke-width="2"/>'
body += '<path d="M26 84 L94 84 M24 90 L96 90" stroke="#fff" stroke-opacity="0.18" stroke-width="1.6"/>'
# phone lying on the mat near the top, where the forehead goes
body += '<g transform="rotate(-6 60 52)">'
body += '<rect x="44" y="20" width="32" height="58" rx="7" fill="#000" fill-opacity="0.25" transform="translate(2 4)"/>'
body += '<rect x="44" y="20" width="32" height="58" rx="7" fill="url(#rim)"/>'
body += '<rect x="47" y="23" width="26" height="52" rx="5" fill="url(#scr)"/>'
body += '<rect x="55" y="25" width="10" height="3" rx="1.5" fill="#1A201D"/>'
body += '<circle cx="60" cy="47" r="8" fill="none" stroke="#5ADB98" stroke-opacity="0.25" stroke-width="3"/>'
body += '<path d="M60 39 A8 8 0 0 1 66.9 51" fill="none" stroke="url(#ring)" stroke-width="3" stroke-linecap="round"/>'
body += '<rect x="52" y="62" width="16" height="2.5" rx="1.25" fill="#D5E2DA"/><rect x="54" y="67" width="12" height="2.5" rx="1.25" fill="#E4EDE7"/>'
body += '<path d="M47 30 Q47 25 52 24" stroke="#fff" stroke-opacity="0.5" stroke-width="1.5" fill="none" stroke-linecap="round"/>'
body += '</g>'
out['RakaatPhone'] = svg(defs, body)

sd, se = shadow(60, 110, 30, 5)
defs = sd + lg('rim', '#5B6660', '#1A201D', 0, 0, 1, 1) + lg('moon', '#FFF0B0', '#F2B437', 0, 0, 1, 1) + '<radialGradient id="glow" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="#5ADB98" stop-opacity="0.55"/><stop offset="1" stop-color="#5ADB98" stop-opacity="0"/></radialGradient>'
body = se
body += '<rect x="34" y="18" width="52" height="88" rx="11" fill="#000" fill-opacity="0.25" transform="translate(3 4)"/>'
body += '<rect x="34" y="18" width="52" height="88" rx="11" fill="url(#rim)"/>'
body += '<rect x="38" y="22" width="44" height="80" rx="8" fill="#050807"/>'
body += '<rect x="53" y="25" width="14" height="4" rx="2" fill="#1A201D"/>'
body += '<circle cx="60" cy="64" r="20" fill="url(#glow)"/>'
# a soft "2" drawn as a stroke, like the dimmed count
body += '<path d="M53 56 Q53 49 60 49 Q67 49 67 56 Q67 61 53 72 L68 72" stroke="#7FE6B0" stroke-opacity="0.9" stroke-width="4" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
body += '<path d="M38 34 Q38 25 46 24" stroke="#fff" stroke-opacity="0.25" stroke-width="2" fill="none" stroke-linecap="round"/>'
body += f'<path d="{crescent_path((88, 26), 15, (95, 21), 12.5)}" fill="url(#moon)"/>'
body += sparkle(104, 46, 4.5, '#FFE48A') + sparkle(24, 40, 4, '#FFF3C4')
out['RakaatFocus'] = svg(defs, body)

# How-it-works pictures for the rakaat counter. They are wider than the
# feature illustrations (200x140) and stay SVG in the catalogue.
def svg_wide(defs, body, w=200, h=140):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{defs}</defs>{body}</svg>'
GLOW = '<radialGradient id="glow" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.9"/><stop offset="1" stop-color="#FFFFFF" stop-opacity="0"/></radialGradient>'
def hand(cx, cy, flip):
    # a simple palm print: palm plus four fingers and a thumb
    # thumbs point in, toward the head
    s = 1 if flip else -1
    out = f'<ellipse cx="{cx}" cy="{cy}" rx="6.5" ry="8" fill="#fff" fill-opacity="0.28"/>'
    for i, dx in enumerate((-4.5, -1.5, 1.5, 4.5)):
        out += f'<rect x="{cx+dx-1.3:.1f}" y="{cy-16+abs(i-1.5)*1.2:.1f}" width="2.6" height="9" rx="1.3" fill="#fff" fill-opacity="0.28"/>'
    out += f'<rect x="{cx-s*9-1.3:.1f}" y="{cy-4}" width="2.6" height="7.5" rx="1.3" fill="#fff" fill-opacity="0.28" transform="rotate({s*-35} {cx-s*9} {cy})"/>'
    return out

# Rakaat placement: the mat from above. Phone between the hands, top edge at the forehead spot.
defs = lg('mat', '#3FC283', '#13623F', 0, 0, 1, 1) + lg('gold', '#F6D77A', '#C08A1E') + lg('arch', '#1D7A50', '#0F5537') + lg('ph', '#3A3F45', '#15181B', 0, 0, 1, 1) + GLOW
b = ''
b += '<rect x="62" y="12" width="76" height="124" rx="7" fill="#0F4E33"/><rect x="62" y="8" width="76" height="124" rx="7" fill="url(#mat)"/>'
b += '<rect x="68" y="14" width="64" height="112" rx="4" fill="none" stroke="url(#gold)" stroke-width="2"/>'
b += '<path d="M80 40 L80 28 Q80 21 100 16 Q120 21 120 28 L120 40 Z" fill="url(#arch)" stroke="url(#gold)" stroke-width="1.5"/>'
b += star8(100, 29, 4.5, '#E9BF4C')
# forehead spot, just above the phone's top edge
b += '<ellipse cx="100" cy="52" rx="10" ry="6" fill="#fff" fill-opacity="0.22" stroke="#fff" stroke-width="1.4" stroke-dasharray="3 2.5"/>'
# hands either side
b += hand(80, 70, False) + hand(120, 70, True)
# phone, face up, top edge (sensor) toward the forehead spot
b += '<ellipse cx="100" cy="61" rx="9" ry="4.5" fill="url(#glow)"/>'
b += '<g transform="translate(100 78)"><rect x="-9" y="-17" width="18" height="34" rx="4" fill="url(#ph)"/><rect x="-7.5" y="-15.5" width="15" height="31" rx="3" fill="#2B5D49"/><rect x="-3.5" y="-13.9" width="7" height="2.4" rx="1.2" fill="#0B0D0F"/></g>'
for x in range(66, 136, 6):
    b += f'<path d="M{x} 132 L{x} 138" stroke="#C08A1E" stroke-width="1.6" stroke-linecap="round"/>'
out['RakaatPlacement'] = svg_wide(defs, b)

# Rakaat sujood: side view. The phone lies between the hands under the face;
# the forehead and nose come down over its top edge, where the sensor is.
defs = (lg('robe', '#F4F8F6', '#C9D9D1', 0, 0, 0.4, 1) + lg('robeShade', '#DDE8E3', '#AFC4BA', 0, 0, 0, 1)
        + lg('skin', '#EDC29B', '#C98F62', 0, 0, 1, 1) + lg('cap', '#2E3B36', '#141B18')
        + lg('ph', '#3A3F45', '#15181B', 0, 0, 1, 1) + lg('matside', '#3FC283', '#13623F', 0, 0, 1, 0))
b = ''
# mat and soft floor shadow
b += '<ellipse cx="96" cy="121" rx="78" ry="3.4" fill="#000" fill-opacity="0.09"/>'
b += '<rect x="12" y="115" width="176" height="5" rx="2.5" fill="url(#matside)"/>'
# far arm (behind): sleeve and hand on the far side of the head
b += '<path d="M116 86 C121 92 124 100 125 107 L131 107 C130 99 127 90 122 84 Z" fill="url(#robeShade)"/>'
b += '<path d="M124 106 C128 109 134 112 141 113.5 C142 114.6 141 115.4 139 115.4 L127 115.4 C124 114.5 123 110 124 106 Z" fill="#C08A63"/>'
# feet: toes tucked under, heels up
b += '<path d="M24 115.4 C23 111 24 106 28 104 C31 103 34 104 35 107 L36 115.4 Z" fill="url(#skin)"/>'
b += '<path d="M24 115 L36 115" stroke="#B57E55" stroke-width="0.8"/>'
# robe: shins on the mat, thighs up to the raised hips, back sloping to the shoulders
b += ('<path d="M33 115.4 C32 109 33 104 38 102 L70 101 '
      'C68 90 68 78 72 68 C76 60 84 56 92 58 '
      'C104 62 116 72 126 82 C130 86 132 90 132 95 '
      'C128 98 121 99 114 98 C104 97 96 99 90 103 '
      'C86 106 84 111 84 115.4 Z" fill="url(#robe)"/>')
# robe folds and the line between thigh and torso
b += '<path d="M72 70 C76 82 80 94 84 104" fill="none" stroke="#AFC4BA" stroke-width="1.1" stroke-linecap="round"/>'
b += '<path d="M40 108 C52 106 62 106 74 108" fill="none" stroke="#C3D4CC" stroke-width="1" stroke-linecap="round"/>'
b += '<path d="M96 64 C106 70 114 77 121 85" fill="none" stroke="#FFFFFF" stroke-opacity="0.8" stroke-width="1.4" stroke-linecap="round"/>'
# phone between the hands, under the face; sensor at its top edge (right)
b += '<rect x="108" y="111" width="31" height="4.4" rx="1.6" fill="url(#ph)"/><rect x="109.5" y="110.6" width="28" height="1.2" rx="0.6" fill="#2B5D49"/><circle cx="136.5" cy="111.2" r="0.9" fill="#0B0D0F"/>'
# neck between the collar and the head
b += '<path d="M129 92 C132 94 135 98 137 103 L134 106 C132 102 130 98 127 95 Z" fill="#D9A47A"/>'
# the sensor noticing the face: rings from the phone's top edge, drawn
# behind the head so they show in the gap between arm and face
for r, o in ((7, 0.9), (11.5, 0.55), (16, 0.3)):
    b += f'<path d="M{134-r*0.9:.1f} {111-r*0.45:.1f} A{r} {r} 0 0 1 {134+r*0.15:.1f} {111-r:.1f}" fill="none" stroke="#2FA36C" stroke-opacity="{o}" stroke-width="1.6" stroke-linecap="round"/>'
# head: a little smaller, tilted forward, forehead and nose on the mat
b += '<g transform="translate(-2.5 2.6) rotate(24 145 104)">'
b += '<ellipse cx="145" cy="104" rx="9.6" ry="8.6" fill="url(#skin)"/>'
b += '<path d="M135.6 101.5 C136 95.6 140.6 95 145.4 95.4 C150 95.8 153.6 97.4 154.4 100 C148 99 141 99.6 135.6 101.5 Z" fill="url(#cap)"/>'
b += '<path d="M141.2 103 C140 103 139.8 105.2 141 106" fill="none" stroke="#B57E55" stroke-width="0.9" stroke-linecap="round"/>'
b += '</g>'
# nose touching the mat in front of the forehead
b += '<path d="M150.4 114.2 C151.8 114 152.8 114.6 153 115.4 L150 115.4 Z" fill="#D9A47A"/>'
# near arm: sleeve from the shoulder to the raised elbow, forearm down to the hand flat beside the head
b += '<path d="M118 82 C124 86 129 92 131 99 C132 103 132 106 131 108 L125 108 C125 102 122 95 116 89 Z" fill="url(#robe)"/>'
b += '<path d="M118 84 C123 88 127 94 129 100" fill="none" stroke="#AFC4BA" stroke-width="0.9" stroke-linecap="round"/>'
b += '<path d="M125 107 C129 110 135 112.5 143 113.6 C145 114.2 145 115.4 142.5 115.6 L128 115.6 C124.5 114.8 123.5 110.5 125 107 Z" fill="url(#skin)"/>'
for x in (134, 137.5, 141):
    b += f'<path d="M{x} 113.2 L{x+2.5} 115.4" stroke="#B57E55" stroke-width="0.6" stroke-linecap="round"/>'
out['RakaatSujood'] = svg_wide(defs, b)

# Rakaat on the wrist: an Apple Watch showing the count and tapping
defs = (lg('arm', '#EDC29B', '#C98F62', 0, 0, 0, 1) + lg('sleeve', '#F4F8F6', '#C9D9D1', 0, 0, 0, 1)
        + lg('band', '#2E3B36', '#141B18', 0, 0, 1, 0) + lg('case', '#5B636B', '#22272C', 0, 0, 1, 1)
        + lg('gold', '#F6D77A', '#C08A1E'))
b = '<ellipse cx="100" cy="122" rx="78" ry="3.5" fill="#000" fill-opacity="0.08"/>'
# forearm across the picture, from the sleeve on the left to the hand on the right
b += '<path d="M14 72 C40 70 120 70 168 74 C180 75 188 80 188 88 C188 96 180 100 168 101 C120 104 40 104 14 102 Z" fill="url(#arm)"/>'
b += '<path d="M10 66 C24 64 36 65 44 67 L44 108 C36 110 24 110 10 108 Z" fill="url(#sleeve)"/>'
b += '<path d="M44 67 L44 108" stroke="#AFC4BA" stroke-width="1.2"/>'
# strap over the wrist
b += '<rect x="88" y="54" width="26" height="62" rx="5" fill="url(#band)"/>'
for y in (60, 66, 104, 110):
    b += f'<rect x="91" y="{y}" width="20" height="1.4" rx="0.7" fill="#fff" fill-opacity="0.08"/>'
# watch case, crown and screen
b += '<rect x="80" y="62" width="42" height="46" rx="12" fill="url(#case)"/>'
b += '<rect x="122" y="76" width="4" height="9" rx="2" fill="#7A838C"/>'
b += '<rect x="84" y="66" width="34" height="38" rx="9" fill="#050607"/>'
# on the screen: a progress ring two rakaat round, and the rakaat dots
cx, cy, r = 101, 82, 11
b += f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#47B881" stroke-opacity="0.25" stroke-width="3"/>'
b += f'<path d="M{cx} {cy-r} A{r} {r} 0 0 1 {cx} {cy+r}" fill="none" stroke="#47B881" stroke-width="3" stroke-linecap="round"/>'
for i, x in enumerate((92, 98, 104, 110)):
    if i % 2 == 1:
        b += f'<circle cx="{x}" cy="98" r="2" fill="#47B881"/>'
    else:
        b += f'<circle cx="{x}" cy="98" r="1.7" fill="none" stroke="#47B881" stroke-opacity="0.6" stroke-width="0.9"/>'
# the taps: ripples either side of the watch
for d, o in ((8, 0.9), (15, 0.55), (22, 0.3)):
    b += f'<path d="M{78-d} {72} Q{72-d} {85} {78-d} {98}" fill="none" stroke="#47B881" stroke-opacity="{o}" stroke-width="2" stroke-linecap="round"/>'
    b += f'<path d="M{128+d} {72} Q{134+d} {85} {128+d} {98}" fill="none" stroke="#47B881" stroke-opacity="{o}" stroke-width="2" stroke-linecap="round"/>'
# highlight on the case
b += '<path d="M85 66 Q86 63 90 63 L110 63" stroke="#fff" stroke-opacity="0.3" stroke-width="1.2" fill="none" stroke-linecap="round"/>'
out['RakaatWatch'] = svg_wide(defs, b)

# Task editor headers: the tracker's clipboard with a new row being added
# (Add Task) or a pencil over it (Edit Task), and the tiles with an empty
# slot being filled (Add Category).
def clipboard(rows):
    """The Tracker clipboard; `rows` is a list of 'done', 'todo' or 'new'."""
    d = lg('board', '#A78BFF', '#6A45E0') + lg('paper', '#FFFFFF', '#ECE7FF') + lg('clip', '#EEF1F5', '#A9B2BF') + lg('ok', '#5ADB98', '#139454')
    b = '<rect x="20" y="24" width="68" height="82" rx="13" fill="#4B2BB0"/><rect x="20" y="20" width="68" height="82" rx="13" fill="url(#board)"/>'
    b += '<rect x="28" y="32" width="52" height="62" rx="7" fill="url(#paper)"/>'
    b += '<rect x="41" y="13" width="26" height="13" rx="5.5" fill="url(#clip)"/><circle cx="54" cy="19" r="2.5" fill="#8C96A4"/>'
    for kind, y in zip(rows, (46, 62, 78)):
        if kind == 'done':
            b += f'<circle cx="38" cy="{y}" r="5.5" fill="url(#ok)"/><path d="M35.3 {y} l2 2.2 l3.6 -4" stroke="#fff" stroke-width="1.8" fill="none" stroke-linecap="round" stroke-linejoin="round"/>'
            b += f'<rect x="48" y="{y-2.5}" width="24" height="5" rx="2.5" fill="#CFC6EE"/>'
        elif kind == 'todo':
            b += f'<circle cx="38" cy="{y}" r="5" fill="none" stroke="#B6ABE2" stroke-width="1.8"/><rect x="48" y="{y-2.5}" width="18" height="5" rx="2.5" fill="#DDD7F3"/>'
        else:
            b += f'<circle cx="38" cy="{y}" r="5" fill="none" stroke="#2FB872" stroke-width="1.8" stroke-dasharray="2.4 1.8"/>'
            b += f'<rect x="48" y="{y-2.5}" width="24" height="5" rx="2.5" fill="none" stroke="#2FB872" stroke-opacity="0.7" stroke-width="1.4" stroke-dasharray="3 2"/>'
    b += '<path d="M24 34 Q24 24 34 24 L60 24" stroke="#fff" stroke-opacity="0.35" stroke-width="2" fill="none" stroke-linecap="round"/>'
    return d, b

def plus_badge(cx, cy, r):
    d = lg('plus', '#58D894', '#178F55')
    b = (f'<circle cx="{cx}" cy="{cy}" r="{r + 3}" fill="#fff"/><circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#plus)"/>'
         f'<path d="M{cx} {cy - r*0.5} V{cy + r*0.5} M{cx - r*0.5} {cy} H{cx + r*0.5}" stroke="#fff" stroke-width="{r*0.24:.1f}" stroke-linecap="round"/>')
    return d, b

sd, se = shadow(58, 110, 34, 5)
cd, cb = clipboard(('done', 'done', 'new'))
pd, pb = plus_badge(88, 92, 14)
out['TaskAdd'] = svg(sd + cd + pd, se + cb + pb)

# A gold pencil lying across the corner of the clipboard, writing on it.
sd, se = shadow(58, 110, 34, 5)
cd, cb = clipboard(('done', 'todo', 'done'))
def pencil():
    d = lg('pbody', '#FFD36B', '#E79A16', 0, 0, 1, 0) + lg('pwood', '#F6D9B0', '#D9A86A') + lg('pferrule', '#E6EAEF', '#9AA4B1', 0, 0, 1, 0)
    p = '<g transform="rotate(45 86 82)">'
    p += '<rect x="80" y="54" width="13" height="38" rx="2" fill="#B36F0C" transform="translate(1.5 2)"/>'
    p += '<rect x="80" y="54" width="13" height="38" rx="2" fill="url(#pbody)"/>'
    p += '<rect x="80" y="48" width="13" height="8" rx="1.5" fill="url(#pferrule)"/>'
    p += '<rect x="80" y="42" width="13" height="8" rx="4" fill="#F27A8A"/>'
    p += '<path d="M80 92 L93 92 L86.5 106 Z" fill="url(#pwood)"/>'
    p += '<path d="M84 101.5 L89 101.5 L86.5 106 Z" fill="#3A2A28"/>'
    p += '<path d="M84 56 L84 90" stroke="#fff" stroke-opacity="0.45" stroke-width="2" stroke-linecap="round"/>'
    p += '</g>'
    return d, p

pencil_d, p = pencil()
out['TaskEdit'] = svg(sd + cd + pencil_d, se + cb + p)

# Three of the All tiles and an empty dashed slot with a plus.
sd, se = shadow(60, 108, 38, 5)
cols = [('#4FD08F', '#1D8A58', '#13603D'), ('#FFCB5C', '#F08A1C', '#B4600B'), ('#A78BFF', '#6A45E0', '#4B2BB0')]
d = sd + ''.join(lg(f'ct{i}', a, c) for i, (a, c, _) in enumerate(cols))
b = se
for i, (x, y) in enumerate([(22, 20), (62, 20), (22, 60)]):
    b += f'<rect x="{x}" y="{y+5}" width="36" height="36" rx="10" fill="{cols[i][2]}"/><rect x="{x}" y="{y}" width="36" height="36" rx="10" fill="url(#ct{i})"/>'
    b += f'<path d="M{x+6} {y+14} Q{x+6} {y+6} {x+14} {y+6} L{x+24} {y+6}" stroke="#fff" stroke-opacity="0.5" stroke-width="2.4" fill="none" stroke-linecap="round"/>'
b += '<rect x="63" y="61" width="34" height="34" rx="9" fill="#2FB872" fill-opacity="0.08" stroke="#2FB872" stroke-width="2" stroke-dasharray="5 3.5"/>'
pd, pb = plus_badge(80, 78, 11)
out['CategoryAdd'] = svg(d + pd, b + pb)


# Prayer times: one mosque through the day, in a thick rounded tile whose sky
# changes with the prayer. The sun or moon is drawn large so each still reads
# at 24pt.
def mosque(dome, dome_dark, wall, wall_dark, window, x=0):
    m = f'<g transform="translate({x} 0)">'
    # minarets
    for mx in (30, 84):
        m += f'<rect x="{mx}" y="56" width="7" height="38" rx="1.5" fill="{wall_dark}"/><rect x="{mx-1.5}" y="64" width="10" height="3" rx="1.5" fill="{wall}"/>'
        m += f'<path d="M{mx} 56 Q{mx} 49 {mx+3.5} 45 Q{mx+7} 49 {mx+7} 56 Z" fill="{dome}"/>'
    # hall and dome
    m += f'<rect x="40" y="74" width="41" height="20" rx="2" fill="{wall}"/>'
    m += f'<path d="M44 74 C40 60 52 56 60.5 46 C69 56 81 60 77 74 Z" fill="{dome}"/>'
    m += f'<path d="M66 53 C74 59 80 63 77 74 L69 74 C73 66 71 59 66 53 Z" fill="{dome_dark}" fill-opacity="0.45"/>'
    m += f'<path d="M50 70 Q48 62 57 55" stroke="#fff" stroke-opacity="0.45" stroke-width="2.2" fill="none" stroke-linecap="round"/>'
    m += f'<path d="M60.5 47 L60.5 41" stroke="#E9BF4C" stroke-width="1.8" stroke-linecap="round"/><circle cx="60.5" cy="40" r="2.2" fill="#F6D77A"/>'
    m += f'<path d="M55.5 94 L55.5 85 Q55.5 80 60.5 78 Q65.5 80 65.5 85 L65.5 94 Z" fill="{window}"/>'
    for wx in (45, 71):
        m += f'<path d="M{wx} 89 L{wx} 83.5 Q{wx} 80.5 {wx+2.5} 79.5 Q{wx+5} 80.5 {wx+5} 83.5 L{wx+5} 89 Z" fill="{window}"/>'
    return m + '</g>'

def prayer_scene(sky, edge, hill_back, hill_front, sky_body, colours, extra_defs=''):
    sd, se = shadow(60, 111, 42, 5)
    stops = ''.join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in sky)
    defs = sd + f'<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">{stops}</linearGradient>'
    defs += lg('hb', *hill_back) + lg('hf', *hill_front) + extra_defs
    defs += '<clipPath id="tile"><rect x="12" y="10" width="96" height="92" rx="25"/></clipPath>'
    body = se + f'<rect x="12" y="15" width="96" height="92" rx="25" fill="{edge}"/>'
    body += '<rect x="12" y="10" width="96" height="92" rx="25" fill="url(#sky)"/>'
    body += '<g clip-path="url(#tile)">' + sky_body
    body += '<path d="M8 88 Q34 74 62 84 Q90 92 112 80 L112 110 L8 110 Z" fill="url(#hb)"/>'
    body += mosque(*colours)
    body += '<path d="M8 96 Q36 86 64 92 Q90 97 112 89 L112 110 L8 110 Z" fill="url(#hf)"/></g>'
    body += '<path d="M19 36 Q19 17 38 17 L70 17" stroke="#fff" stroke-opacity="0.38" stroke-width="2.4" fill="none" stroke-linecap="round"/>'
    return svg(defs, body)

def rays(cx, cy, r1, r2, n, colour, start=0, width=3.4, opacity=1):
    out_ = ''
    for k in range(n):
        a = math.radians(start + k * 360 / n)
        out_ += f'<line x1="{cx+math.cos(a)*r1:.1f}" y1="{cy+math.sin(a)*r1:.1f}" x2="{cx+math.cos(a)*r2:.1f}" y2="{cy+math.sin(a)*r2:.1f}" stroke="{colour}" stroke-opacity="{opacity}" stroke-width="{width}" stroke-linecap="round"/>'
    return out_

def sun_def(a, b, c):
    return f'<radialGradient id="sun" cx="40%" cy="35%" r="65%"><stop offset="0" stop-color="{a}"/><stop offset="0.5" stop-color="{b}"/><stop offset="1" stop-color="{c}"/></radialGradient>'

def cloud(x, y, k, o=0.9):
    return f'<g transform="translate({x} {y}) scale({k})" fill="#fff" fill-opacity="{o}"><circle cx="6" cy="8" r="6"/><circle cx="14" cy="5" r="8"/><circle cx="23" cy="8" r="6"/><rect x="2" y="7" width="25" height="7" rx="3.5"/></g>'

moon_def = lg('moon', '#FFF6D0', '#F2B437', 0, 0, 1, 1)

# Fajr: the first light under a thin moon and the morning star
out['PrayerFajr'] = prayer_scene(
    [(0, '#1E2A6B'), (0.45, '#5A5FB5'), (0.72, '#E59AA8'), (0.9, '#FFD9A0')], '#171F52',
    ('#6A6FB8', '#3E4690'), ('#2C5C63', '#173A44'),
    f'<path d="{crescent_path((36, 36), 14, (42, 31), 12.5)}" fill="url(#moon)"/>' + sparkle(78, 30, 8, '#FFF8DC') + sparkle(94, 46, 3.5, '#FFFFFF') + sparkle(56, 24, 3, '#FFFFFF') + sparkle(22, 58, 2.6, '#FFFFFF'),
    ('#6E86C8', '#2F4385', '#B9C3E8', '#8794CB', '#FFE08A'), moon_def)

# Sunrise: the sun coming up behind the hills
out['PrayerSunrise'] = prayer_scene(
    [(0, '#7CC4F2'), (0.5, '#FFE0A8'), (0.85, '#FFB36B')], '#C77B35',
    ('#A5E8C4', '#5CC593'), ('#4CBF85', '#1E7D50'),
    '<circle cx="60" cy="72" r="40" fill="#FFF3C4" fill-opacity="0.45"/>' + rays(60, 72, 38, 50, 16, '#FFC23A', 0, 4) + '<circle cx="60" cy="72" r="31" fill="url(#sun)"/>' + cloud(18, 28, 0.75, 0.85),
    ('#E8A24A', '#A86216', '#FFF6E4', '#F0DDBB', '#B4722A'), sun_def('#FFF6C8', '#FFCB45', '#FF9A2B'))

# Israk: the sun just clear of the horizon, a spear's height up
out['PrayerIsrak'] = prayer_scene(
    [(0, '#8CCBEA'), (0.45, '#FFE9BC'), (0.85, '#FFC98A')], '#C98B3F',
    ('#B5E3B0', '#7CC58A'), ('#63BE7C', '#2C8452'),
    '<circle cx="30" cy="56" r="26" fill="#FFF3C4" fill-opacity="0.55"/>' + rays(30, 56, 19.5, 26, 14, '#FFBE3C', 0, 3.4) + '<circle cx="30" cy="56" r="15" fill="url(#sun)"/>' + cloud(74, 24, 0.9, 0.9),
    ('#E0A860', '#9C6420', '#FFF8EA', '#EFDDBE', '#B4722A'), sun_def('#FFF8D4', '#FFD05A', '#FFA02E'))

# Dhuha: the morning sun climbing in a soft blue sky
out['PrayerDhuha'] = prayer_scene(
    [(0, '#3FA9D8'), (0.6, '#9ADBEA'), (1, '#EAF8E6')], '#1F7C99',
    ('#A6E5B4', '#62C48A'), ('#4FBE7E', '#1F8250'),
    '<circle cx="36" cy="38" r="25" fill="#FFF6CC" fill-opacity="0.45"/>' + rays(36, 38, 18.5, 25, 12, '#FFDC66', 15, 3.4) + '<circle cx="36" cy="38" r="14" fill="url(#sun)"/>' + cloud(72, 26, 0.95) + cloud(90, 48, 0.55, 0.85),
    ('#37B0A0', '#146B62', '#FFFFFF', '#DDEBE8', '#3B9DB8'), sun_def('#FFFBE0', '#FFDB55', '#FFB52A'))

# Dhuhr: the sun high in a clear sky
out['PrayerDhuhr'] = prayer_scene(
    [(0, '#1E96EE'), (0.6, '#6CC6FA'), (1, '#C9EEFF')], '#1465AE',
    ('#9AE3B4', '#53BE85'), ('#43B878', '#1A7748'),
    '<circle cx="60" cy="27" r="22" fill="#FFF3C4" fill-opacity="0.35"/>' + rays(60, 27, 16, 21.5, 12, '#FFE27A', 0, 3.4) + '<circle cx="60" cy="27" r="12.5" fill="url(#sun)"/>' + cloud(18, 44, 0.8) + cloud(82, 38, 0.65, 0.85),
    ('#2FB47A', '#0F6B45', '#FFFFFF', '#DCE8EE', '#2D8FC4'), sun_def('#FFFBE0', '#FFD84A', '#FFB020'))

# Asr: the sun halfway down, in warm light
out['PrayerAsr'] = prayer_scene(
    [(0, '#4FA8DE'), (0.5, '#BFD9C8'), (0.85, '#FFD98A')], '#B8852F',
    ('#D8CF7A', '#A3A648'), ('#8DAE4C', '#557A2A'),
    '<circle cx="86" cy="44" r="27" fill="#FFF0B8" fill-opacity="0.45"/>' + rays(86, 44, 20.5, 27, 12, '#FFC94A', 15, 3.4) + '<circle cx="86" cy="44" r="16" fill="url(#sun)"/>' + cloud(20, 30, 0.95, 0.9),
    ('#D9A441', '#94661A', '#FFF4DA', '#E9D3A2', '#A8742C'), sun_def('#FFF6C8', '#FFCF4D', '#F79A1E'))

# Maghrib: the sun going down in a red sky
out['PrayerMaghrib'] = prayer_scene(
    [(0, '#5B2E83'), (0.4, '#C2437F'), (0.68, '#FF7A4F'), (0.92, '#FFC15E')], '#4A2163',
    ('#A2487F', '#6B2C66'), ('#4F2560', '#2E1442'),
    '<circle cx="60" cy="80" r="44" fill="#FFD98A" fill-opacity="0.28"/><circle cx="60" cy="78" r="34" fill="url(#sun)"/>'
    + '<path d="M20 44 L50 44 M66 36 L96 36 M74 50 L100 50" stroke="#FFD2A8" stroke-opacity="0.6" stroke-width="3.2" stroke-linecap="round"/>' + sparkle(34, 26, 3, '#FFE9D0'),
    ('#7A2F6E', '#431742', '#5E2A63', '#48204F', '#FFC15E'), sun_def('#FFE9A0', '#FF9A4A', '#F2553C'))

# Isha: night, with the moon up and the lamps lit
out['PrayerIsha'] = prayer_scene(
    [(0, '#0B1238'), (0.6, '#1F2F6B'), (1, '#34509A')], '#060A24',
    ('#24407A', '#172A58'), ('#12504A', '#082B2E'),
    '<circle cx="80" cy="36" r="27" fill="#FFE9A8" fill-opacity="0.12"/>' + f'<path d="{crescent_path((78, 37), 19, (86, 30), 16.5)}" fill="url(#moon)"/>' + sparkle(34, 30, 5.5, '#FFF3C4') + sparkle(50, 22, 3, '#FFFFFF') + sparkle(24, 52, 3.4, '#FFFFFF') + sparkle(46, 46, 2.4, '#FFFFFF') + sparkle(98, 62, 2.8, '#FFFFFF'),
    ('#2E7D74', '#123F42', '#3A4F8C', '#2A3A70', '#FFD36B'), moon_def)

# Prayer Times: the mosque on a clock face
sd, se = shadow(60, 110, 38, 5)
defs = sd + lg('rim', '#4FD08F', '#13623F') + '<radialGradient id="face" cx="40%" cy="35%" r="75%"><stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#DDEFE6"/></radialGradient>' + lg('hf', '#43B878', '#1A7748') + lg('gold', '#F6D77A', '#C08A1E') + '<clipPath id="tile"><circle cx="60" cy="58" r="40"/></clipPath>'
body = se + '<circle cx="60" cy="62" r="48" fill="#0D4A2F"/><circle cx="60" cy="58" r="48" fill="url(#rim)"/><circle cx="60" cy="58" r="40" fill="url(#face)"/>'
for k in range(12):
    a = math.radians(k*30); r1 = 33 if k % 3 == 0 else 35
    body += f'<line x1="{60+math.sin(a)*r1:.1f}" y1="{58-math.cos(a)*r1:.1f}" x2="{60+math.sin(a)*37:.1f}" y2="{58-math.cos(a)*37:.1f}" stroke="#8FB3A2" stroke-width="{2.6 if k%3==0 else 1.4}" stroke-linecap="round"/>'
body += '<g clip-path="url(#tile)"><g transform="translate(17 24) scale(0.71)">' + mosque('#2FB47A', '#0F6B45', '#F3F7F5', '#C9DBD2', '#1D7A50') + '</g><path d="M14 92 Q60 82 106 92 L106 104 L14 104 Z" fill="url(#hf)"/></g>'
body += '<path d="M60 52 L60 30 M60 52 L76 43" stroke="#12402C" stroke-width="4" stroke-linecap="round" fill="none"/><circle cx="60" cy="52" r="4.4" fill="url(#gold)"/>'
body += '<path d="M24 44 A40 40 0 0 1 48 20" stroke="#fff" stroke-opacity="0.45" stroke-width="3" fill="none" stroke-linecap="round"/>'
out['Prayer'] = svg(defs, body)

# Haid & Nifas: soft rose shapes, nothing anatomical, so the screen stays
# discreet. A drop pointing up, its round part centred on (cx, cy).
def drop_path(cx, cy, r, h):
    ty = cy - h
    return (f'M{cx} {ty} C{cx + r*0.18:.2f} {ty + h*0.32:.2f} {cx + r} {cy - r*0.62:.2f} {cx + r} {cy} '
            f'A{r} {r} 0 0 1 {cx - r} {cy} '
            f'C{cx - r} {cy - r*0.62:.2f} {cx - r*0.18:.2f} {ty + h*0.32:.2f} {cx} {ty} Z')

# Haid: a rose drop under a crescent, with a teal ghusl badge
sd, se = shadow(60, 108, 32, 5)
defs = sd + lg('moon', '#FFF0B0', '#F2B437', 0, 0, 1, 1) + lg('rose', '#F7A3BA', '#C94672') + lg('gh', '#5FD8BE', '#168A72')
body = se
body += f'<path d="{crescent_path((40, 34), 18, (48, 27), 15)}" fill="url(#moon)"/>'
body += sparkle(94, 24, 5, '#F6C94C') + sparkle(102, 44, 3.2, '#FFE48A') + sparkle(18, 64, 3.2, '#FFF3C4')
body += f'<path d="{drop_path(62, 70, 28.5, 50)}" fill="#A33760" transform="translate(2.5 3)"/>'
body += f'<path d="{drop_path(62, 70, 28.5, 50)}" fill="url(#rose)"/>'
body += '<path d="M43 62 Q41 76 49 85" stroke="#fff" stroke-opacity="0.45" stroke-width="3.6" fill="none" stroke-linecap="round"/>'
body += '<ellipse cx="53" cy="45" rx="2.6" ry="3.8" fill="#fff" fill-opacity="0.4"/>'
body += '<circle cx="90" cy="88" r="14.5" fill="#fff"/><circle cx="90" cy="88" r="11.8" fill="url(#gh)"/>'
body += f'<path d="{drop_path(90, 91, 4.8, 10.5)}" fill="#fff"/>'
out['Haid'] = svg(defs, body)

# Nifas: a pale rose heart, for the weeks after birth. Bold enough to sit
# inside the nifas progress ring.
sd, se = shadow(60, 108, 32, 5)
defs = sd + lg('heart', '#FBC6D4', '#E0789A')
heart = 'M60 98 C26 78 12 56 22 40 C31 26 51 26 60 42 C69 26 89 26 98 40 C108 56 94 78 60 98 Z'
body = se
body += f'<path d="{heart}" fill="#B8506F" transform="translate(3 4)"/><path d="{heart}" fill="url(#heart)"/>'
body += '<path d="M29 46 Q31 36 41 33" stroke="#fff" stroke-opacity="0.6" stroke-width="4" fill="none" stroke-linecap="round"/>'
body += sparkle(100, 24, 7, '#F6C94C') + sparkle(108, 46, 4, '#FFE48A') + sparkle(14, 28, 4.5, '#FFF3C4')
out['Nifas'] = svg(defs, body)

# Ghusl: teal water drops
sd, se = shadow(58, 108, 30, 5)
defs = sd + lg('wat', '#8AE9D4', '#13907A')
body = se
for cx, cy, r, h in [(56, 72, 26, 46), (92, 50, 8.5, 16), (88, 86, 6.5, 12)]:
    body += f'<path d="{drop_path(cx, cy, r, h)}" fill="#0D6B5A" transform="translate({r*0.09:.2f} {r*0.11:.2f})"/>'
    body += f'<path d="{drop_path(cx, cy, r, h)}" fill="url(#wat)"/>'
body += '<path d="M39 66 Q37 79 45 87" stroke="#fff" stroke-opacity="0.5" stroke-width="3.4" fill="none" stroke-linecap="round"/>'
body += '<ellipse cx="48" cy="48" rx="2.4" ry="3.6" fill="#fff" fill-opacity="0.45"/>'
body += sparkle(26, 32, 5, '#FFF3C4') + sparkle(100, 24, 4, '#FFE48A')
out['Ghusl'] = svg(defs, body)

# Haid calendar: the desk calendar in rose, with logged days filled and the
# expected days dashed
sd, se = shadow(60, 110, 36, 5)
defs = sd + lg('calh', '#F08AA8', '#B9436B') + lg('calb', '#FFFFFF', '#EEF0F3') + lg('gold', '#F6D77A', '#C08A1E') + lg('day', '#EE8AA7', '#C5476F')
body = se
body += '<rect x="18" y="26" width="84" height="80" rx="13" fill="#C9C2C8"/><rect x="18" y="22" width="84" height="80" rx="13" fill="url(#calb)"/>'
body += '<path d="M18 35 Q18 22 31 22 L89 22 Q102 22 102 35 L102 44 L18 44 Z" fill="url(#calh)"/>'
for x in (40, 80):
    body += f'<rect x="{x-3.5}" y="12" width="7" height="18" rx="3.5" fill="url(#gold)"/>'
logged, expected = {(0, 2), (0, 3), (1, 0)}, {(2, 1), (2, 2)}
for r in range(3):
    for c in range(4):
        x, y = 32 + c*19, 56 + r*15
        if (r, c) in logged:
            body += f'<rect x="{x-7}" y="{y-5}" width="14" height="10" rx="4" fill="url(#day)"/>'
        elif (r, c) in expected:
            body += f'<rect x="{x-6.2}" y="{y-4.2}" width="12.4" height="8.4" rx="3.5" fill="none" stroke="#D2557C" stroke-width="1.6" stroke-dasharray="2.4 1.8"/>'
        else:
            body += f'<rect x="{x-5}" y="{y-3.5}" width="10" height="7" rx="3" fill="#D8DDE3"/>'
body += '<path d="M24 32 Q24 27 30 27 L60 27" stroke="#fff" stroke-opacity="0.4" stroke-width="2" fill="none" stroke-linecap="round"/>'
out['HaidCalendar'] = svg(defs, body)


# Quran notes: a green spiral notepad with written lines and a folded
# corner (Note), with the plus badge for a new note (NoteAdd) and the
# pencil writing on it for editing (NoteEdit).
def notepad(lines):
    """`lines` is how many written lines the page holds (up to 4)."""
    d = lg('pad', '#4FD08F', '#1D8A58') + lg('sheet', '#FFFFFF', '#EAF7EF') + lg('ring', '#EEF1F5', '#A9B2BF')
    b = '<rect x="20" y="24" width="68" height="82" rx="13" fill="#13603D"/><rect x="20" y="20" width="68" height="82" rx="13" fill="url(#pad)"/>'
    # the page, its bottom-right corner folded over
    b += '<path d="M28 34 Q28 30 32 30 L76 30 Q80 30 80 34 L80 80 L68 94 L32 94 Q28 94 28 90 Z" fill="url(#sheet)"/>'
    b += '<path d="M80 80 L70 80 Q68 80 68 82 L68 94 Z" fill="#BFE3CC"/>'
    # spiral rings over the top edge
    for x in (36, 48, 60, 72):
        b += f'<rect x="{x-2.5}" y="13" width="5" height="16" rx="2.5" fill="#0F4F32" transform="translate(0.8 1.2)"/>'
        b += f'<rect x="{x-2.5}" y="13" width="5" height="16" rx="2.5" fill="url(#ring)"/>'
    widths = (40, 34, 40, 24)
    for i in range(lines):
        y = 44 + i*11
        w = widths[i] if y < 76 else min(widths[i], 28)
        b += f'<rect x="35" y="{y-2.2}" width="{w}" height="4.4" rx="2.2" fill="#9FD3B3"/>'
    b += '<path d="M24 34 Q24 24 34 24" stroke="#fff" stroke-opacity="0.35" stroke-width="2" fill="none" stroke-linecap="round"/>'
    return d, b

sd, se = shadow(58, 110, 34, 5)
nd, nb = notepad(4)
out['Note'] = svg(sd + nd, se + nb)

sd, se = shadow(58, 110, 34, 5)
nd, nb = notepad(2)
pd, pb = plus_badge(88, 92, 14)
out['NoteAdd'] = svg(sd + nd + pd, se + nb + pb)

sd, se = shadow(58, 110, 34, 5)
nd, nb = notepad(3)
pencil_d, p = pencil()
out['NoteEdit'] = svg(sd + nd + pencil_d, se + nb + p)

for k, v in out.items():
    open(f'{k}.svg', 'w').write(v)
