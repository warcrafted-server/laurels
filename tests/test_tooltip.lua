local mock = dofile("tests/wowmock.lua")
LaurelsDB, LaurelsCharDB = nil, nil
mock.clock = 1000
local SPELLS = { [21171] = 25851, [4540] = 433, [9] = 999999 }
mock.client({ UnitLevel = function() return 25 end, geterrorhandler = function() return error end,
    C_Item = { GetItemSpell = function(id) if SPELLS[id] then return "x", SPELLS[id] end end,
        GetItemNameByID = function(id) return id == 17202 and "Bola de nieve" or nil end } })
local NS = mock.loadAddon("Laurels")
local A, L = NS.Achievements, NS.L
mock.event("ADDON_LOADED", "Laurels")
mock.event("PLAYER_LOGIN")
mock.event("PLAYER_ENTERING_WORLD")
mock.pass(40)

local Kind = Enum.TooltipDataType
local function show(kind, data, tooltip)
    mock.now = mock.now + 2
    GameTooltip.lines = {}
    TooltipDataProcessor.callbacks[kind](tooltip or GameTooltip, data)
    return table.concat(GameTooltip.lines, "\n")
end
local function unit(id) return show(Kind.Unit, { guid = "Creature-0-1-0-1-" .. id .. "-0000000000" }) end
local function item(id) return show(Kind.Item, { id = id }) end
local function object(name) return show(Kind.Object, { lines = { { leftText = name } } }) end
local function says(text, id, action)
    assert(text:find((A.Text(A.byId[id])), 1, true), id .. " no sale: " .. text)
    assert(text:find(action, 1, true), text)
    assert(text:sub(-14) == "Addon: Laurels", text)
end

-- Alimañas: mientras falte; una vez hecho, nada.
says(unit(1412), 1206, L.TIP_LOVE)
NS.Count.Best("love:1412", 1)
assert(not unit(1412):find(L.TIP_LOVE, 1, true), "lo hecho no se marca")
-- Lo que cambia se ve al momento, sin esperar a que caduque lo guardado.
says(unit(2098), 1206, L.TIP_LOVE)
NS.Count.Best("love:2098", 1)
assert(#NS.Tooltip.Lines("unit", 2098) == 0)

-- Raros: primero la lista de su zona y después el escalón de la serie que toca.
local text = unit(61)
says(text, 900001, L.TIP_KILL)
assert(#GameTooltip.lines == 5 and text:find("0/10", 1, true), text)
assert(not text:find("0/25", 1, true))
NS.Count.Distinct("rares", 61)
NS.Count.Add("kill:61")
assert(unit(61) == "")

-- Jefes y criaturas con un objeto.
says(unit(11519), 629, L.TIP_KILL)
LaurelsCharDB.earned[629] = 0
assert(unit(11519) == "")
local winter = NS.Read.Faction() == "Horde" and { 3057, 259, 2784 } or { 2784, 1255, 3057 }
says(unit(winter[1]), winter[2], L.TIP_USEON:format("Bola de nieve"))
assert(not unit(winter[3]):find("Bola de nieve", 1, true), "un logro de la otra facción no se marca")
assert(unit(3) == "")

-- Jarra festiva: vacía, llena, en la mesa y en el barril. Al beberla deja de salir.
local function mugs(shown)
    for _, line in ipairs({ item(21174), item(21171), object("Jarra festiva"), object("Barril festivo"), object("Festive Mug") }) do
        assert((line ~= "") == shown, line)
    end
end
mugs(true)
says(object("Jarra festiva"), 1833, L.TIP_MUG)
says(item(21171), 1833, L.TIP_DRINK)
says(item(4540), 1832, L.TIP_EAT)
NS.Count.Distinct("drink", 21171)
mugs(false)
assert(item(9) == "" and item(1) == "")

-- Libros, por su título en los dos idiomas; restos flotantes, por su número.
says(object("Rise of the Horde"), 1244, L.TIP_READ)
says(object("El levantamiento de la Horda"), 1244, L.TIP_READ)
says(show(Kind.Object, { guid = "GameObject-0-1-0-1-180662-0000000000" }), 1257, L.TIP_FISH)
assert(object("Buzón") == "")

-- Otros recuadros, identidad oculta y casilla quitada: nada y sin errores.
assert(show(Kind.Unit, { guid = "Creature-0-1-0-1-11520-0" }, {}) == "")
assert(show(Kind.Unit, {}) == "" and show(Kind.Item, {}) == "" and show(Kind.Object, {}) == "")
assert(show(Kind.Unit, { guid = "Player-1-0001" }) == "")
NS.Settings:Set("tooltip.show", false)
assert(unit(3654) == "")
NS.Settings:Set("tooltip.show", true)
assert(unit(3654) ~= "")

-- Todo lo indexado existe y tiene qué decir.
for _, entry in ipairs(NS.Data.achievements) do assert(entry[5] and A.Text(entry)) end
