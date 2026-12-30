"""Makes the pictures of the README files: python docs/pictures/make.py

Words are in texts.json, the design is in picture.html. Needs Playwright with
Chromium, Pillow, and the Noto Sans CJK fonts for Chinese, Japanese and Korean.
"""
import io
import json
import pathlib

from PIL import Image
from playwright.sync_api import sync_playwright

here = pathlib.Path(__file__).resolve().parent
out = here.parent / 'images'
out.mkdir(exist_ok=True)
texts = json.loads((here / 'texts.json').read_text(encoding='utf-8'))
with sync_playwright() as p:
    page = p.chromium.launch().new_page(viewport={'width': 1000, 'height': 1000}, device_scale_factor=1.6)
    page.goto((here / 'picture.html').as_uri())
    for lang, words in texts.items():
        for name in ('overview', 'sign-in', 'board'):
            page.evaluate('([l, n, t]) => fill(l, n, t)', [lang, name, words])
            page.evaluate('document.fonts.ready.then(() => 1)')
            for problem in page.evaluate('([l, n, t]) => fill(l, n, t)', [lang, name, words]):
                print(lang, name, 'does not fit:', problem)
            shot = page.locator('.' + name).screenshot(omit_background=True)
            Image.open(io.BytesIO(shot)).save(out / f'{name}.{lang}.webp', quality=88, method=6)
