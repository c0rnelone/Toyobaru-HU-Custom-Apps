#!/usr/bin/env python3
"""Comprueba los XML generados (estructura que exige fl.lang.Locale, claves, placeholders, locales)
y estima qué textos no caben en su hueco (DejaVu Sans como aproximación de Verdana)."""
import glob, os, re
import xml.etree.ElementTree as ET

here = os.path.dirname(os.path.abspath(__file__))
src = os.path.join(here, "..", "src")
xmls = glob.glob(os.path.join(here, "*.xml"))
data = {}
for p in xmls:
    root = ET.parse(p).getroot()
    f = list(root)[0]
    assert root.tag == "xliff" and f.tag == "file" and [c.tag for c in f][1] == "body", p
    d = {u.get("resname"): u.find("source").text for u in f.find("body")}
    assert all(d.values()), p
    data[os.path.basename(p).split("Appdoor_")[1][:-4]] = d

en = data["English"]
ph = lambda s: sorted(re.findall(r"\{\d\}", s))
for lang, d in data.items():
    assert d.keys() == en.keys(), lang
    for k in en:
        assert ph(d[k]) == ph(en[k]), (lang, k)

code = "".join(open(p, encoding="utf-8").read() for p in glob.glob(os.path.join(src, "**", "*.as"), recursive=True))
used = set(re.findall(r'str\("(APD_\w+)"', code))
print("claves en código sin XML:", used - en.keys(), "| claves XML sin uso:", en.keys() - used)

reg = dict(re.findall(r'\["(\w\w-\w\w)", "(\w+)"\]', code))
print("locales registrados:", len(reg), "| ficheros referenciados:", len(set(reg.values())),
      "| sin XML:", set(reg.values()) - data.keys(), "| XML sin locale:", data.keys() - set(reg.values()))
print("XML:", len(data), "| claves:", len(en))

try:
    from PIL import ImageFont
    import subprocess
    font_path = subprocess.check_output(["fc-match", "-f", "%{file}", "DejaVu Sans"], text=True)
except Exception as e:
    print("sin medición de anchos:", e)
    raise SystemExit
print("fuente de medida:", font_path)
# clave: (tamaño, ancho máximo en px)
BOX = {"BTN_OPEN": (12, 90), "BTN_INSTALL": (12, 90), "BTN_CANCEL": (12, 146), "BTN_CONFIRM": (12, 196),
       "BTN_BACK": (12, 126), "SUBTITLE": (11, 250), "COL_APP": (10, 400), "COL_STATUS": (10, 140),
       "COL_ACTION": (10, 105), "ST_ACTIVE": (12, 125), "ST_STAGED": (12, 125),
       "FOOT_INIT": (11, 396), "FOOT_MISSING": (11, 396), "FOOT_CONNECTED": (11, 396),
       "OPEN_PENDING": (11, 396), "ERR_NOT_STAGED": (11, 396), "ERR_WRITE": (11, 396),
       "CONSENT_TITLE": (16, 396), "CONSENT_VERSION": (12, 396), "CONSENT_SOURCE": (11, 396),
       "CONSENT_SHA": (11, 396), "CONSENT_WARN": (10, 396), "PROG_TITLE": (16, 396),
       "PROG_WAITING": (12, 396), "PROG_WAIT_COMMIT": (12, 396), "PROG_COMMITTED": (12, 396),
       "PROG_REJECT": (12, 396), "SAFE_MODE": (13, 396)}
skip = {"Arabic", "Hebrew", "Thai", "Japanese", "Korean", "Simplified_Chinese", "Traditional_Chinese"}
sample = {"{0}": "3", "{1}": "3"}
bad = 0
for lang, d in sorted(data.items()):
    if lang in skip:
        continue
    for k, (size, maxw) in BOX.items():
        s = d["APD_" + k]
        if k in ("FOOT_MISSING",):
            s = s.replace("{0}", "/data/apps")
        elif k in ("OPEN_PENDING", "ERR_NOT_STAGED", "ERR_WRITE"):
            s = s.replace("{0}", "demo-app")
        else:
            for a, b in sample.items():
                s = s.replace(a, b)
        w = ImageFont.truetype(font_path, size).getlength(s)
        if w > maxw:
            bad += 1
            print("NO CABE %-10s %-18s %4.0f>%d  %s" % (lang, k, w, maxw, s))
print("desbordes:", bad, "(sin medir:", ", ".join(sorted(skip)) + ")")
