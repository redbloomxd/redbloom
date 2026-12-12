#!/usr/bin/env python3
"""Material You: цвета из обоев -> colors.json. Использование: colors.py <картинка> <выход.json> [вариант]"""
import json, re, sys, warnings
warnings.filterwarnings("ignore")
from PIL import Image
from materialyoucolor.quantize import QuantizeCelebi
from materialyoucolor.score.score import Score
from materialyoucolor.hct import Hct
from materialyoucolor.dynamiccolor.material_dynamic_colors import MaterialDynamicColors as M
from materialyoucolor.scheme.scheme_tonal_spot import SchemeTonalSpot
from materialyoucolor.scheme.scheme_vibrant import SchemeVibrant
from materialyoucolor.scheme.scheme_expressive import SchemeExpressive
from materialyoucolor.scheme.scheme_fidelity import SchemeFidelity
from materialyoucolor.scheme.scheme_neutral import SchemeNeutral
from materialyoucolor.scheme.scheme_content import SchemeContent
from materialyoucolor.scheme.scheme_monochrome import SchemeMonochrome
from materialyoucolor.scheme.scheme_rainbow import SchemeRainbow
from materialyoucolor.scheme.scheme_fruit_salad import SchemeFruitSalad

VARIANTS = {
    "tonalspot": SchemeTonalSpot, "vibrant": SchemeVibrant, "expressive": SchemeExpressive,
    "fidelity": SchemeFidelity, "neutral": SchemeNeutral, "content": SchemeContent,
    "monochrome": SchemeMonochrome, "rainbow": SchemeRainbow, "fruitsalad": SchemeFruitSalad,
}
ROLES = ["primary", "onPrimary", "primaryContainer", "onPrimaryContainer",
         "secondary", "onSecondary", "secondaryContainer", "onSecondaryContainer",
         "tertiary", "onTertiary", "tertiaryContainer", "onTertiaryContainer",
         "error", "onError", "surface", "onSurface", "onSurfaceVariant",
         "surfaceVariant", "outline", "outlineVariant",
         "surfaceContainerLowest", "surfaceContainerLow", "surfaceContainer",
         "surfaceContainerHigh", "surfaceContainerHighest", "inverseSurface", "inversePrimary"]

def hexof(h):
    n = h.to_int() & 0xFFFFFF
    return "#%06x" % n

def main():
    src, out = sys.argv[1], sys.argv[2]
    variant = sys.argv[3] if len(sys.argv) > 3 else "tonalspot"
    img = Image.open(src).convert("RGB")
    img.thumbnail((128, 128))
    pixels = [0xFF000000 | (r << 16) | (g << 8) | b for r, g, b in img.getdata()]
    colors = QuantizeCelebi(pixels, 128)
    argb = Score.score(colors)[0]
    scheme = VARIANTS.get(variant, SchemeTonalSpot)(Hct.from_int(argb), True, 0.0)
    res = {}
    for r in ROLES:
        dc = getattr(M, r, None)
        if dc is not None:
            res[re.sub(r"([A-Z])", lambda m: "_" + m.group(1).lower(), r)] = hexof(dc.get_hct(scheme))
    res["source"] = "#%06x" % (argb & 0xFFFFFF)
    with open(out, "w") as f:
        json.dump(res, f, indent=2)
    if len(sys.argv) > 4:
        with open(sys.argv[4], "w") as f:
            f.write('layout {\n    border {\n        active-color "%s"\n        inactive-color "%s"\n        urgent-color "%s"\n    }\n}\noverview {\n    backdrop-color "%s"\n}\n' % (res["primary"], res["outline_variant"], res["error"], res["surface"]))
    print(json.dumps(res))

main()
