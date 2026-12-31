"""Regla de cada logro: de dónde sale el dato en Forever. Genera reglas.json y comprueba que no falta ninguna.

Formato: una línea por logro, `id regla parámetros  # nota`. Un `?` antes de la regla: hay que verla en el juego.
Los metalogros y las zonas salen solos de los criterios oficiales.
"""
import collections, json, pathlib, re, sys

sys.stdout.reconfigure(encoding="utf-8")
AQUI = pathlib.Path(__file__).parent
REGLAS = """
# personaje
6 nivel 10
7 nivel 20
8 nivel 30
9 nivel 40
14782 nivel 50
14783 nivel 60
7382 clases_max 2
7383 clases_max 3
7384 clases_max 5
7380 bandos_max
1176 oro 333 100
1177 oro 333 1000
1178 oro 333 5000
1180 oro 333 10000
1181 oro 333 25000
889 hechizo 33391,33392
890 fuera montura voladora
892 fuera montura voladora
546 fuera en Forever el banco se amplía por pestañas (42191)
42191 pestanas_banco 6  # ver cuántas se pueden comprar
545 ?estadistica 1147 1
557 equipo_completo 3  # texto: sin nivel mínimo de objeto
556 equipo_completo 4  # texto: sin nivel mínimo de objeto
705 armas 4 300  # texto: 300 en vez de 400
16 habilidad 162 300  # texto: 300 en vez de 400
558 contar tirada_codicia_100 1  # texto: sin nivel mínimo de objeto
559 contar tirada_necesidad_100 1  # texto: sin nivel mínimo de objeto
# misiones
503 estadistica 98 50
504 estadistica 98 100
505 estadistica 98 250
506 estadistica 98 500
507 estadistica 98 1000
508 estadistica 98 1500
32 estadistica 98 2000
978 estadistica 98 3000
4956 contar mision_mazmorra 5
4957 contar mision_mazmorra 20
1182 oro 326 10000
940 mision 208
7520 fuera sus doce logros son de expansiones
# exploración
42 zonas
43 zonas
4995 fuera zona que no está separada en Forever
4996 fuera zona que no está separada en Forever
964 ?contar caida 1
1244 ?lista libro  # por el título al abrirlo; en los datos solo hay 6 de los 42, los demás se ven en el juego
1832 contar comida_distinta 50
1833 contar bebida_distinta 25
2556 ?lista matar 16068,14881,1412,6271,4076,2914,3300,16030,15476,4075,9699
1206 lista amor 6368,620,2442,883,890,4166,5951,9600,721,2098,1933,249476,1412,10685,1420,2620  # por nombre: hay varios ID por animal
# jcj
238 estadistica 588 1
513 estadistica 588 100
515 estadistica 588 500
516 estadistica 588 1000
512 estadistica 588 5000
509 estadistica 588 10000
239 estadistica 588 25000
869 estadistica 588 50000
870 estadistica 588 100000
1157 estadistica 319 1
245 ?lista golpe_clase 1,2,3,4,5,7,8,9,11
246 ?lista golpe_raza 2,5,6,8,96
1005 ?lista golpe_raza 1,3,4,7,95
247 contar abrazo_enemigo_muerto 1
389 objeto 18706
396 objeto 19024  # la misión no está en los datos del cliente; el abalorio sí
388 ?contar muerte_capital_propia 50
1006 ?contar muerte_capital_propia 50
603 ?lista muerte_capital 5 ventormenta,forjaz,darnassus
604 ?lista muerte_capital 5 orgrimmar,trueno,entranas
614 ?lista matar 4949,3057,10181  # texto: tres jefes
619 ?lista matar 1748,2784,7999  # texto: tres jefes
727 montura 22717,22718,22719,22720,22721,22722,22723,22724
229 batalla muertes_honor 30
714 facciones 510,729,889
907 facciones 509,730,890
908 contar batalla_nivel_maximo 100
909 contar batalla_nivel_maximo 100
227 batalla dano_o_cura 300000  # valorar bajarlo: es una cifra de nivel 80
231 batalla golpes_gracia_sin_morir 20
230 meta
1175 meta
# jcj_alterac
218 estadistica 49 1
219 estadistica 49 100
221 columna av_cementerio_asaltado 50
222 columna av_torre_defendida 50
224 ?contar muerte_sala_general 50
1151 ?contar muerte_sala_general 50
225 ?batalla_ganada av_dos_minas
1164 ?batalla_ganada av_dos_minas
226 batalla_ganada av_minutos 6
223 fuera no se puede saber si la víctima iba montada
220 ?batalla_ganada av_perfecta
873 ?batalla_ganada av_perfecta
582 ?batalla av_estrella
706 montura 23509
707 montura 23510
708 faccion 729
709 faccion 730
1166 fuera el objeto no existe en Forever
1167 meta
# jcj_arathi
154 estadistica 51 1
155 estadistica 51 100
165 batalla_ganada ab_rival_a_cero
158 estadistica 64348 50
73 batalla ab_asaltos 3
1153 batalla ab_defensas 3
157 estadistica 64349 50
161 batalla_ganada ab_remontada 500
156 contar ab_cinco_bases 10
159 batalla_ganada ab_minutos 6
162 batalla_ganada ab_diferencia 50
710 faccion 510
711 faccion 509
583 batalla ab_asaltos_y_defensas 2
584 ?batalla ab_muertes_por_base 5
1169 meta
# jcj_garganta
166 estadistica 105 1
167 estadistica 105 100
199 estadistica 395 1
200 estadistica 586 50
872 batalla ws_devueltas 5
206 ?contar portador_muerto 100
1252 ?contar portador_muerto 100
168 batalla_ganada ws_tres_a_cero
201 batalla_ganada ws_minutos 7
204 batalla ws_capturas_sin_morir 3
712 faccion 889
713 faccion 890
1259 fuera no se puede leer la mejora de velocidad del enemigo
203 ?batalla ws_portador_en_sala 2
1251 ?batalla ws_portador_en_sala 2
202 contar ws_captura_75s 1
1502 contar ws_captura_75s 1
207 fuera no se puede comprobar quién lleva la otra bandera
1172 meta
# mazmorras
629 jefe estadistica 15027  # texto: Bazzalan
628 jefe estadistica 63570  # texto: Edwin VanCleef
630 jefe estadistica 15028
631 jefe estadistica 1092  # texto: Archimago Arugal
632 jefe estadistica 6137
633 jefe estadistica 15029  # texto: Bazil Thredd
635 jefe estadistica 6139
634 jefe estadistica 6140
636 jefe estadistica 6141
637 jefe estadistica 6786
638 jefe estadistica 6142
639 jefe estadistica 1094
640 jefe estadistica 6143
641 jefe estadistica 6144
642 jefe estadistica 1095
643 jefe estadistica 6145
1307 jefe estadistica 1096
644 jefes encuentro 346,349,368 estadistica 368=6146
645 jefe estadistica 15030
646 jefes encuentro 478,484 estadistica 484=15031
2188 ?contar crias_15s 50
1283 meta
# bandas
689 jefe encuentro 723
686 jefe encuentro 672
685 jefe encuentro 617
687 jefe encuentro 717
684 jefe estadistica 1098
688 jefe encuentro 793
560 jefe encuentro 790
1285 meta
# profesiones
116 profesion_primaria 150
731 profesion_primaria 225
732 profesion_primaria 300
730 habilidades 356,129,185 300  # texto: 300 en vez de 450
# cocina
121 habilidad 185 150
122 habilidad 185 225
123 habilidad 185 300
1795 estadistica 1745 25
1796 estadistica 1745 50
1797 estadistica 1745 75
1798 estadistica 1745 100
1799 fuera no hay 160 recetas en Forever
877 fuera la receta no existe en Forever
1563 fuera solo sobrevive un logro de la lista
# pesca
126 habilidad 356 150
127 habilidad 356 225
128 habilidad 356 300
153 contar pesca_banco 1
1257 ?lista pesca_restos  # en los datos solo consta Restos flotantes
150 lista pesca_ciudad orgrimmar,ventormenta
878 pescado 6360,13917,13913,6295,13887,13905,6364
1243 hechizo 43308
1556 estadistica 1518 25
1557 estadistica 1518 50
1558 estadistica 1518 100
1559 estadistica 1518 250
1560 estadistica 1518 500
1561 estadistica 1518 1000
1516 meta
# primeros_auxilios
131 habilidad 129 150
132 habilidad 129 225
133 habilidad 129 300
# reputacion
522 exaltadas 1
523 exaltadas 5
524 exaltadas 10
521 exaltadas 15
520 exaltadas 20
519 exaltadas 25
762 facciones 76,530,81,68  # texto: 4 facciones
948 facciones 47,54,69,72  # texto: 4 facciones
942 fuera repite 944
943 fuera repite 944
945 fuera repite 946
953 faccion 609  # texto: solo el Círculo Cenarion
946 faccion 529
944 faccion 576
955 faccion 749
956 faccion 910
# eventos_lunar
605 misiones_n 1 ANCESTROS
606 misiones_n 5 ANCESTROS
607 misiones_n 10 ANCESTROS
608 misiones_n 25 ANCESTROS
609 misiones_n 50 ANCESTROS
626 objeto 21154,21542
1281 usar 21576 10 25s
1552 usar 21747 10 30s
937 mision 8868
912 misiones 8653,8647,8649,8722,8716,8674,8642,8675,8636,8683,8643,8651,8652,8645,8688,8650,8714
911 misiones 8670,8720,8717,8686,8680,8715,8721,8673,8725,8679,8685,8723,8682,8724,8671,8684,8681,8726,8672,8654,8719
910 misiones 8676,8713,8635,8644,8619,8727
915 misiones 8718,8866,8646
914 misiones 8677,8678,8648
913 meta
# eventos_amor
1701 lista usar 21816,21817,21818,21819,21820,21821,21822,21823
1699 lista petalos  # texto: las siete combinaciones que existen
1704 lista loco_de_amor  # texto: los lugares que existen
1694 objeto 22279  # texto: sin la caja, que no existe
1703 objeto 22206  # texto: solo rosas rojas
1700 objeto 22235
1696 fuera el objeto no existe en Forever
1188 ?usar 22200 10
1702 lista usar 22236,22237,22238,22239
1693 meta
# eventos_noble
2676 fuera los huevos no se pueden distinguir
2417 fuera el chocolate no existe en Forever
2418 fuera el chocolate no existe en Forever
248 objetos 6833,6835
249 objeto 7809
# eventos_ninos
1791 ?contar hogar_con_huerfano 1
1788 fuera casi ninguna de esas comidas existe en Forever
1789 fuera no hay misiones diarias
1792 mision 171,5502
275 lista mascota 23007,23015,23002  # texto: las tres mascotas de Forever
1793 meta
# eventos_solsticio
271 fuera el conjunto no existe en Forever
1145 mision 9339,9365
1022 fuera las hogueras no se pueden honrar una a una
1023 fuera las hogueras no se pueden honrar una a una
1028 fuera las hogueras no se pueden profanar una a una
1029 fuera las hogueras no se pueden profanar una a una
1025 fuera las hogueras no se pueden honrar una a una
1026 fuera las hogueras no se pueden honrar una a una
1031 fuera las hogueras no se pueden profanar una a una
1032 fuera las hogueras no se pueden profanar una a una
1035 fuera depende de las hogueras
1037 fuera depende de las hogueras
1038 fuera solo sobrevive un logro de la lista
1039 fuera solo sobrevive un logro de la lista
# eventos_halloween
972 objeto 20393  # texto: bolsa de golosinas, sin cubos
288 fuera no existe el efecto en Forever
289 fuera el Jinete decapitado no existe en Forever
979 objeto MASCARAS
284 lista objeto MASCARAS  # texto: 16 máscaras
981 fuera el objeto no existe en Forever
1040 misiones 1658,8373  # texto: las dos misiones que existen
1041 misiones 1657,8322,8409  # texto: las tres misiones que existen
283 ?lista varita 20397,20398,20399,20409,20410,20411,20414
292 fuera la mascota y el yelmo los soltaba el Jinete decapitado
963 fuera no hay cubos de caramelos
966 fuera no hay cubos de caramelos
965 fuera no hay cubos de caramelos
967 fuera no hay cubos de caramelos
1656 meta
# eventos_invierno
273 mision 8746,8762
252 fuera el objeto no existe en Forever
259 ?usar_en 17202 3057  # texto: Cairne Pezuña de Sangre
1255 ?usar_en 17202 2784  # texto: rey Magni Barbabronce
277 contar pastel_abrigado 1  # texto: con un gorro de invierno puesto
279 mision 6984,7045
1687 fuera el objeto no existe en Forever
1685 ?usar_en 21519 5661  # texto: solo el hermano Malach
1686 ?lista usar_en 21519 739,927,8140,1444,5489,12336,1351,5484
1688 lista fabricar 17197,17198  # texto: galleta y ponche
1689 mision 8744,8767,8768,8769,8788,8803
1690 fuera el disfraz no existe en Forever
1691 meta
# eventos
2144 meta
# colecciones
621 tabardos 1
1020 tabardos 10
1021 tabardos 25
2141 monturas 10
2142 monturas 25
2143 monturas 50
# proezas
429 objeto_puesto 17182,289295
428 objeto_puesto 19019,289294
425 objeto_puesto 22589,22630,22631,22632
5533 mision 8745
454 titulo 1271
468 titulo 1272
453 titulo 1273
450 titulo 1274
452 titulo 1275
451 titulo 1276
449 titulo 1277
469 titulo 1278
448 titulo 1279
447 titulo 1280
444 titulo 1281
446 titulo 1282
445 titulo 1283
443 titulo 1284
442 titulo 1258
470 titulo 1259
471 titulo 1260
441 titulo 1261
440 titulo 1262
439 titulo 1263
472 titulo 1264
438 titulo 1309
437 titulo 1265
436 titulo 1266
435 titulo 1267
473 titulo 1268
434 titulo 1269
433 titulo 1270
"""
MASCARAS = ",".join(map(str, [20391, 20392, *range(20561, 20575)]))

logros = {x["id"]: x for x in json.loads((AQUI / "logros.json").read_text(encoding="utf-8"))}
reglas, fallos = {}, []
for linea in REGLAS.splitlines():
    if not linea or linea[0] == "#":
        continue
    cuerpo, _, nota = linea.partition("  # ")
    ident, resto = cuerpo.split(" ", 1)
    ident, regla = int(ident), {"probar": resto[0] == "?"}
    tipo, _, valor = resto.lstrip("?").partition(" ")
    if ident in reglas:
        fallos.append(f"{ident} repetido")
    if ident not in logros:
        fallos.append(f"{ident} no está en la selección")
    regla.update(regla=tipo, valor=valor.strip(), nota=nota.strip())
    reglas[ident] = regla

ancestros = ",".join(reglas[i]["valor"] for i in (912, 911, 910, 915, 914))
for r in reglas.values():
    r["valor"] = r["valor"].replace("ANCESTROS", ancestros).replace("MASCARAS", MASCARAS)
for i, x in logros.items():
    if i not in reglas and x["grupo"] == "exploracion" and x["enCliente"]:
        reglas[i] = {"regla": "zona", "valor": str(i), "nota": "", "probar": True}

vivo = lambda i: i in reglas and reglas[i]["regla"] != "fuera"
for i in [i for i, r in reglas.items() if r["regla"] in ("meta", "zonas")]:
    faccion = logros[i]["faccion"]
    miembros = [p["logro"] for p in logros[i]["criterios"] if p["logro"] and vivo(p["logro"])]
    reglas[i]["valor"] = ",".join(map(str, miembros))
    if len(miembros) < 2:
        fallos.append(f"{i} suma menos de dos logros: {miembros}")

fallos += [f"{i} sin regla: {x['nombre']['es_ES']}" for i, x in logros.items() if i not in reglas]
print("Por tipo:", dict(collections.Counter(r["regla"] for r in reglas.values()).most_common()))
fuera = sum(r["regla"] == "fuera" for r in reglas.values())
print(f"{len(reglas)} logros: {len(reglas) - fuera} se quedan, {fuera} fuera,",
      sum(r["probar"] for r in reglas.values()), "por ver en el juego")
for i in (1283, 1285, 1516, 913, 1693, 1793, 1656, 1691, 2144, 230, 1167):
    print(i, logros[i]["nombre"]["es_ES"], reglas[i]["valor"])
print("\n".join(fallos) or "Sin fallos")
orden = {i: n for n, i in enumerate(logros)}
(AQUI / "reglas.json").write_text(json.dumps({str(i): reglas[i] for i in sorted(reglas, key=lambda i: orden.get(i, 9999))},
                                             ensure_ascii=False, indent=0) + "\n", encoding="utf-8", newline="\n")
sys.exit(bool(fallos))
