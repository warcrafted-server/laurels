"""Saca de la descarga de la API oficial los logros de seleccion.txt, en todos los idiomas.

Uso: python -I extraer.py <retail.sqlite> <carpeta db2 de wowdata>
"""
import json
import sqlite3
import sys
from collections import Counter, defaultdict
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")
AQUI = Path(__file__).parent
base, db2 = Path(sys.argv[1]), Path(sys.argv[2])


def tabla(nombre):
    with open(db2 / f"{nombre}.jsonl", encoding="utf-8") as archivo:
        return [json.loads(linea) for linea in archivo]


def hojas(nodo):
    hijos = nodo.get("child_criteria") or []
    return [h for hijo in hijos for h in hojas(hijo)] if hijos else [nodo]


retail = {}
for ruta, texto in sqlite3.connect(base).execute("select ruta, json from r where ruta like '%/achievement/%'"):
    retail[int(ruta.rsplit("/", 1)[1])] = json.loads(texto)
cliente = {a["ID"]: a for a in tabla("Achievement")}
criterios = {c["ID"]: c for c in tabla("Criteria")}
arbol = {t["ID"]: t for t in tabla("CriteriaTree")}

salida, grupo, faltan, resumen = [], None, [], defaultdict(Counter)
for linea in (AQUI / "seleccion.txt").read_text(encoding="utf-8").splitlines():
    if linea.startswith("["):
        grupo = linea.strip("[]")
        continue
    if linea.startswith("#"):
        continue
    for numero in map(int, linea.split()):
        dato = retail.get(numero)
        if not dato:
            faltan.append(numero)
            continue
        partes = []
        for h in hojas(dato.get("criteria") or {}):
            nodo = arbol.get(h.get("id"))
            c = criterios.get(nodo["CriteriaID"]) if nodo else None
            partes.append({"id": h.get("id"), "texto": h.get("description"), "cantidad": h.get("amount"),
                           "logro": (h.get("achievement") or {}).get("id"),
                           "cliente": [c["ID"], c["Type"], c["Asset"]] if c else None})
        salida.append({
            "id": numero, "grupo": grupo, "nombre": dato["name"], "texto": dato["description"],
            "puntos": dato.get("points", 0), "orden": dato.get("display_order"),
            "faccion": ((dato.get("requirements") or {}).get("faction") or {}).get("type"),
            "siguiente": (dato.get("next_achievement") or {}).get("id"),
            "operador": ((dato.get("criteria") or {}).get("operator") or {}).get("type"),
            "cantidad": (dato.get("criteria") or {}).get("amount"),
            "enCliente": numero in cliente, "criterios": partes})
        r = resumen[grupo]
        r["logros"] += 1
        r["en el cliente"] += numero in cliente
        r["criterios"] += len(partes)
        r["criterios en el cliente"] += sum(1 for p in partes if p["cliente"])
(AQUI / "logros.json").write_text(json.dumps(salida, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
print("no están en la descarga:", faltan)
for g, r in resumen.items():
    print(g, dict(r))
print("total", len(salida))
