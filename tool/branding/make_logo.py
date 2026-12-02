"""Vectorise le logo texte Visit Djibouti (variante « Bandes ») et l'exporte.

Sorties (dans le dossier donné en argument) :
  logo_texte.svg             texte en tracés, couleurs fond clair
  logo_texte.png             fond transparent, 1040 px de large (4x -> 260 dp)
  logo_texte_dark.png        idem, couleurs fond sombre
  splash_android12.png       960x960, logo dans le cercle visible d'Android 12

Prérequis : pip install fonttools pillow, et les polices variables Google Fonts
(licence OFL) dans fonts/ à côté de ce script :
  fonts/Outfit.ttf  <- github.com/google/fonts/raw/main/ofl/outfit/Outfit[wght].ttf
  fonts/Jost.ttf    <- github.com/google/fonts/raw/main/ofl/jost/Jost[wght].ttf
Usage : python tool/branding/make_logo.py assets/images
"""
import sys
from pathlib import Path

from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).parent
OUT = Path(sys.argv[1])

LIGHT = dict(ink="#1D2233", bands=["#0072CE", "#009639", "#B8790F", "#D7141A"])
DARK = dict(ink="#FFFFFF", bands=["#6AB2E7", "#2BC25A", "#F2C46D", "#FF5252"])
GROUPS = [3, 2, 2, 1]  # lettres de « djibouti » par couleur : dji / bo / ut / i

# (texte, police variable, graisse, taille, ligne de base) — mêmes valeurs que l'aperçu validé
LINES = [
    ("visit", "Jost.ttf", 600, 66, 72),
    ("djibouti", "Outfit.ttf", 800, 140, 196),
]


def static_font(name, wght):
    path = HERE / "fonts" / f"{Path(name).stem}-{wght}.ttf"
    if not path.exists():
        f = instantiateVariableFont(TTFont(HERE / "fonts" / name), {"wght": wght})
        f.save(path)
    return path


def layout(text, font_path, size):
    """Positions des glyphes (avances seules), centrées sur x=0."""
    f = TTFont(font_path)
    cmap, hmtx, upem = f.getBestCmap(), f["hmtx"], f["head"].unitsPerEm
    scale = size / upem
    names = [cmap[ord(c)] for c in text]
    xs, x = [], 0.0
    for n in names:
        xs.append(x)
        x += hmtx[n][0] * scale
    return f, names, [v - x / 2 for v in xs], scale


def build():
    lines = []
    for text, font, wght, size, base in LINES:
        fp = static_font(font, wght)
        f, names, xs, scale = layout(text, fp, size)
        gs = f.getGlyphSet()
        bounds = BoundsPen(gs)
        ds = []
        for n, x in zip(names, xs):
            t = (scale, 0, 0, -scale, x, base)
            svg = SVGPathPen(gs)
            gs[n].draw(TransformPen(svg, t))
            gs[n].draw(TransformPen(bounds, t))
            ds.append(svg.getCommands())
        lines.append(dict(text=text, font=fp, size=size, base=base, xs=xs,
                          ds=ds, bbox=bounds.bounds))
    return lines


def write_svg(lines, colors, path):
    x0 = min(l["bbox"][0] for l in lines)
    y0 = min(l["bbox"][1] for l in lines)
    x1 = max(l["bbox"][2] for l in lines)
    y1 = max(l["bbox"][3] for l in lines)
    pad = (y1 - y0) * 0.06
    vb = f"{x0 - pad:.1f} {y0 - pad:.1f} {x1 - x0 + 2 * pad:.1f} {y1 - y0 + 2 * pad:.1f}"
    visit, dj = lines
    parts = [f'<path fill="{colors["ink"]}" d="{"".join(visit["ds"])}"/>']
    i = 0
    for c, n in zip(colors["bands"], GROUPS):
        parts.append(f'<path fill="{c}" d="{"".join(dj["ds"][i:i + n])}"/>')
        i += n
    path.write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{vb}" role="img" aria-label="Visit Djibouti">\n'
        + "\n".join(parts) + "\n</svg>\n", encoding="utf-8")


def render_png(lines, colors, width):
    """Rendu FreeType de la même mise en page, recadré, à la largeur demandée."""
    k = 8  # unités SVG -> pixels avant recadrage (suréchantillonnage)
    W, H = 600 * k, 260 * k
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for i, l in enumerate(lines):
        font = ImageFont.truetype(str(l["font"]), l["size"] * k)
        if i == 0:
            cols = [colors["ink"]] * len(l["text"])
        else:
            cols = [c for c, n in zip(colors["bands"], GROUPS) for _ in range(n)]
        for ch, x, c in zip(l["text"], l["xs"], cols):
            mask = Image.new("L", (W, H), 0)
            ImageDraw.Draw(mask).text(((300 + x) * k, l["base"] * k), ch, font=font, fill=255, anchor="ls")
            img.paste(Image.new("RGBA", (W, H), c), (0, 0), mask)
    img = img.crop(img.getbbox())
    h = round(img.height * width / img.width)
    return img.resize((width, h), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    lines = build()
    write_svg(lines, LIGHT, OUT / "logo_texte.svg")
    render_png(lines, LIGHT, 1040).save(OUT / "logo_texte.png", optimize=True)
    render_png(lines, DARK, 1040).save(OUT / "logo_texte_dark.png", optimize=True)
    # Android 12 : icône 960x960 dont seul un cercle de 640 px est visible.
    sq = Image.new("RGBA", (960, 960), (0, 0, 0, 0))
    logo = render_png(lines, LIGHT, 560)
    sq.paste(logo, ((960 - logo.width) // 2, (960 - logo.height) // 2), logo)
    sq.save(OUT / "splash_android12.png", optimize=True)
    make_icons(lines, OUT.parent / "icon")
    print("ok", [p.name for p in OUT.iterdir()])


def make_icons(lines, out):
    """Icône de l'app (flutter_launcher_icons) à partir du logo texte.

    app_icon.png             1024x1024, fond blanc, logo à 80 % de la largeur (iOS, Android ancien)
    app_icon_foreground.png  1024x1024 transparent, logo à 60 % : le premier plan d'une
                             icône adaptative Android peut être découpé en cercle de 66 %,
                             le logo (2,4:1) doit tenir dans ce cercle.
    """
    out.mkdir(parents=True, exist_ok=True)
    for name, width, bg in (("app_icon.png", 820, (255, 255, 255, 255)),
                            ("app_icon_foreground.png", 600, (0, 0, 0, 0))):
        sq = Image.new("RGBA", (1024, 1024), bg)
        logo = render_png(lines, LIGHT, width)
        sq.paste(logo, ((1024 - logo.width) // 2, (1024 - logo.height) // 2), logo)
        sq.save(out / name, optimize=True)


if __name__ == "__main__":
    main()
