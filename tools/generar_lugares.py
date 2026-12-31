#!/usr/bin/env python3
"""Genera Data/Places.lua: dónde está cada subzona de los logros de exploración y la entrada de cada mazmorra.

Uso: python tools/generar_lugares.py WorldMapOverlay.csv [carpeta datos de wowdata]

El CSV es la tabla del propio cliente, que wowdata no guarda:
https://wago.tools/db2/WorldMapOverlay/csv?build=1.60.1.71619
Cada criterio apunta a un trozo de mapa del dibujo antiguo. El dibujo de ahora tiene otro trozo para la
misma subzona, con el rectángulo que ocupa en el mapa; de ahí sale su posición en yardas. Si ese rectángulo
viene vacío, vale el antiguo: las dos ilustraciones colocan cada trozo en el mismo sitio.
"""
import collections
import csv
import json
import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
WOWDATA = Path(sys.argv[2]) if len(sys.argv) > 2 else RAIZ.parents[1] / "wowdata" / "datos"
ANCHO, ALTO = 1002, 668  # píxeles del mapa de zona sobre los que se miden los rectángulos
EXPLORAR = 43
# Mapa de cada mazmorra o banda y los logros que piden derrotar a alguien dentro.
DENTRO = {
    33: [631], 34: [633], 36: [628], 43: [630], 47: [635], 48: [632], 70: [638], 90: [634], 109: [641], 129: [636],
    189: [637], 209: [639], 229: [643, 1307], 230: [642], 249: [684], 289: [645], 309: [688, 560], 329: [646],
    349: [640], 389: [629], 409: [686], 429: [644], 469: [685], 509: [689], 531: [687],
}


def tabla(nombre):
    with (WOWDATA / "db2" / f"{nombre}.jsonl").open(encoding="utf-8") as f:
        yield from map(json.loads, f)


def rectangulo(v):
    # Kharanos tiene el borde de arriba por debajo del de abajo; el del dibujo sí es bueno.
    arriba = v["OffsetY"] if v["HitRectTop"] > v["HitRectBottom"] else v["HitRectTop"]
    return arriba, v["HitRectBottom"], v["HitRectLeft"], v["HitRectRight"]


def main():
    logros = {int(n) for n in re.findall(r'\{"zone",(\d+)', (RAIZ / "Data/Achievements.lua").read_text(encoding="utf-8"))}
    raiz = {a["Criteria_tree"]: a["ID"] for a in tabla("Achievement") if a["ID"] in logros}
    criterio = {c["ID"]: c["Asset"] for c in tabla("Criteria") if c["Type"] == EXPLORAR}
    trozos = collections.defaultdict(set)
    for n in tabla("CriteriaTree"):
        if n["Parent"] in raiz and n["CriteriaID"] in criterio:
            trozos[raiz[n["Parent"]]].add(criterio[n["CriteriaID"]])
    mapa_de = {x["UiMapArtID"]: x["UiMapID"] for x in tabla("uimapxmapart") if not x.get("PhaseID")}
    region = {}
    for x in tabla("UiMapAssignment"):
        if not x.get("AreaID") or x["UiMapID"] not in region:
            region[x["UiMapID"]] = (x["MapID"], x["Region"])
    tipo = {m["ID"]: m["Type"] for m in tabla("UiMap")}
    padre = {}
    for a in tabla("AreaTable"):
        padre[a["ID"]] = a["ParentAreaID"]

    por_id, por_area = {}, collections.defaultdict(list)
    with open(sys.argv[1], encoding="utf-8") as f:
        for fila in csv.DictReader(f):
            v = {k: int(x) for k, x in fila.items()}
            v["areas"] = [v[f"AreaID_{i}"] for i in range(4) if v[f"AreaID_{i}"]]
            v["mapa"] = mapa_de.get(v["UiMapArtID"])
            por_id[v["ID"]] = v
            if v["mapa"] in region and tipo.get(v["mapa"]) == 3:
                for a in v["areas"]:
                    por_area[a].append(v)

    faltan, lineas, total = [], [], 0
    for logro in sorted(trozos):
        fichas = []
        votos = collections.Counter(v["mapa"] for t in trozos[logro] for a in por_id.get(t, {}).get("areas", []) for v in por_area[a])
        for t in sorted(trozos[logro]):
            viejo = por_id.get(t)
            if not viejo:
                faltan.append((logro, t, "sin trozo"))
                continue
            nuevos = [viejo] if viejo["mapa"] in region else [v for a in viejo["areas"] for v in por_area[a]]
            v = max(nuevos, key=lambda n: (votos[n["mapa"]], n["areas"][:1] == viejo["areas"][:1]), default=None)
            mapa = v["mapa"] if v else votos.most_common(1)[0][0]
            r1, r2, r3, r4 = rectangulo(v if v and v["HitRectBottom"] else viejo)
            if not (r2 > r1 and r4 > r3):
                faltan.append((logro, t, viejo["areas"]))
                continue
            mundo, r = region[mapa]
            minx, miny, maxx, maxy = r[0], r[1], r[3], r[4]
            arriba = maxx - r1 / ALTO * (maxx - minx)
            abajo = maxx - r2 / ALTO * (maxx - minx)
            izquierda = maxy - r3 / ANCHO * (maxy - miny)
            derecha = maxy - r4 / ANCHO * (maxy - miny)
            fichas.append(f"{{{t},{viejo['areas'][0]},{mundo},{(arriba + abajo) / 2:.0f},{(izquierda + derecha) / 2:.0f},"
                          f"{(arriba - abajo) / 2:.0f},{(izquierda - derecha) / 2:.0f}}}")
        total += len(fichas)
        lineas.append(f"    [{logro}] = {{ {', '.join(fichas)} }},")
        print(logro, dict(votos.most_common(3)), len(fichas), "de", len(trozos[logro]))
    entradas = []
    for m in tabla("Map"):
        if m["ID"] in DENTRO:
            norte, oeste = m["Corpse"]
            entradas.append(f'    {{ {m["CorpseMapID"]}, {norte:.0f}, {oeste:.0f}, "{m["MapName_lang_esES"]}", "{m["MapName_lang"]}", '
                            f'{{ {", ".join(map(str, DENTRO[m["ID"]]))} }} }},')
    assert len(entradas) == len(DENTRO)
    texto = ["-- Generado por tools/generar_lugares.py: no editar.", "local _, NS = ...",
             "-- Subzonas de cada logro de exploración: { criterio, zona, mundo, norte, oeste, mitad del alto, mitad del ancho }, en yardas.",
             "NS.Data.places = {", *lineas, "}",
             "-- Entradas: { mundo, norte, oeste, nombre en español, nombre en inglés, logros que se consiguen dentro }.",
             "NS.Data.entrances = {", *entradas, "}", ""]
    (RAIZ / "Data/Places.lua").write_text("\n".join(texto), encoding="utf-8", newline="\n")
    print(total, "lugares;", len(faltan), "sin posición:", faltan)


if __name__ == "__main__":
    main()
