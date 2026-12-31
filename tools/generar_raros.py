#!/usr/bin/env python3
"""Genera Data/Rares.lua: dónde se ha visto a cada criatura rara de los logros.

Uso: python tools/generar_raros.py [carpeta datos de wowdata]

Solo entran posiciones apuntadas al jugar: las de WowdataCollector (obs_wdc_npc_pos) y las que comparten los jugadores
por la web (web_npc_pos). Las de Questie u otras bases de datos no se pueden publicar aquí.
Las de la web que solo ha enviado una persona valen si WowdataCollector no tiene ninguna de esa criatura.
"""
import collections
import json
import re
import sqlite3
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
WOWDATA = Path(sys.argv[1]) if len(sys.argv) > 1 else RAIZ.parents[1] / "wowdata" / "datos"
JUNTOS, SITIOS = 60, 8  # yardas para ser el mismo sitio, y cuántos se guardan de cada una


def regiones():
    """Mapa del juego -> (mundo, rectángulo en yardas)."""
    todas = {}
    with (WOWDATA / "db2" / "UiMapAssignment.jsonl").open(encoding="utf-8") as f:
        for x in map(json.loads, f):
            if not x.get("AreaID") or x["UiMapID"] not in todas:
                todas[x["UiMapID"]] = (x["MapID"], x["Region"])
    return todas


def main():
    lua = (RAIZ / "Data/Achievements.lua").read_text(encoding="utf-8")
    raras = {int(n) for n in re.findall(r"\[(\d+)\]=true", re.search(r"NS\.Data\.rare = \{(.*?)\}", lua, re.S)[1])}
    # Varias criaturas pueden contar como una sola.
    clave = {int(a): int(b) for a, b in re.findall(r"\[(\d+)\]=(\d+)", re.search(r"NS\.Data\.kill = \{(.*?)\}", lua, re.S)[1])}
    base = sqlite3.connect(f"{(WOWDATA / 'wow.sqlite').resolve().as_uri()}?mode=ro", uri=True)
    propias = base.execute("SELECT npc_id, map_id, x, y FROM obs_wdc_npc_pos WHERE x > 0 AND y > 0").fetchall()
    con = {clave.get(n) for n, *_ in propias}
    web = [fila[:4] for fila in base.execute("SELECT npc_id, map_id, x, y, instalaciones FROM web_npc_pos WHERE x > 0 AND y > 0")
           if fila[4] >= 2 or clave.get(fila[0]) not in con]
    region = regiones()
    sitios = collections.defaultdict(list)
    for npc, mapa, x, y in sorted(propias) + sorted(web):
        rara = clave.get(npc)
        if rara not in raras or mapa not in region:
            continue
        mundo, r = region[mapa]
        norte, oeste = r[3] - y * (r[3] - r[0]), r[4] - x * (r[4] - r[1])
        cerca = next((s for s in sitios[rara] if s[0] == mundo and (s[1] - norte) ** 2 + (s[2] - oeste) ** 2 <= JUNTOS ** 2), None)
        if cerca:
            cerca[3] += 1
        else:
            sitios[rara].append([mundo, norte, oeste, 1])
    filas = []
    for rara, lista in sorted(sitios.items()):
        lista.sort(key=lambda s: (-s[3], s[0], s[1], s[2]))
        filas.append(f"    [{rara}]={{" + ",".join("{%d,%.0f,%.0f}" % tuple(s[:3]) for s in lista[:SITIOS]) + "},")
    texto = ("-- Generado por tools/generar_raros.py: no editar a mano.\n-- [criatura] = { { mundo, norte, oeste } }, en yardas, "
             "de más vista a menos.\nlocal _, NS = ...\nNS.Data.rares = {\n" + "\n".join(filas) + "\n}\n")
    (RAIZ / "Data/Rares.lua").write_text(texto, encoding="utf-8", newline="\n")
    print(f"{len(filas)} de {len(raras)} raros con posición")


if __name__ == "__main__":
    main()
