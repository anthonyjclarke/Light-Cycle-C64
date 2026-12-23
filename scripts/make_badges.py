#!/usr/bin/env python3
"""Write the README's status badges as local SVG files in docs/images/badges/.

The handbook generator rejects remote images, so the badges are drawn here, the same way as in my
Light Cycle C16 and Tycoon Tex remixes. Edit BADGES and run `make badges` when the version or the
status changes.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BADGES = [  # file, label, value, colour
    ('release', 'release', 'v0.11.1', '#007ec6'),
    ('platform', 'platform', 'Commodore 64', '#6a5acd'),
    ('video', 'video', 'PAL and NTSC', '#4c1'),
    ('toolchain', 'toolchain', 'cc65', '#555'),
    ('emulator', 'emulator', 'VICE 3.10', '#555'),
    ('status', 'status', 'Remix in development', '#dfb317'),
]
def width(text):
    return round(len(text) * 6.5 + 10)


def badge(label, value, colour):
    left, right = width(label), width(value)
    total = left + right
    text = f'{label}: {value}'
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{total}" height="20" role="img" aria-label="{text}">\n'
            f'<title>{text}</title>\n'
            '<linearGradient id="s" x2="0" y2="100%"><stop offset="0" stop-color="#bbb" stop-opacity=".1"/>'
            '<stop offset="1" stop-opacity=".1"/></linearGradient>\n'
            f'<clipPath id="r"><rect width="{total}" height="20" rx="3" fill="#fff"/></clipPath>\n'
            f'<g clip-path="url(#r)"><rect width="{left}" height="20" fill="#555"/>'
            f'<rect x="{left}" width="{right}" height="20" fill="{colour}"/>'
            f'<rect width="{total}" height="20" fill="url(#s)"/></g>\n'
            '<g fill="#fff" text-anchor="middle" font-family="Verdana,Geneva,DejaVu Sans,sans-serif" font-size="11">\n'
            f'<text x="{left / 2}" y="15" fill="#010101" fill-opacity=".3">{label}</text>'
            f'<text x="{left / 2}" y="14">{label}</text>\n'
            f'<text x="{left + right / 2}" y="15" fill="#010101" fill-opacity=".3">{value}</text>'
            f'<text x="{left + right / 2}" y="14">{value}</text>\n</g></svg>\n')


if __name__ == '__main__':
    folder = ROOT / 'docs/images/badges'
    folder.mkdir(parents=True, exist_ok=True)
    for name, label, value, colour in BADGES:
        (folder / f'{name}.svg').write_text(badge(label, value, colour))
