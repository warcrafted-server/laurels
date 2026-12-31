#!/usr/bin/env python3
"""Genera Data/Consumables.lua: qué hechizo lanza cada poción, comida, bebida, venda o elixir.

Uso: python tools/generar_consumibles.py [carpeta datos de wowdata]

El juego avisa del hechizo lanzado, no del objeto usado; con esta tabla se sabe qué se ha consumido.
"""
import collections
import json
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
WOWDATA = Path(sys.argv[1]) if len(sys.argv) > 1 else RAIZ.parents[1] / "wowdata" / "datos"
SETA = 210499  # emborracha, pero se come
CURA, ENERGIA, AURA, LANZA, EMBRIAGA = 10, 30, 6, 64, 100
REGENERA_VIDA, REGENERA_PODER = {20, 84, 88}, {21, 85, 110}


def tabla(nombre):
    with (WOWDATA / "db2" / f"{nombre}.jsonl").open(encoding="utf-8") as f:
        yield from map(json.loads, f)


def main():
    clase = {o["ID"]: o["SubclassID"] for o in tabla("Item") if o["ClassID"] == 0}
    nombre = {o["ID"]: o.get("Display_lang") or "" for o in tabla("ItemSparse") if o["ID"] in clase}
    efecto = {e["ID"]: e for e in tabla("ItemEffect") if e["TriggerType"] == 0 and e["SpellID"]}
    hechizos = collections.defaultdict(set)
    for x in tabla("itemxitemeffect"):
        if x["ItemID"] in clase and x["ItemEffectID"] in efecto and nombre.get(x["ItemID"]):
            hechizos[efecto[x["ItemEffectID"]]["SpellID"]].add(x["ItemID"])
    hace = collections.defaultdict(list)
    efectos_de = collections.defaultdict(list)
    for e in tabla("SpellEffect"):
        efectos_de[e["SpellID"]].append(e)
    for h in hechizos:  # la comida que da un beneficio lanza por detrás el hechizo de comer de siempre
        for e in efectos_de[h]:
            hace[h].append((e["Effect"], e["EffectAura"]))
            if e["Effect"] == LANZA:
                hace[h] += [(d["Effect"], d["EffectAura"]) for d in efectos_de[e["EffectTriggerSpell"]]]

    grupos = collections.defaultdict(set)
    for hechizo, objetos in hechizos.items():
        efectos, auras = {e for e, _ in hace[hechizo]}, {a for e, a in hace[hechizo] if e == AURA}
        for o in objetos:
            sub = clase[o]
            if "Healthstone" in nombre[o]:
                grupos["healthstone"].add(hechizo)
            elif sub == 1:
                if CURA in efectos:
                    grupos["healthpotion"].add(hechizo)
                if ENERGIA in efectos and "Rage" not in nombre[o]:
                    grupos["manapotion"].add(hechizo)
            elif sub == 2:
                grupos["elixir"].add(hechizo)
            elif sub == 3:
                grupos["flask"].add(hechizo)
            elif sub == 5:
                if auras & REGENERA_VIDA:
                    grupos["food"].add(hechizo)
                if auras & REGENERA_PODER or EMBRIAGA in efectos:
                    grupos["drink"].add(hechizo)
            elif sub == 7:
                grupos["bandage"].add(hechizo)
    # Las jarras de los festivales no están archivadas como bebida: se reconocen porque emborrachan.
    todos = {o["ID"] for o in tabla("Item") if o["ID"] != SETA}
    for x in tabla("itemxitemeffect"):
        hechizo = efecto.get(x["ItemEffectID"], {}).get("SpellID")
        if x["ItemID"] in todos and any(e["Effect"] == EMBRIAGA for e in efectos_de.get(hechizo, ())):
            grupos["drink"].add(hechizo)
    lineas = ["local ADDON, NS = ...", "-- Generado por tools/generar_consumibles.py: no se edita a mano.", "NS.Data = NS.Data or {}",
              "NS.Data.consumables = {"]
    for clave in sorted(grupos):
        lineas.append(f"    {clave} = {{ {', '.join(map(str, sorted(grupos[clave])))} }},")
        print(clave, len(grupos[clave]))
    lineas.append("}")
    (RAIZ / "Data" / "Consumables.lua").write_text("\n".join(lineas) + "\n", encoding="utf-8", newline="\n")


main()
