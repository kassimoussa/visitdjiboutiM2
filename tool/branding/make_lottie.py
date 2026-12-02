"""Animation Lottie du splash : 4 bandes aux couleurs du logo qui se remplissent
l'une après l'autre, restent un instant puis s'effacent (boucle de 2 s à 60 i/s)."""
import json
import sys

FR, OP = 60, 120
H = 12
BANDS = [  # (largeur, couleur) — proportions des groupes de lettres dji / bo / ut / i
    (120, "#0072CE"),
    (80, "#009639"),
    (80, "#B8790F"),
    (40, "#D7141A"),
]
GAP = 6
W = sum(w for w, _ in BANDS) + GAP * (len(BANDS) - 1)
EASE_OUT = {"i": {"x": [0.2, 0.2, 0.2], "y": [1, 1, 1]}, "o": {"x": [0.4, 0.4, 0.4], "y": [0, 0, 0]}}
EASE_1D = {"i": {"x": [0.4], "y": [1]}, "o": {"x": [0.6], "y": [0]}}


def rgb(h):
    return [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)] + [1]


def kf(points, ease):
    out = []
    for n, (t, v) in enumerate(points):
        k = {"t": t, "s": v}
        if n < len(points) - 1:
            k.update(ease)
        out.append(k)
    return out


layers, x = [], 0
for idx, (w, color) in enumerate(BANDS):
    start = idx * 12
    scale = kf([(0, [0, 100, 100])] * (start > 0) + [(start, [0, 100, 100]), (start + 20, [100, 100, 100]), (OP, [100, 100, 100])], EASE_OUT)
    opacity = kf([(0, [100]), (96, [100]), (114, [0]), (OP, [0])], EASE_1D)
    layers.append({
        "ddd": 0, "ind": idx + 1, "ty": 4, "nm": f"bande{idx + 1}", "sr": 1,
        "ks": {
            "o": {"a": 1, "k": opacity},
            "r": {"a": 0, "k": 0},
            "p": {"a": 0, "k": [x, H / 2, 0]},  # bord gauche : la bande grandit vers la droite
            "a": {"a": 0, "k": [0, 0, 0]},
            "s": {"a": 1, "k": scale},
        },
        "ao": 0,
        "shapes": [{
            "ty": "gr", "nm": "g",
            "it": [
                {"ty": "rc", "d": 1, "nm": "r", "s": {"a": 0, "k": [w, H]}, "p": {"a": 0, "k": [w / 2, 0]}, "r": {"a": 0, "k": H / 2}},
                {"ty": "fl", "nm": "f", "c": {"a": 0, "k": rgb(color)}, "o": {"a": 0, "k": 100}, "r": 1},
                {"ty": "tr", "p": {"a": 0, "k": [0, 0]}, "a": {"a": 0, "k": [0, 0]}, "s": {"a": 0, "k": [100, 100]},
                 "r": {"a": 0, "k": 0}, "o": {"a": 0, "k": 100}},
            ],
        }],
        "ip": 0, "op": OP, "st": 0, "bm": 0,
    })
    x += w + GAP

anim = {"v": "5.7.4", "fr": FR, "ip": 0, "op": OP, "w": W, "h": H, "nm": "splash_bandes",
        "ddd": 0, "assets": [], "layers": layers}
with open(sys.argv[1], "w", encoding="utf-8") as f:
    json.dump(anim, f, separators=(",", ":"))
print("ok", W, "x", H)
