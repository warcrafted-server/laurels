# Descarga categorías y logros de retail (static-eu) con todos los idiomas a una caché propia.
import sys, json, sqlite3
from concurrent.futures import ThreadPoolExecutor
import urllib.request, urllib.error, time
sys.path.insert(0, sys.argv[1])
import descargar_blizzard as d
db = sqlite3.connect(sys.argv[2]); db.execute("create table if not exists r(ruta text primary key, json text)")
cl = d.Cliente(sqlite3.connect(":memory:") if False else d.abrir_cache(sys.argv[2] + ".tmpcache"), d.credenciales())
cl._pedir_token(*cl.credenciales)
def pide(ruta):
    f = f"{d.HOST}{ruta}?namespace=static-eu"
    for i in range(5):
        try:
            q = urllib.request.Request(f, headers={"Authorization": f"Bearer {cl.token}"})
            return ruta, urllib.request.urlopen(q, timeout=30).read().decode()
        except urllib.error.HTTPError as e:
            if e.code == 404: return ruta, None
            time.sleep(1 + i)
        except OSError: time.sleep(1 + i)
    return ruta, None
def varias(rutas):
    hay = {r for (r,) in db.execute("select ruta from r")}
    with ThreadPoolExecutor(8) as p:
        for r, t in p.map(pide, [x for x in rutas if x not in hay]):
            if t: db.execute("insert or replace into r values(?,?)", (r, t))
    db.commit()
def lee(r):
    f = db.execute("select json from r where ruta=?", (r,)).fetchone(); return json.loads(f[0]) if f else None
varias(["/data/wow/achievement-category/index"])
ids = [c["id"] for c in lee("/data/wow/achievement-category/index")["categories"]]
varias([f"/data/wow/achievement-category/{i}" for i in ids])
for i in ids:
    c = lee(f"/data/wow/achievement-category/{i}")
    if c: print(i, (c.get("parent_category") or {}).get("name", {}).get("es_ES", "-"), "/", c["name"]["es_ES"], len(c.get("achievements", [])), "G" if c.get("is_guild_category") else "", c.get("display_order"))
