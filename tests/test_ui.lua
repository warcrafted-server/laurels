local mock = dofile("tests/wowmock.lua")
LaurelsDB, LaurelsCharDB = nil, nil
mock.clock = 1000
local level = 25
mock.client({
    UnitLevel = function() return level end,
    GetStatistic = function(id, index) if index then return nil, nil, ({ 98, 60 })[index] end return id == 98 and "60" or "--" end,
    GetStatisticsCategoryList = function() return { 21 } end,
    GetCategoryInfo = function() return "Misiones", -1 end,
    GetCategoryNumAchievements = function() return 2 end,
    GetAchievementInfo = function(id) return id, id == 98 and "Misiones completadas" or "Muertes totales" end,
    GetAchievementNumCriteria = function() return 0 end,
    GetAchievementCriteriaInfo = function() return nil, nil, nil, 0 end,
})
local NS = mock.loadAddon("Laurels")
local A, Page, Stats, Host = NS.Achievements, NS.AchievementsPage, NS.StatisticsPage, NS.Host
mock.event("ADDON_LOADED", "Laurels")
mock.event("PLAYER_LOGIN")
mock.event("PLAYER_ENTERING_WORLD")
mock.pass(40)

local function has(items, id)
    for _, item in ipairs(items) do if item.entry and item.entry[1] == id then return item end end
end

-- Ventana propia con las dos pestañas.
Host.Open("achievements")
assert(Host.IsShown() and LaurelsFrame.titleValue == NS.L.ACHIEVEMENTS)
assert(#LaurelsFrame.tabs == 2)
LaurelsFrame.tabs[2].mouseUp(LaurelsFrame.tabs[2], "LeftButton", true)
assert(LaurelsFrame.titleValue == NS.L.STATISTICS)
LaurelsFrame.tabs[1].mouseUp(LaurelsFrame.tabs[1], "LeftButton", true)
assert(LaurelsFrame.titleValue == NS.L.ACHIEVEMENTS)

-- Serie de niveles: solo el último conseguido y el siguiente.
Page.Select("character")
local items = Page.Entries()
assert(has(items, 7) and has(items, 8) and not has(items, 6) and not has(items, 9))
Page.SetFilter("earned")
items = Page.Entries()
assert(has(items, 7) and not has(items, 8))
Page.SetFilter("missing")
items = Page.Entries()
assert(not has(items, 7) and has(items, 8))
Page.SetFilter("all")

-- Buscar: en todas las categorías, sin tildes ni mayúsculas, y la serie entera.
Page.Search("LEVEL 10")
assert(has(Page.Entries(), 6))
Page.Search("zzzz")
assert(#Page.Entries() == 0)
Page.Search("")
assert(NS.Parts.Fold("Áéñ") == NS.Parts.Fold("áén"))

-- Todas las categorías se pintan y todos los logros tienen detalle legible.
for _, category in ipairs(NS.Data.categories) do Page.Select(category[1]) end
for _, entry in ipairs(NS.Data.achievements) do
    for _, line in ipairs((Page.Details(entry))) do assert(type(line.label) == "string", entry[1]) end
end
Page.Open(6)
assert(has(Page.Entries(), 7))

-- Un apartado con otros dentro se abre al elegirlo y se cierra con otro clic o con su signo.
local Tree = Page.Get().Tree
local exploration
for _, item in ipairs(Tree.items) do if item.key == "exploration" then exploration = item end end
Page.Select("summary")
Tree.open = {}
Tree:Click(exploration)
assert(Tree.open.exploration and Tree.selected == "exploration")
Tree:Click(exploration)
assert(not Tree.open.exploration and Tree.selected == "exploration")
Page.Refresh()
assert(not Tree.open.exploration)
Tree:Toggle(exploration)
assert(Tree.open.exploration)

-- Estadísticas.
Host.Open("statistics")
Stats.Select(21)
assert(#Stats.Entries() == 2)
Stats.Search("muertes")
assert(#Stats.Entries() == 2 and Stats.Entries()[1].header)
Stats.Search("")
Host.Close()
assert(not Host.IsShown())

-- Aviso al conseguir un logro: se enseña, abre el logro y se va solo.
local alert
level = 30
mock.event("PLAYER_LEVEL_UP", 30)
mock.pass(2)
for _, frame in ipairs(mock.frames) do if frame.id == 8 and frame.Points then alert = frame end end
assert(alert and alert.shown)
alert:RunScript("OnClick", "LeftButton")
assert(Host.IsShown() and has(Page.Entries(), 8))
mock.pass(10)
assert(not alert.shown)
Host.Close()
NS.Settings:Set("alerts.show", false)
level = 40
mock.event("PLAYER_LEVEL_UP", 40)
mock.pass(2)
assert(A.EarnedAt(9) and not alert.shown)

-- Un paso: aviso pequeño que se va solo, portada y lista entera; desde ahí se abre el logro.
mock.client({ C_Item = { GetItemNameByID = function() return "Jarra festiva" end } })
NS.Count.Distinct("drink", 77)
mock.pass(2)
local small
for _, frame in ipairs(mock.frames) do if frame.step == "Jarra festiva" then small = frame end end
assert(small and small.shown and small.mouseClicks == false and small.Amount.text == "1/25")
mock.pass(10)
assert(not small.shown)
Host.Open("achievements")
Page.Select("summary")
local short
for _, frame in ipairs(mock.frames) do if frame.Fill and frame.id == 1833 and frame.shown then short = frame end end
assert(short and short.Name.text == "Jarra festiva" and short.Amount.text == "1/25")
Page.Select("steps")
assert(not Page.Get().Filter:IsShown() and not Page.Get().Empty:IsShown())
short:RunScript("OnClick")
assert(has(Page.Entries(), 1833) and Page.Get().Filter:IsShown())

-- Compartir está siempre a la vista, también en el resumen.
local Share, diary, page = Page.Get().Share, NS.CampfireDo, nil
NS.CampfireDo = { Open = function(number) page = number end, Achieved = function() end }
assert(Share:IsShown() and Share.text == NS.L.SHARE)
Page.Select("summary")
assert(Share:IsShown())
Share:Click()
assert(page == 3)
NS.CampfireDo = diary
Host.Close()
NS.Settings:Set("alerts.steps", false)
NS.Count.Distinct("drink", 78)
mock.pass(2)
assert(not small.shown and A.Steps(1)[1].have == 2)

-- Opciones del juego.
assert(mock.options.boxes.Laurels_alerts and mock.options.boxes.Laurels_steps and mock.options.boxes.Laurels_minimap and mock.options.boxes.Laurels_updates)

-- Dentro de la ventana de Legado: se quita su página y se le devuelve al volver.
local legacy = CreateFrame("Frame", nil, UIParent)
legacy.titleValue = "Recompensas"
legacy.SetTitle = function(self, text) self.titleValue = text end
legacy.GetTitleText = function(self) return { GetText = function() return self.titleValue end } end
legacy.Pages, legacy.Tabs, legacy.currentPage = {}, {}, 1
for index = 1, 2 do
    legacy.Pages[index] = CreateFrame("Frame", nil, legacy)
    legacy.Tabs[index] = CreateFrame("Frame", nil, legacy, "LargeSideTabButtonTemplate")
end
legacy.SelectPage = function(self, page)
    self.currentPage = page
    for index, frame in ipairs(self.Pages) do frame:SetShown(index == page) end
end
mock.client({ LegacySystemFrame = legacy })
local before = #mock.frames
mock.event("ADDON_LOADED", "Blizzard_LegacySystem")
local tabs = {}
for index = before + 1, #mock.frames do if mock.frames[index].key then tabs[#tabs + 1] = mock.frames[index] end end
assert(#tabs == 2, #tabs)
table.sort(tabs, function(a) return a.key == "achievements" end)
-- Estadísticas, abajo del todo; Logros, encima de ella.
assert(tabs[2].point[1] == "BOTTOMLEFT" and tabs[2].point[3] == "BOTTOMRIGHT" and tabs[2].point[5] == 60)
assert(tabs[1].point[2] == tabs[2] and tabs[1].point[3] == "TOPLEFT")
tabs[1].mouseUp(tabs[1], "LeftButton", true)
assert(legacy.titleValue == NS.L.ACHIEVEMENTS and not legacy.Pages[1]:IsShown())
assert(Page.Get():GetParent() == legacy and Page.Get():IsShown())
legacy:SelectPage(2)
assert(legacy.Pages[2]:IsShown() and not Page.Get():IsShown())
assert(legacy.titleValue == "Recompensas")
mock.event("ADDON_LOADED", "Blizzard_LegacySystem")
mock.clean()
