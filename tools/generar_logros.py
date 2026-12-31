#!/usr/bin/env python3
"""Genera Data/Achievements.lua a partir de tools/datos.

Uso: python tools/generar_logros.py [carpeta datos de wowdata]

tools/datos/reglas.json (sale de hacer_reglas.py) dice cómo se comprueba cada logro;
logros.json, sus textos oficiales; iconos.json, su icono. Aquí se adaptan los textos
que en Forever no serían ciertos y se convierte cada regla en criterios sencillos.
"""
import json
import re
import sqlite3
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
DATOS = RAIZ / "tools" / "datos"
WOWDATA = Path(sys.argv[1]) if len(sys.argv) > 1 else RAIZ.parents[1] / "wowdata" / "datos"

MASCARA_TITULO = {t["ID"]: t["Mask_ID"] for t in map(json.loads, (WOWDATA / "db2" / "CharTitles.jsonl").open(encoding="utf-8"))}

CATEGORIAS = [
    # clave, madre, español, inglés
    ("character", None, "Personaje", "Character"),
    ("quests", None, "Misiones", "Quests"),
    ("exploration", None, "Exploración", "Exploration"),
    ("kingdoms", "exploration", "Reinos del Este", "Eastern Kingdoms"),
    ("kalimdor", "exploration", "Kalimdor", "Kalimdor"),
    ("rares", "exploration", "Criaturas raras", "Rare Creatures"),
    ("pvp", None, "Jugador contra Jugador", "Player vs. Player"),
    ("alterac", "pvp", "Valle de Alterac", "Alterac Valley"),
    ("arathi", "pvp", "Cuenca de Arathi", "Arathi Basin"),
    ("warsong", "pvp", "Garganta Grito de Guerra", "Warsong Gulch"),
    ("instances", None, "Mazmorras y bandas", "Dungeons & Raids"),
    ("dungeons", "instances", "Mazmorras", "Dungeons"),
    ("raids", "instances", "Bandas", "Raids"),
    ("professions", None, "Profesiones", "Professions"),
    ("cooking", "professions", "Cocina", "Cooking"),
    ("fishing", "professions", "Pesca", "Fishing"),
    ("firstaid", "professions", "Primeros auxilios", "First Aid"),
    ("reputation", None, "Reputación", "Reputation"),
    ("events", None, "Eventos del mundo", "World Events"),
    ("lunar", "events", "Festival Lunar", "Lunar Festival"),
    ("love", "events", "Amor en el aire", "Love is in the Air"),
    ("noblegarden", "events", "Jardín Noble", "Noblegarden"),
    ("children", "events", "Los Niños", "Children's Week"),
    ("midsummer", "events", "Solsticio de Verano", "Midsummer"),
    ("hallow", "events", "Halloween", "Hallow's End"),
    ("winter", "events", "Festival de Invierno", "Winter Veil"),
    ("collections", None, "Colecciones", "Collections"),
    ("feats", None, "Proezas de fuerza", "Feats of Strength"),
]

GRUPOS = {
    "personaje": "character", "misiones": "quests", "exploracion": "exploration", "jcj": "pvp",
    "jcj_alterac": "alterac", "jcj_arathi": "arathi", "jcj_garganta": "warsong", "mazmorras": "dungeons",
    "bandas": "raids", "profesiones": "professions", "cocina": "cooking", "pesca": "fishing",
    "primeros_auxilios": "firstaid", "reputacion": "reputation", "eventos_lunar": "lunar",
    "eventos_amor": "love", "eventos_noble": "noblegarden", "eventos_ninos": "children",
    "eventos_solsticio": "midsummer", "eventos_halloween": "hallow", "eventos_invierno": "winter",
    "eventos": "events", "colecciones": "collections", "proezas": "feats",
}

# Lo que el texto oficial dice de retail y aquí no sería verdad: id → (nombre es, texto es, nombre en, texto en).
CAMBIOS = {
    557: (None, "Equipa un objeto superior en cada ranura.", None, "Equip a superior item in every slot."),
    556: (None, "Equipa un objeto épico en cada ranura.", None, "Equip an epic item in every slot."),
    705: (None, "Eleva cuatro habilidades con armas a 300.", None, "Raise four weapon skills to 300."),
    16: (None, "Eleva tu habilidad sin armas a 300.", None, "Raise your unarmed skill to 300."),
    558: (None, "Gana un tiro por codicia por un objeto superior o mejor y saca un 100 en la tirada.",
          None, "Win a greed roll on a superior or better item by rolling 100."),
    559: (None, "Gana un tiro por necesidad por un objeto superior o mejor y saca un 100 en la tirada.",
          None, "Win a need roll on a superior or better item by rolling 100."),
    629: (None, "Derrota a Bazzalan.", None, "Defeat Bazzalan."),
    628: (None, "Derrota a Edwin VanCleef.", None, "Defeat Edwin VanCleef."),
    631: (None, "Derrota al Archimago Arugal.", None, "Defeat Archmage Arugal."),
    633: (None, "Derrota a Bazil Thredd.", None, "Defeat Bazil Thredd."),
    1307: ("Cumbre de Roca Negra Superior", None, "Upper Blackrock Spire", None),
    684: ("Guarida de Onyxia", "Derrota a Onyxia.", "Onyxia's Lair", "Defeat Onyxia."),
    116: (None, "Consigue 150 puntos de habilidad en una profesión primaria.",
          None, "Obtain 150 skill points in a primary profession."),
    731: (None, "Consigue 225 puntos de habilidad en una profesión primaria.",
          None, "Obtain 225 skill points in a primary profession."),
    732: ("Maestro profesional", "Consigue 300 puntos de habilidad en una profesión primaria.",
          "Professional Master", "Obtain 300 skill points in a primary profession."),
    730: (None, "Consigue 300 puntos de habilidad en pesca, primeros auxilios y cocina.",
          None, "Obtain 300 skill points in Fishing, First Aid, and Cooking."),
    121: (None, "Consigue 150 puntos de habilidad en cocina.", None, "Obtain 150 skill points in cooking."),
    122: (None, "Consigue 225 puntos de habilidad en cocina.", None, "Obtain 225 skill points in cooking."),
    123: ("Cocinero artesano", "Consigue 300 puntos de habilidad en cocina.",
          "Artisan Cook", "Obtain 300 skill points in cooking."),
    126: (None, "Consigue 150 puntos de habilidad en pesca.", None, "Obtain 150 skill points in fishing."),
    127: (None, "Consigue 225 puntos de habilidad en pesca.", None, "Obtain 225 skill points in fishing."),
    128: (None, "Consigue 300 puntos de habilidad en pesca.", None, "Obtain 300 skill points in fishing."),
    1283: ("Maestro de mazmorras", "Completa los logros de mazmorra listados a continuación.",
           "Dungeonmaster", "Complete the dungeon achievements listed below."),
    1285: ("Maestro de bandas", "Completa los logros de banda listados a continuación.",
           "Raider", "Complete the raid achievements listed below."),
    762: (None, "Alcanza la reputación Exaltado con las 4 facciones de la Horda.",
          None, "Earn Exalted reputation with all four Horde factions."),
    948: (None, "Alcanza la reputación Exaltado con las 4 facciones de la Alianza.",
          None, "Earn Exalted reputation with all four Alliance factions."),
    953: (None, "Alcanza la reputación Exaltado con el Círculo Cenarion.",
          None, "Earn Exalted status with the Cenarion Circle."),
    1694: (None, "Consigue un vestido negro precioso.", None, "Obtain a Lovely Black Dress."),
    1703: (None, "Consigue un ramo de rosas rojas durante la celebración del Amor en el aire.",
           None, "Obtain a Bouquet of Red Roses during the Love is in the Air celebration."),
    275: (None, "Consigue las tres mascotas de la Semana de los Niños.",
          None, "Acquire the three pets from Children's Week."),
    972: (None, "Recibe una bolsa de golosinas en una posada durante Halloween.",
          None, "Receive a treat bag at an inn during Hallow's End."),
    284: (None, "Reúne las 16 máscaras de la lista.", None, "Collect the 16 masks listed below."),
    259: (None, "Lanza una bola de nieve a Cairne Pezuña de Sangre en el festín del Festival de Invierno.",
          None, "Throw a snowball at Cairne Bloodhoof during the Feast of Winter Veil."),
    1255: (None, "Lanza una bola de nieve al rey Magni Barbabronce durante el festín del Festival de Invierno.",
           None, "Throw a snowball at King Magni Bronzebeard during the Feast of Winter Veil."),
    277: (None, "Durante el Festival de Invierno, ponte un gorro de invierno y come pastel de macedonia y carne de Graccu.",
          None, "During the Feast of Winter Veil, wear a winter hat and eat Graccu's Mince Meat Fruitcake."),
    1685: (None, "Usa muérdago sobre el hermano Malach, en Entrañas, durante el festín del Festival de Invierno.",
           None, "Use Mistletoe on Brother Malach in the Undercity during the Feast of Winter Veil."),
    1688: (None, "Durante el festín del Festival de Invierno, usa tu habilidad culinaria para preparar una galleta de jengibre y ponche de huevo del Festival de Invierno.",
           None, "During the Feast of Winter Veil, use your culinary expertise to produce a Gingerbread Cookie and Winter Veil Eggnog."),
    621: (None, "Consigue un tabardo.", None, "Obtain a tabard."),
    1020: (None, "Consigue 10 tabardos distintos.", None, "Obtain 10 different tabards."),
    1021: (None, "Consigue 25 tabardos distintos.", None, "Obtain 25 different tabards."),
}

# Combinaciones de raza y clase de «Puñado de amor»: raza, clase, español, inglés.
PETALOS = [(7, 9), (4, 5), (2, 7), (6, 11), (5, 1), (8, 4), (3, 3)]
PETALOS_TEXTO = ["Gnome Warlock", "Night Elf Priest", "Orc Shaman", "Tauren Druid", "Undead Warrior",
                 "Troll Rogue", "Dwarf Hunter"]
LOCO = [("ring", "Battle Ring of Gurubashi Arena"), ("smith", "Arathi Basin Blacksmith"),
        ("stratholme", None), ("naxxramas", "Naxxramas")]
MISIONES_NOMBRE = {
    1657: ("Apesta Costasur", "Stinking Up Southshore"), 8322: ("Huevos podridos", "Rotten Eggs"),
    8409: ("Los barriles dañados", "Ruined Kegs"),
    1658: ("Controlar el Festival del Hombre de Mimbre", "Crashing the Wickerman Festival"),
    8373: ("El poder del pino", "The Power of Pine"),
}
LUGARES = {"High Mountain": ("Campamento Taurajo", "Camp Taurajo"), "Starweave": ("Auberdine", "Auberdine"),
           "Morningdew": ("El Desierto de Sal", "the Shimmering Flats")}
CIUDADES = {"ventormenta": (1453, "Ventormenta", "Stormwind"), "orgrimmar": (1454, "Orgrimmar", "Orgrimmar"),
            "forjaz": (1455, "Forjaz", "Ironforge"), "trueno": (1456, "Cima del Trueno", "Thunder Bluff"),
            "darnassus": (1457, "Darnassus", "Darnassus"), "entranas": (1458, "Entrañas", "Undercity")}
JEFES = {346: "Alzzin", 349: "Immol'thar", 368: ("Rey Gordok", "King Gordok"), 478: "Balnazzar",
         484: ("Barón Osahendido", "Baron Rivendare")}
ESTRELLA = [("av:graveyards_assaulted", 1), ("av:quarry", 1), ("av:towers_defended", 1),
            ("av:towers_assaulted", 1), ("av:graveyards_defended", 1)]


def cargar(nombre):
    return json.loads((DATOS / nombre).read_text(encoding="utf-8"))


def lua(v):
    if v is None:
        return "nil"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return str(v)
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'
    partes = [lua(x) for x in v]
    while partes and partes[-1] == "nil":
        partes.pop()
    return "{" + ",".join(partes) + "}"


def a_elegir(logro):
    return logro["cantidad"] if logro["operador"] == "COMPLETE_AT_LEAST" else None


def numeros(texto):
    return [int(x) for x in re.findall(r"\d+", texto)]


class Generador:
    def __init__(self):
        self.logros = {a["id"]: a for a in cargar("logros.json")}
        self.reglas = {int(k): v for k, v in cargar("reglas.json").items() if v["regla"] != "fuera"}
        self.iconos = {int(k): v for k, v in cargar("iconos.json").items()}
        self.db = sqlite3.connect(f"file:{(WOWDATA / 'wow.sqlite').as_posix()}?mode=ro", uri=True)
        self.matar, self.amor, self.raros = {}, {}, set()
        self.tierra = {}
        for madre, cat in ((42, "kingdoms"), (43, "kalimdor")):
            self.tierra[madre] = cat
            for hijo in numeros(self.reglas[madre]["valor"]):
                self.tierra[hijo] = cat

    def oficial(self, logro, ingles):
        """Texto oficial de un criterio, buscado por su texto inglés."""
        for c in self.logros[logro]["criterios"]:
            if c["texto"].get("en_US") == ingles:
                return c["texto"]["es_ES"], ingles
        return None

    def npc(self, npc, logro=None):
        fila = self.db.execute("select nombre, nombre_en from v_npc where npc_id=?", (npc,)).fetchone()
        if not fila:
            sys.exit(f"PNJ {npc} no está en wowdata")
        ids = [x[0] for x in self.db.execute("select npc_id from v_npc where nombre_en=?", (fila[1],))]
        return ids, (logro and self.oficial(logro, fila[1])) or fila

    def objeto(self, item):
        fila = self.db.execute("select nombre, nombre_en from v_objeto where item_id=?", (item,)).fetchone()
        return fila or (None, None)

    def ancestro(self, logro, mision):
        fila = self.db.execute("select name from questie_quest where ID=?", (mision,)).fetchone()
        apellido = fila[0].replace(" the Elder", "").replace("Proudhorn", "Wheathoof")
        for c in self.logros[logro]["criterios"]:
            en = c["texto"]["en_US"]
            if en.startswith(f"Elder {apellido} "):
                es = c["texto"]["es_ES"]
                if apellido in LUGARES:
                    es = es.rsplit(" en ", 1)[0] + " en " + LUGARES[apellido][0]
                    en = en.rsplit(" in ", 1)[0] + " in " + LUGARES[apellido][1]
                return es, en
        self.sin_nombre.append((logro, mision, apellido))
        return None

    sin_nombre = []

    def criterios(self, i, regla, valor):
        """Lista de [tipo, argumento, cantidad, español, inglés] y cuántos hacen falta (None = todos)."""
        n = numeros(valor)
        p = valor.split()
        logro = self.logros[i]
        simple = {"nivel": "level", "clases_max": "maxclasses", "monturas": "mounts", "tabardos": "tabards",
                  "exaltadas": "exalted", "profesion_primaria": "primary", "pestanas_banco": "banktabs"}
        if regla in simple:
            return [[simple[regla], 0, n[0]]], None
        if regla == "bandos_max":
            return [["maxfaction", "Alliance", 1, "Alianza", "Alliance"], ["maxfaction", "Horde", 1, "Horda", "Horde"]], None
        if regla == "oro":
            return [["gold", n[0], n[1]]], None
        if regla == "estadistica":
            return [["stat", n[0], n[1]]], None
        if regla == "equipo_completo":
            return [["gear", n[0], 16]], None
        if regla == "armas":
            return [["weapons", n[1], n[0]]], None
        if regla == "habilidad":
            return [["skill", n[0], n[1]]], None
        if regla == "habilidades":
            return [["skill", s, n[-1]] for s in n[:-1]], None
        directas = {"hechizo": "spell", "montura": "mount", "mision": "quest", "objeto": "item",
                    "objeto_puesto": "worn", "titulo": "title"}
        if regla == "titulo":  # IsTitleKnown pide Mask_ID, no el ID de la tabla
            n = [MASCARA_TITULO[t] for t in n]
        if regla in directas:
            return [[directas[regla], n if len(n) > 1 else n[0], 1]], None
        if regla == "misiones":
            nombres = (lambda m: MISIONES_NOMBRE.get(m)) if i in (1040, 1041) else (lambda m: self.ancestro(i, m))
            return [["quest", m, 1, *(nombres(m) or (None, None))] for m in n], None
        if regla == "misiones_n":
            return [["questcount", n[1:], n[0]]], None
        if regla == "faccion":
            return [["faction", n[0], 1]], None
        if regla == "facciones":
            return [["faction", f, 1] for f in n], None
        if regla == "zona":
            return [["zone", n[0] if n else i, 1]], None
        if regla in ("zonas", "meta"):
            return [["ach", m, 1] for m in n], None
        if regla == "objetos":
            return [["item", o, 1, *self.objeto(o)] for o in n], None
        if regla == "pescado":
            return [["count", f"fish:{o}", 1, *self.objeto(o)] for o in n], a_elegir(logro)
        if regla == "jefe":
            return [["boss", [n[0], 0] if p[0] == "encuentro" else [0, n[0]], 1]], None
        if regla == "jefes":
            encuentros = numeros(valor.split("estadistica")[0])
            est = {int(a): int(b) for a, b in re.findall(r"(\d+)=(\d+)", valor)}
            doble = lambda x: (x, x) if isinstance(x, str) else x
            return [["boss", [e, est.get(e, 0)], 1, *doble(JEFES[e])] for e in encuentros], None
        if regla == "usar":
            if p[-1].endswith("s"):
                return [["count", f"useburst:{n[0]}:{n[2]}", n[1]]], None
            return [["count", f"use:{n[0]}", n[1]]], None
        if regla == "usar_en":
            return [["count", f"useon:{n[0]}:{n[1]}", 1]], None
        if regla == "columna":
            return [["count", "total:" + {"av_cementerio_asaltado": "av:graveyards_assaulted",
                                          "av_torre_defendida": "av:towers_defended"}[p[0]], n[-1]]], None
        if regla == "contar":
            return [["count", CONTAR[p[0]], n[-1]]], None
        if regla == "batalla":
            if p[0] == "av_estrella":
                textos = [c["texto"] for c in logro["criterios"]]
                return [["count", "best:" + k, 1, t["es_ES"], t["en_US"]] for (k, _), t in zip(ESTRELLA, textos)], None
            if p[0] == "ab_asaltos_y_defensas":
                textos = [c["texto"] for c in logro["criterios"]]
                return [["count", "best:ab:assaults_and_defenses", n[-1]]], None
            return [["count", "best:" + BATALLA[p[0]], n[-1]]], None
        if regla == "batalla_ganada":
            return [["count", "won:" + valor.replace(" ", ":").replace(p[0], GANADA[p[0]]), 1]], None
        if regla == "lista":
            return self.lista(i, p, n), None
        sys.exit(f"{i}: regla desconocida {regla}")

    def lista(self, i, p, n):
        que, logro = p[0], self.logros[i]
        textos = {c["texto"]["en_US"]: c["texto"]["es_ES"] for c in logro["criterios"]}
        if que == "libro":
            return [["count", "read:" + en, 1, es, en] for en, es in textos.items()]
        if que in ("matar", "amor"):
            salida = []
            for npc in n:
                ids, (es, en) = self.npc(npc, i)
                for x in ids:
                    (self.matar if que == "matar" else self.amor)[x] = npc
                salida.append(["count", f"{'kill' if que == 'matar' else 'love'}:{npc}", 1, es, en])
            return sorted(salida, key=lambda c: c[3]) if len(salida) > 3 else salida
        if que == "golpe_clase":
            return [["count", f"hitclass:{c}", 1, f"@class:{c}"] for c in n]
        if que == "golpe_raza":
            return [["count", f"hitrace:{r}", 1, f"@race:{r}"] for r in n]
        if que == "muerte_capital":
            return [["count", f"citykill:{CIUDADES[c][0]}", n[0], *CIUDADES[c][1:]] for c in p[2].split(",")]
        if que == "pesca_ciudad":
            return [["count", f"fishcity:{CIUDADES[c][0]}", 1, *CIUDADES[c][1:]] for c in p[1].split(",")]
        if que == "pesca_restos":
            return [["count", "wreckage", 1, "Restos flotantes", "Floating Wreckage"]]
        if que == "usar":
            return [["count", f"use:{o}", 1, *self.objeto(o)] for o in n]
        if que == "varita":
            limpio = lambda t: re.sub(r"^Transformed by Hallowed Wand - |^Transformado en | por la varita de Halloween$", "", t)
            orden = {"Pirate": 20397, "Ninja": 20398, "Leper Gnome": 20399, "Skeleton": 20411, "Wisp": 20414,
                     "Bat": 20410, "Ghost": 20409}
            salida = []
            for en, es in textos.items():
                es, en = limpio(es), limpio(en)
                salida.append(["count", f"use:{orden[en]}", 1, es[0].upper() + es[1:], en])
            return salida
        if que == "petalos":
            return [["count", f"petals:{r}:{c}", 1, textos[t], t] for (r, c), t in zip(PETALOS, PETALOS_TEXTO)]
        if que == "loco_de_amor":
            return [["count", f"pity:{k}", 1, textos[t] if t else "Stratholme", t or "Stratholme"] for k, t in LOCO]
        if que == "mascota":
            return [["spell", s, 1, es, en] for s, (en, es) in zip((23007, 23015, 23002), MASCOTAS)]
        if que == "objeto":
            return [["item", o, 1, *self.objeto(o)] for o in n]
        if que == "usar_en":
            salida = []
            for npc in n[1:]:
                _, (_, en) = self.npc(npc)
                clave = next((t for t in textos if t.startswith(en + " ")), None)
                salida.append(["count", f"useon:{n[0]}:{npc}", 1, textos[clave] if clave else en, clave or en])
            return salida
        if que == "fabricar":
            return [["count", f"craft:{o}", 1, *self.objeto(o)] for o in n]
        sys.exit(f"{i}: lista desconocida {que}")

    def generar(self):
        orden = list(GRUPOS)
        filas = []
        for i, regla in self.reglas.items():
            a = self.logros[i]
            cat = self.tierra.get(i) or GRUPOS[a["grupo"]]
            es, en = [a["nombre"]["es_ES"], a["texto"]["es_ES"]], [a["nombre"]["en_US"], a["texto"]["en_US"]]
            c = CAMBIOS.get(i, (None,) * 4)
            es = [c[0] or es[0], c[1] or es[1]]
            en = [c[2] or en[0], c[3] or en[1]]
            criterios, hacen_falta = self.criterios(i, regla["regla"], regla["valor"])
            sig = a["siguiente"] if a["siguiente"] in self.reglas else None
            fac = {"ALLIANCE": "Alliance", "HORDE": "Horde"}.get(a["faccion"])
            pos = (orden.index(a["grupo"]), 0 if i in (42, 43) else 1, a["orden"] if not self.tierra.get(i) else 0, es[0], i)
            filas.append((pos, [i, cat, a["puntos"], fac, self.iconos[i], sig, es, en, criterios, hacen_falta]))
        filas.sort(key=lambda f: f[0])
        return [f[1] for f in filas] + self.propios()

    def propios(self):
        """Logros nuestros, que no existen en retail: sus números empiezan en 900000."""
        plagas = []
        oficiales = {c["texto"]["en_US"]: c["texto"]["es_ES"] for c in self.logros[2556]["criterios"]}
        for npc in ALIMANAS:
            ids, (es, en) = self.npc(npc)
            self.amor.update({x: npc for x in ids})
            plagas.append(["count", f"love:{npc}", 1, oficiales.get(en, es), en])
        filas = [[900010, "exploration", 10, None, 132204, None,
                  ["Alguien tenía que quererlas", "Muestra tu /amor a las alimañas que nadie mira."],
                  ["Someone Has to Love Them", "Show some /love to the vermin nobody cares about."],
                  sorted(plagas, key=lambda c: c[3]), None]]
        for n, (i, cuantos, es, en) in enumerate(SERIE_RAROS):
            sig = SERIE_RAROS[n + 1][0] if n + 1 < len(SERIE_RAROS) else None
            filas.append([i, "rares", 10, None, 132212, sig, [es, f"Derrota a {cuantos} criaturas raras distintas."],
                          [en, f"Defeat {cuantos} different rare creatures."],
                          [["count", "distinct:rares", cuantos]], None])
        return filas + self.raros_por_zona()

    def raros_por_zona(self):
        sitios, zonas, vistos = {}, {}, set()
        for npc, zona, n in self.db.execute("select npc_id, zone_id, count(*) from ext_npc_spawns group by 1, 2"):
            sitios.setdefault(npc, []).append((n, -zona))
        fuera = {x[0] for x in self.db.execute("select npc_id from ext_npc_blacklist")}
        for npc, amigo in self.db.execute("select ID, friendlyToFaction from questie_npc "
                                          "where rank in (2, 4) and maxLevel <= 63 order by ID").fetchall():
            es, en = self.db.execute("select nombre, nombre_en from v_npc where npc_id=?", (npc,)).fetchone()
            if npc in fuera or en in vistos:
                continue
            vistos.add(en)
            clave = self.matar.setdefault(npc, npc)
            self.raros.add(clave)
            # En la lista de una zona, solo los que se sabe dónde salen y puede matar cualquiera.
            if npc in sitios and not amigo:
                zonas.setdefault(-max(sitios[npc])[1], []).append(["count", f"kill:{clave}", 1, es, en])
        filas = []
        iconos = {a["nombre"]["en_US"]: self.iconos.get(i) for i, a in self.logros.items()}
        for zona, lista in zonas.items():
            es, en, continente = self.db.execute("select AreaName_lang_esES, AreaName_lang, ContinentID from AreaTable "
                                                 "where ID=?", (zona,)).fetchone() or (None, None, None)
            if continente not in (0, 1, ISLA_ZEPHRAS) or zona in MAZMORRAS_EN_CONTINENTE or len(lista) < 5:
                continue
            # Se perdona casi un tercio: alguno puede no salir nunca.
            bastan = min(15, max(4, round(len(lista) * 0.7)))
            icono = iconos.get("Explore " + OTRO_NOMBRE.get(en, en)) or 132212
            filas.append([910000 + zona, "rares", 5, None, icono, None,
                          [f"Rarezas: {es}", f"Derrota a {bastan} de las criaturas raras de esta zona."],
                          [f"Rarities: {en}", f"Defeat {bastan} of this zone's rare creatures."],
                          sorted(lista, key=lambda c: c[3]), bastan])
        return sorted(filas, key=lambda f: f[6][0])


# Culebras, ratas y demás bichos que no están en «A todas las ardillas que he amado» y viven al aire libre.
ALIMANAS = [2914, 3300, 4953, 4075, 2110, 6271, 4076, 9699, 16030, 12298]
SERIE_RAROS = [
    (900001, 10, "Rara avis", "Rare Bird"),
    (900002, 25, "Buscador de rarezas", "Oddity Seeker"),
    (900003, 50, "Tras la pista", "On the Trail"),
    (900004, 100, "Coleccionista de rarezas", "Connoisseur of the Rare"),
    (900005, 200, "Ni un rincón sin mirar", "No Stone Unturned"),
]
ISLA_ZEPHRAS = 2991
MAZMORRAS_EN_CONTINENTE = {1583}
OTRO_NOMBRE = {"The Barrens": "Northern Barrens", "Stranglethorn Vale": "Northern Stranglethorn"}
CONTAR = {
    "tirada_codicia_100": "roll:greed", "tirada_necesidad_100": "roll:need", "mision_mazmorra": "dungeonquest",
    "caida": "fall", "comida_distinta": "distinct:food", "bebida_distinta": "distinct:drink",
    "abrazo_enemigo_muerto": "hug", "muerte_capital_propia": "homekill", "batalla_nivel_maximo": "bgmaxlevel",
    "muerte_sala_general": "hallkill", "ab_cinco_bases": "won:ab:fivebases", "portador_muerto": "carrierkill",
    "ws_captura_75s": "fastcapture", "crias_15s": "whelps", "pesca_banco": "schoolfish",
    "hogar_con_huerfano": "orphanhome", "pastel_abrigado": "fruitcake",
}
BATALLA = {
    "muertes_honor": "honorkills", "dano_o_cura": "damageorheal", "golpes_gracia_sin_morir": "deathless",
    "ab_asaltos": "ab:assaults", "ab_defensas": "ab:defenses", "ab_muertes_por_base": "ab:basekills",
    "ws_devueltas": "ws:returns", "ws_capturas_sin_morir": "ws:deathlesscaps", "ws_portador_en_sala": "ws:roomcarriers",
}
GANADA = {
    "av_dos_minas": "av:twomines", "av_minutos": "av:minutes", "av_perfecta": "av:perfect",
    "ab_rival_a_cero": "ab:shutout", "ab_remontada": "ab:comeback", "ab_minutos": "ab:minutes",
    "ab_diferencia": "ab:close", "ws_tres_a_cero": "ws:shutout", "ws_minutos": "ws:minutes",
}
MASCOTAS = [("Piglet's Collar", "Collar de cerdito"), ("Rat Cage", "Jaula de rata"), ("Turtle Box", "Caja de tortuga")]


def main():
    g = Generador()
    filas = g.generar()
    usadas = {f[1] for f in filas} | {m for c, m, *_ in CATEGORIAS if m}
    salida = ["-- Generado por tools/generar_logros.py: no se edita a mano.",
              "-- Los nombres y textos de los logros son de Blizzard Entertainment.",
              "local _, NS = ...", "NS.Data = NS.Data or {}", "",
              "-- clave, categoría madre, español, inglés", "NS.Data.categories = {"]
    salida += ["    " + lua(list(c)) + "," for c in CATEGORIAS if c[0] in usadas]
    salida += ["}", "",
               "-- id, categoría, puntos, facción, icono, siguiente de la serie, {es}, {en},",
               "-- criterios {tipo, qué, cuánto, texto es, texto en}, cuántos criterios bastan (si no son todos)", "NS.Data.achievements = {"]
    salida += ["    " + lua(f) + "," for f in filas]
    salida += ["}", "", "-- PNJ → clave con la que se cuenta (un mismo animal tiene varios números)"]
    for nombre, tabla in (("kill", g.matar), ("love", g.amor)):
        salida.append(f"NS.Data.{nombre} = {{ " + ", ".join(f"[{k}]={v}" for k, v in sorted(tabla.items())) + " }")
    salida += ["-- Claves de NS.Data.kill que son criaturas raras",
               "NS.Data.rare = { " + ", ".join(f"[{k}]=true" for k in sorted(g.raros)) + " }"]
    (RAIZ / "Data" / "Achievements.lua").write_text("\n".join(salida) + "\n", encoding="utf-8", newline="\n")
    print(len(filas), "logros;", sum(f[2] for f in filas), "puntos")
    if g.sin_nombre:
        print("Sin nombre:", g.sin_nombre)
    for f in filas:
        if len(f[8]) > 1:
            for c in f[8]:
                if c[0] not in ("ach", "faction", "skill") and (len(c) < 4 or not c[3]):
                    print("Criterio sin texto:", f[0], c)


main()
