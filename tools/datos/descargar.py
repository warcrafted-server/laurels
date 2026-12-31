import re
src=open(sys_argv0:=__import__('sys').argv[3],encoding='utf-8').read().split('varias(["/data/wow/achievement-category/index"])')[0]
exec(src)
C=[92,15446,96,14861,15447,97,14777,14778,95,15266,14801,14804,14802,15283,168,14808,169,170,171,172,201,14864,155,160,187,159,163,161,162,158,156,15101,81,15270,15271,15272,15274,15277,15278,15279,15280,15246,15248,15411,15416]
L={c:[a["id"] for a in lee(f"/data/wow/achievement-category/{c}").get("achievements",[])] for c in C}
varias([f"/data/wow/achievement/{i}" for v in L.values() for i in v])
sys.stdout.reconfigure(encoding="utf-8")
for c in C:
    k=lee(f"/data/wow/achievement-category/{c}"); print(f"\n## {c} {k['name']['es_ES']}")
    fs=[lee(f"/data/wow/achievement/{i}") for i in L[c]]
    for a in sorted([f for f in fs if f],key=lambda a:a.get("display_order",0)):
        print(a["id"],a["name"].get("es_ES"),"|",(a.get("description")or{}).get("es_ES"),"|",a.get("points"), "·"+str((a.get("requirements")or{}).get("faction",{}).get("type","")) if a.get("requirements") else "")
