"""Generate the AyurEze icon set (outline + duotone 'filled') as SVGs.

24 px grid, 2 px padding, 1.75 px round strokes. Single colour (black in the
file, tinted in code). 'filled' variant = same strokes + body at 30% fill.
Usage: python3 tools/ayureze_icons/gen_icons.py assets/icons/ayureze
"""
import sys, pathlib

# name: (strokes, bodies)  -- each item is an SVG element string
P = lambda d: f'<path d="{d}"/>'
C = lambda cx, cy, r: f'<circle cx="{cx}" cy="{cy}" r="{r}"/>'
R = lambda x, y, w, h, rx: f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}"/>'

HOUSE = 'M4 10.4 12 4l8 6.4v8.6a1.5 1.5 0 0 1-1.5 1.5h-13A1.5 1.5 0 0 1 4 19z'
HEART = ('M12 20c-4.6-2.9-8-6.2-8-10.2C4 7.1 5.9 5 8.4 5c1.6 0 2.9.9 3.6 2.2'
         'C12.7 5.9 14 5 15.6 5 18.1 5 20 7.1 20 9.8c0 4-3.4 7.3-8 10.2z')
BUBBLE = 'M4 6.5a2 2 0 0 1 2-2h12a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2h-7.5L6 20v-3.5a2 2 0 0 1-2-2z'
BOWL = 'M4 11h16c0 3-1.6 5.6-4 6.9v1.6a1 1 0 0 1-1 1H9a1 1 0 0 1-1-1v-1.6C5.6 16.6 4 14 4 11z'
PETAL = 'M12 19c-3-1.8-4.5-4.3-4.5-7.3 0-2.4 1.6-4.7 4.5-6.7 2.9 2 4.5 4.3 4.5 6.7 0 3-1.5 5.5-4.5 7.3z'
BASKET = 'M6.4 8.5h14.1l-1.2 6.5a1.5 1.5 0 0 1-1.5 1.2h-8a1.5 1.5 0 0 1-1.5-1.2z'
FOLDER = 'M3.5 7A1.5 1.5 0 0 1 5 5.5h4l2 2h8A1.5 1.5 0 0 1 20.5 9v9a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 3.5 18z'
BELL = 'M6 15.5v-5a6 6 0 0 1 12 0v5l1.5 2h-15z'
TRI = 'M10.3 4.6a2 2 0 0 1 3.4 0l7 12.1a2 2 0 0 1-1.7 3H5a2 2 0 0 1-1.7-3z'
DOME = 'M7 18v-5a5 5 0 0 1 10 0v5z'
FLAG = 'M5.5 5h11.2a.6.6 0 0 1 .5.9L15 9.25l2.2 3.35a.6.6 0 0 1-.5.9H5.5'
SPARK = ('<path fill="#000" stroke="none" d="M12 6.9c.35 1.75 1.15 2.55 2.9 2.9'
         '-1.75.35-2.55 1.15-2.9 2.9-.35-1.75-1.15-2.55-2.9-2.9 1.75-.35 2.55-1.15 2.9-2.9z"/>')
CENTRE = 'M6 20.5V9l6-4.5 6 4.5v11.5z'

ICONS = {
  'home': ([P(HOUSE), P('M9.75 20.5v-4.25a2.25 2.25 0 0 1 4.5 0v4.25')], [P(HOUSE)]),
  'my_care': ([P(HEART), P('M12 16.5V13'),
               P('M12 13.2c0-1.7 1-2.8 2.7-2.9 0 1.7-1 2.8-2.7 2.9z'),
               P('M12 14.2c0-1.4-.9-2.3-2.3-2.4 0 1.4.9 2.3 2.3 2.4z')], [P(HEART)]),
  'swastu': ([P(BUBBLE), SPARK], [P(BUBBLE)]),
  'medicines': ([P(BOWL), P('M12.5 11l5.1-6.1a1.3 1.3 0 0 1 2 1.6L15 11')], [P(BOWL)]),
  'reminder': ([C(12, 13, 7), P('M12 9.5V13l2.5 1.5'), P('M4.5 6.5 7 4.5'), P('M19.5 6.5 17 4.5')],
               [C(12, 13, 7)]),
  'appointment': ([R(4, 5.5, 16, 14.5, 2), P('M4 10h16'), P('M8.5 3.5v4'), P('M15.5 3.5v4'),
                   P('M9.5 15l1.8 1.8 3.4-3.6')], [R(4, 5.5, 16, 14.5, 2)]),
  'doctor': ([P('M6 4v5a4 4 0 0 0 8 0V4'), P('M5 4h2'), P('M13 4h2'),
              P('M10 13v2.5a4 4 0 0 0 8 0V14'), C(18, 12, 2)], [C(18, 12, 2)]),
  'video_call': ([R(3.5, 6.5, 12, 11, 2.5),
                  P('M15.5 10.5l4.2-2.6a.5.5 0 0 1 .8.4v7.4a.5.5 0 0 1-.8.4l-4.2-2.6')],
                 [R(3.5, 6.5, 12, 11, 2.5)]),
  'therapy': ([P(PETAL), P('M7.6 10.2c-2.2 0-4.1.8-4.1.8.3 4.6 3.7 8 8.5 8'),
               P('M16.4 10.2c2.2 0 4.1.8 4.1.8-.3 4.6-3.7 8-8.5 8')], [P(PETAL)]),
  'programme': ([P('M8 18h7.5a3.25 3.25 0 0 0 0-6.5h-7a3.25 3.25 0 0 1 0-6.5H16'),
                 C(6, 18, 2), C(18, 5, 2)], [C(6, 18, 2), C(18, 5, 2)]),
  'cart': ([P('M3.5 4.5h2l2 10.5a1.5 1.5 0 0 0 1.5 1.2h8a1.5 1.5 0 0 0 1.5-1.2l1.2-6.5H6.4'),
            C(9.5, 19.5, 1.25), C(16.5, 19.5, 1.25)], [P(BASKET)]),
  'records': ([P(FOLDER), R(9.5, 12.5, 5, 4, 1), P('M10.5 12.5v-1a1.5 1.5 0 0 1 3 0v1')], [P(FOLDER)]),
  'family': ([C(8, 6.5, 2.25), C(16, 6.5, 2.25), P('M4 20v-5a3 3 0 0 1 3-3h2'),
              P('M20 20v-5a3 3 0 0 0-3-3h-2'), C(12, 14.25, 1.75),
              P('M9.5 20.5V19.5a2.5 2.5 0 0 1 5 0v1')], [C(8, 6.5, 2.25), C(16, 6.5, 2.25), C(12, 14.25, 1.75)]),
  'settings': ([P('M4 6h8'), C(14, 6, 2), P('M16 6h4'), P('M4 12h2'), C(8, 12, 2), P('M10 12h10'),
                P('M4 18h10'), C(16, 18, 2), P('M18 18h2')], [C(14, 6, 2), C(8, 12, 2), C(16, 18, 2)]),
  'notifications': ([P(BELL), P('M10 19.5a2 2 0 0 0 4 0'), P('M12 3v1.5')], [P(BELL)]),
  'search': ([C(10.5, 10.5, 6), P('M15 15l5 5')], [C(10.5, 10.5, 6)]),
  'add': ([P('M12 5v14'), P('M5 12h14')], []),
  'back': ([P('M15 5l-7 7 7 7')], []),
  'close': ([P('M6 6l12 12'), P('M18 6 6 18')], []),
  'check': ([P('M5 12.5l4.5 4.5L19 7.5')], []),
  'warning': ([P(TRI), P('M12 9.5v4'), P('M12 16.75h.01')], [P(TRI)]),
  'emergency': ([P(DOME), R(5, 18, 14, 2.5, 1), P('M12 3.5v1.5'), P('M5.5 6l1.1 1.1'),
                 P('M18.5 6l-1.1 1.1'), P('M3.5 12h1.5'), P('M19 12h1.5')], [P(DOME)]),
  'profile': ([C(12, 8, 3.5), P('M5 20a7 7 0 0 1 14 0')], [C(12, 8, 3.5)]),
  'centre': ([P('M4 20.5h16'), P(CENTRE), P('M12 10v5'), P('M9.5 12.5h5')], [P(CENTRE)]),
}

HEAD = ('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">\n')

def svg(strokes, bodies):
    out = [HEAD]
    if bodies:
        out.append(' <g fill="#000" fill-opacity=".3" stroke="none">' + ''.join(bodies) + '</g>\n')
    out.append(' <g fill="none" stroke="#000" stroke-width="1.75" stroke-linecap="round" '
               'stroke-linejoin="round">' + ''.join(strokes) + '</g>\n</svg>\n')
    return ''.join(out)

if __name__ == '__main__':
    d = pathlib.Path(sys.argv[1]); d.mkdir(parents=True, exist_ok=True)
    for name, (s, b) in ICONS.items():
        (d / f'{name}.svg').write_text(svg(s, []))
        (d / f'{name}_filled.svg').write_text(svg(s, b))
    print(len(ICONS), 'icons ->', d)
