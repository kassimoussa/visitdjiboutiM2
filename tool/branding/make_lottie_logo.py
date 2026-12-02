"""Animation Lottie du logo texte : les lettres apparaissent une à une.

« visit » monte en fondu lettre par lettre, puis chaque lettre de « djibouti »
surgit dans sa couleur (petit rebond). Les points des i et du j sont des calques
à part : ils tombent d'en haut et rebondissent juste après leur lettre.
Durée 1,2 s, sans boucle : la dernière image est le logo complet, identique à
logo_texte.png.

Les contours viennent des mêmes polices et de la même mise en page que
make_logo.py (même dossier fonts/, voir sa docstring).
Usage : python tool/branding/make_lottie_logo.py assets/animations/splash_logo.json
"""
import json
import sys

from fontTools.pens.basePen import BasePen
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.transformPen import TransformPen

import make_logo as ml

FR = 60
OP = 72  # 1,2 s ; la dernière lettre finit vers l'image 58


class LottiePathPen(BasePen):
    """Contours de glyphe -> chemins Lottie (v / i / o, tangentes relatives)."""

    def __init__(self, glyphSet):
        super().__init__(glyphSet)
        self.paths, self._v, self._i, self._o = [], None, None, None

    def _moveTo(self, p):
        self._v, self._i, self._o = [list(p)], [[0, 0]], [[0, 0]]

    def _lineTo(self, p):
        self._v.append(list(p)); self._i.append([0, 0]); self._o.append([0, 0])

    def _curveToOne(self, c1, c2, p):
        cur = self._v[-1]
        self._o[-1] = [c1[0] - cur[0], c1[1] - cur[1]]
        self._v.append(list(p)); self._i.append([c2[0] - p[0], c2[1] - p[1]]); self._o.append([0, 0])

    def _closePath(self):
        v, i, o = self._v, self._i, self._o
        if len(v) > 1 and abs(v[-1][0] - v[0][0]) < 1e-6 and abs(v[-1][1] - v[0][1]) < 1e-6:
            i[0] = i[-1]
            v, i, o = v[:-1], i[:-1], o[:-1]
        r = lambda pts: [[round(a, 2), round(b, 2)] for a, b in pts]
        self.paths.append({"c": True, "v": r(v), "i": r(i), "o": r(o)})

    _endPath = _closePath


def rgb(h):
    return [int(h[k:k + 2], 16) / 255 for k in (1, 3, 5)] + [1]


def kf(points, ease):
    out = []
    for n, (t, v) in enumerate(points):
        k = {"t": t, "s": v}
        if n < len(points) - 1:
            k.update(ease)
        out.append(k)
    return out


E3 = {"i": {"x": [0.3, 0.3, 0.3], "y": [1, 1, 1]}, "o": {"x": [0.5, 0.5, 0.5], "y": [0, 0, 0]}}
E1 = {"i": {"x": [0.3], "y": [1]}, "o": {"x": [0.5], "y": [0]}}


def letters():
    """(contours, couleur, centre x, ligne de base, ligne) pour chaque lettre."""
    from fontTools.ttLib import TTFont
    out = []
    colors = [ml.LIGHT["ink"]] * 5 + [c for c, n in zip(ml.LIGHT["bands"], ml.GROUPS) for _ in range(n)]
    k = 0
    for line_no, (text, font, wght, size, base) in enumerate(ml.LINES):
        fp = ml.static_font(font, wght)
        f, names, xs, scale = ml.layout(text, fp, size)
        gs = f.getGlyphSet()
        for n, x in zip(names, xs):
            t = (scale, 0, 0, -scale, x, base)
            pen, bp = LottiePathPen(gs), BoundsPen(gs)
            gs[n].draw(TransformPen(pen, t))
            gs[n].draw(TransformPen(bp, t))
            x0, _, x1, _ = bp.bounds
            body, dot = split_dot(pen.paths) if text[len([o for o in out if o[4] == line_no])] in "ij" else (pen.paths, None)
            out.append((body, colors[k], (x0 + x1) / 2, base, line_no, bp.bounds, dot))
            k += 1
    return out


def path_box(p):
    xs = [v[0] for v in p["v"]]; ys = [v[1] for v in p["v"]]
    return min(xs), min(ys), max(xs), max(ys)


def split_dot(paths):
    """Sépare le point (contour entièrement au-dessus des autres) du corps de la lettre."""
    for n, p in enumerate(paths):
        others = paths[:n] + paths[n + 1:]
        if others and path_box(p)[3] < min(path_box(o)[1] for o in others):
            return others, p
    raise ValueError("point introuvable")


def shape_layer(ind, name, paths, color, X0, Y0, anchor, pos, scl, opa):
    shift = lambda pts: [[a - X0, b - Y0] for a, b in pts]
    shapes = [{"ty": "sh", "nm": f"c{j}", "ks": {"a": 0, "k": {"c": True, "v": shift(p["v"]), "i": p["i"], "o": p["o"]}}}
              for j, p in enumerate(paths)]
    return {
        "ddd": 0, "ind": ind, "ty": 4, "nm": name, "sr": 1,
        "ks": {"o": opa, "r": {"a": 0, "k": 0}, "p": pos, "a": {"a": 0, "k": [*anchor, 0]}, "s": scl},
        "ao": 0,
        "shapes": [{"ty": "gr", "nm": "g", "it": shapes + [
            {"ty": "fl", "nm": "f", "c": {"a": 0, "k": rgb(color)}, "o": {"a": 0, "k": 100}, "r": 1},
            {"ty": "tr", "p": {"a": 0, "k": [0, 0]}, "a": {"a": 0, "k": [0, 0]}, "s": {"a": 0, "k": [100, 100]},
             "r": {"a": 0, "k": 0}, "o": {"a": 0, "k": 100}},
        ]}],
        "ip": 0, "op": OP, "st": 0, "bm": 0,
    }


def dot_layer(ind, dot, color, X0, Y0, t0):
    """Le point tombe de 70 px, dépasse un peu, puis se pose."""
    x0, y0, x1, y1 = path_box(dot)
    ax, ay = (x0 + x1) / 2 - X0, (y0 + y1) / 2 - Y0
    pos = {"a": 1, "k": kf([(t0, [ax, ay - 70, 0]), (t0 + 10, [ax, ay + 6, 0]), (t0 + 16, [ax, ay, 0])], E3)}
    opa = {"a": 1, "k": kf([(t0, [0]), (t0 + 5, [100])], E1)}
    return shape_layer(ind, f"point{ind}", [dot], color, X0, Y0, (ax, ay), pos, {"a": 0, "k": [100, 100, 100]}, opa)


def main():
    ls = letters()
    # Cadre serré sur le dessin : même proportion que logo_texte.png (recadré pareil).
    X0 = min(l[5][0] for l in ls); Y0 = min(l[5][1] for l in ls)
    X1 = max(l[5][2] for l in ls); Y1 = max(l[5][3] for l in ls)
    W, H = X1 - X0, Y1 - Y0
    layers = []
    vi = di = 0
    for paths, color, cx, base, line_no, _, dot in ls:
        ax, ay = cx - X0, base - Y0  # point d'ancrage : milieu de la lettre, sur la ligne de base
        if line_no == 0:  # « visit » : fondu + montée de 18 px
            t0 = vi * 3; vi += 1
            pos = {"a": 1, "k": kf([(t0, [ax, ay + 18, 0]), (t0 + 18, [ax, ay, 0])], E3)}
            scl = {"a": 0, "k": [100, 100, 100]}
            opa = {"a": 1, "k": kf([(t0, [0]), (t0 + 14, [100])], E1)}
        else:  # « djibouti » : surgit avec un léger rebond
            t0 = 12 + di * 4; di += 1
            pos = {"a": 0, "k": [ax, ay, 0]}
            scl = {"a": 1, "k": kf([(t0, [0, 0, 100]), (t0 + 12, [112, 112, 100]), (t0 + 20, [100, 100, 100])], E3)}
            opa = {"a": 1, "k": kf([(t0, [0]), (t0 + 6, [100])], E1)}
        layers.append(shape_layer(len(layers) + 1, f"lettre{len(layers) + 1}", paths, color, X0, Y0, (ax, ay), pos, scl, opa))
        if dot:
            layers.append(dot_layer(len(layers) + 1, dot, color, X0, Y0, t0 + (8 if line_no == 0 else 10)))
    assert max(k["t"] for l in layers for p in ("p", "s", "o") if l["ks"][p]["a"] for k in l["ks"][p]["k"]) <= OP
    anim ={"v": "5.7.4", "fr": FR, "ip": 0, "op": OP, "w": round(W), "h": round(H), "nm": "splash_logo",
            "ddd": 0, "assets": [], "layers": layers}
    with open(sys.argv[1], "w", encoding="utf-8") as f:
        json.dump(anim, f, separators=(",", ":"))
    print("ok", round(W), "x", round(H), len(layers), "calques (lettres et points)")


if __name__ == "__main__":
    main()
