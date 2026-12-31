-- Las capturas de la copia de desarrollo: salen todas, con el personaje de muestra, y al acabar nada ha cambiado.
local mock = dofile("tests/wowmock.lua")
LaurelsDB, LaurelsCharDB = { window = { point = "TOP", relative = "TOP", x = 5, y = -7 } }, nil
mock.clock = 100000000
local cvar, panel, shots, errors, said = "jpeg", false, {}, {}, nil
local create, open = CreateFrame, Settings.OpenToCategory
local children = setmetatable({}, { __mode = "k" })
local function family(frame) children[frame] = children[frame] or {} return children[frame] end
mock.client({
    GetLocale = function() return "esES" end,
    time = function() return 100000000 end,
    C_CVar = { GetCVar = function() return cvar end, SetCVar = function(_, value) cvar = value end },
    SettingsPanel = { IsShown = function() return panel end, Close = function() panel = false end },
    geterrorhandler = function() return function(err) errors[#errors + 1] = tostring(err) end end,
    wipe = wipe or function(t) for key in pairs(t) do t[key] = nil end return t end,
    GetStatisticsCategoryList = function() return { 140, 153, 999 } end,
    GetCategoryInfo = function(id) return "Categoría " .. id, -1 end,
    GetCategoryNumAchievements = function() return 2 end,
    GetAchievementInfo = function(category, index)
        local id = ({ [140] = { 328, 7 }, [153] = { 839, 2396 }, [999] = { 1, 2 } })[category]
        id = id and id[index] or category
        return id, "Estadística " .. id
    end,
    GetAchievementNumCriteria = function() return 0 end,
    CreateFrame = function(kind, name, parent, ...)
        local frame = create(kind, name, parent, ...)
        if parent then table.insert(family(parent), frame) end
        function frame:GetFrameStrata() return self.strata or "MEDIUM" end
        function frame:GetScale() return self.scale or 1 end
        function frame:IsForbidden() return false end
        function frame:GetChildren() return unpack(family(self)) end
        function frame:GetRegions() end
        function frame:HighlightText() end
        for _, name in ipairs({ "SetOwner", "ClearLines", "AddLine" }) do frame[name] = frame[name] or function() end end
        return frame
    end,
})
Settings.OpenToCategory = function(id) panel = true return open(id) end
function UIParent:GetHeight() return 768 end
function UIParent:GetWidth() return 1365 end
function UIParent:GetChildren() return unpack(family(self)) end

local NS = mock.loadAddon("Laurels")
assert(loadfile("tools/Demo.lua"))("Laurels", NS)
NS.Say = function(text) said = text end
mock.event("ADDON_LOADED", "Laurels")
mock.event("PLAYER_LOGIN")
mock.event("PLAYER_ENTERING_WORLD")
local buttons = {}
for _, button in ipairs(mock.options.buttons) do buttons[button.text] = button.click end
buttons.Hacer()
assert(said:find("espera") and cvar == "jpeg")
mock.pass(60)
assert(LaurelsCharDB.settled)

local function copy(value)
    if type(value) ~= "table" then return tostring(value) end
    local keys, out = {}, {}
    for key in pairs(value) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for _, key in ipairs(keys) do out[#out + 1] = tostring(key) .. "=" .. copy(value[key]) end
    return "{" .. table.concat(out, ",") .. "}"
end
local function state()
    return table.concat({
        copy(LaurelsDB), copy(LaurelsCharDB), cvar, tostring(NS.L._active), tostring(NS.locale), tostring(NS.Read.ready), tostring(panel),
        tostring(NS.Read.Faction), tostring(NS.Read.Zone), tostring(NS.Achievements.EarnedAt), tostring(NS.Achievements.Recent),
        tostring(NS.Rules.Check), tostring(NS.Statistics.Value), tostring(NS.Statistics.Categories), tostring(NS.Settings.Get),
        tostring(NS.Achievements.Steps), tostring(NS.Rares.Stop), tostring(NS.Route.State), tostring(NS.Route.CanPoint), tostring(NS.Route.Points),
        tostring(NS.Welcome.Frame():IsShown()),
        NS.AchievementsPage.Get().title, NS.StatisticsPage.Get().title, tostring(NS.Host.IsShown()),
        LaurelsFrame and copy({ LaurelsFrame:GetPoint() }) .. LaurelsFrame.strata .. (LaurelsFrame.scale or 1) or "",
    }, "|")
end
NS.Host.Open("achievements")
NS.Host.Close()

local function alert()
    for _, child in ipairs({ UIParent:GetChildren() }) do if child.Fade and child.Shield and child:IsShown() then return child end end
end
local function small()
    for _, child in ipairs({ UIParent:GetChildren() }) do if child.step and child.Amount and child:IsShown() then return child end end
end
mock.client({ Screenshot = function()
    assert(cvar == "png" and NS.Read.ready == false)
    local toast = alert()
    shots[#shots + 1] = { window = LaurelsFrame:IsShown(), title = LaurelsFrame.titleValue, alert = toast and toast.name, panel = panel,
        near = small() and small().step, welcome = NS.Welcome.Frame():IsShown(), tip = LaurelsDemoTooltip and LaurelsDemoTooltip:IsShown(),
        label = NS.Achievements.StepLabel(NS.Achievements.Steps(4)[1]), areas = NS.Places.Missing(NS.Achievements.byId[772]), lines = NS.AchievementsPage.Details(NS.Achievements.byId[772]),
        share = NS.AchievementsPage.Get().Share:GetText(),
        scale = LaurelsFrame.scale, stats = NS.StatisticsPage.Entries(), points = NS.Parts.Number(1234567), hundred = NS.Parts.Number(123), level = (NS.Achievements.EarnedAt(9)) }
end })

local function check(button, count, words)
    shots = {}
    local before = state()
    buttons[button]()
    mock.pass(90)
    assert(#errors == 0, table.concat(errors, "\n"))
    assert(#shots == count, #shots)
    for index, shot in ipairs(shots) do
        assert(shot.points == words.number and shot.hundred == "123")
        assert(shot.window == (index <= 8), index)
        assert((shot.alert ~= nil) == (index == 9) and shot.panel == (index == 14) and shot.level, index)
        assert((shot.near ~= nil) == (index == 10) and (shot.tip or false) == (index == 11) and shot.welcome == (index == 12), index)
        assert(shot.label == words.step and #shot.areas == 5 and shot.areas[5].name == words.area, index)
        for _, line in ipairs(shot.lines) do assert(line.done == (line.stop == nil), line.label) end
        assert(shot.share == words.share, index)
        if index <= 8 then
            assert(shot.title == (index <= 6 and words.achievements or words.statistics), index)
            assert(shot.scale > 1 and shot.scale * 575 <= 768 and shot.scale * 980 <= 1365)
        end
    end
    assert(shots[9].alert == NS.Achievements.byId[630][words.name][1])
    assert(shots[7].stats[1].name == words.stat, shots[7].stats[1].name)
    assert(said:find("^" .. count .. " capturas hechas%.$"), said)
    assert(state() == before, state() .. "\n" .. before)
end
check("Hacer", 14, { step = "Bronco Mordeveloz", area = "Isla del Purgatorio", share = "Compartir logros", achievements = "Logros", statistics = "Estadísticas", name = 7, number = "1.234.567", stat = "Estadística 328" })
check("Hacer en inglés", 13, { step = "Gruff Swiftbite", area = "Purgation Isle", share = "Share achievements", achievements = "Achievements", statistics = "Statistics", name = 8, number = "1,234,567", stat = "Total gold acquired" })

-- Salir del juego a medias también lo devuelve todo.
local before = state()
buttons["Hacer en inglés"]()
mock.pass(6)
assert(state() ~= before)
mock.event("PLAYER_LOGOUT")
assert(state() == before, state() .. "\n" .. before)
mock.clean()
Settings.OpenToCategory = open
