-- Capturas de Laurels con datos inventados, para la web y CurseForge. Solo va en la copia de desarrollo: no se publica.
-- No escribe nada en los datos guardados: mientras dura, las páginas leen de aquí y el recuento de logros está parado.
local _, NS = ...
NS.Demo = {}
local Demo = NS.Demo
local DAY = 86400

---------------------------------------------------------------- personaje de muestra
-- Días que hace que consiguió cada logro.
local EARNED = {
    [630] = 0, [9] = 1, [778] = 2, [506] = 3,
    [6] = 31, [7] = 24, [8] = 13, [503] = 27, [504] = 21, [505] = 12, [1176] = 26, [1177] = 6,
    [776] = 30, [627] = 25, [779] = 22, [802] = 20, [780] = 16, [841] = 9,
    [844] = 15, [845] = 11, [629] = 19, [628] = 17, [631] = 14, [632] = 10, [633] = 8, [635] = 5,
    [116] = 18, [121] = 23, [126] = 12, [131] = 24, [238] = 16, [166] = 7, [522] = 4, [621] = 9, [545] = 6,
}
local HAVE = { level = 44, gold = 742 }
local ZONES = { [772] = 7, [761] = 4, [782] = 3, [777] = 2, [846] = 5, [848] = 1 }
-- Bichos ya derrotados o saludados; los demás faltan.
local DONE = { ["distinct:rares"] = 7 }
for _, what in ipairs({ "kill:276180", "kill:100", "kill:99", "love:2098", "love:890", "love:883", "love:721", "love:4166",
    "love:6368", "love:1933", "love:620", "love:1420" }) do DONE[what] = 1 end
-- Laderas de Trabalomas, en el orden del cliente: { criterio, descubierta, español, inglés }.
local HILLS = {
    { 401, true, "Colinas de Darrow", "Darrow Hill" }, { 402, true, "Molino Tarren", "Tarren Mill" },
    { 403, true, "Castillo de Durnholde", "Durnholde Keep" }, { 404, false, "Dun Garok", "Dun Garok" },
    { 405, true, "Granja Nethander", "Nethander Stead" }, { 406, true, "Playa del Este", "Eastern Strand" },
    { 407, true, "Costasur", "Southshore" }, { 408, true, "Campos de Trabalomas", "Hillsbrad Fields" },
    { 409, false, "Playa del Oeste", "Western Strand" }, { 410, false, "Mina Azur", "Azurelode Mine" },
    { 411, false, "Torre Austral", "Southpoint Tower" }, { 456, false, "Isla del Purgatorio", "Purgation Isle" },
}
local STEPS = {
    { id = 910012, have = 3, need = 5, step = "count:kill:100" },
    { id = 772, have = 7, need = 12, step = 8 },
    { id = 1206, have = 9, need = 16, step = "count:love:721" },
    { id = 900001, have = 7, need = 10, step = 276180 },
}

local MONEY = {
    [328] = 9184632, [333] = 3127845, [326] = 2846310, [919] = 2415900, [331] = 185000, [332] = 420000, [921] = 794577,
    [1146] = 412350, [1147] = 1800, [1148] = 9630, [1150] = 60000, [334] = 2958740,
}
local VALUES = {
    [329] = 214, [330] = 63,
    [839] = 58, [840] = 33, [53] = 9, [49] = 5, [55] = 18, [51] = 10, [52] = 27, [105] = 16, [64179] = 4, [64176] = 2,
    [393] = 3, [394] = 5, [395] = 11, [586] = 14, [64348] = 22, [64349] = 17, [64350] = 6, [64351] = 4, [64352] = 2,
    [193] = 1284, [527] = 1731, [197] = 3918240, [528] = 1204377, [189] = 912, [829] = 1460, [198] = 286115, [830] = 741908,
    [1197] = 5872, [1198] = 5106, [98] = 527, [94] = 18, [932] = 41, [933] = 2,
}
local TEXTS = {
    es = { [2396] = "Garganta Grito de Guerra", [2397] = "Garganta Grito de Guerra" },
    en = { [2396] = "Warsong Gulch", [2397] = "Warsong Gulch" },
}

-- El cliente solo da los nombres de las estadísticas en su idioma.
local CATEGORIES = {
    [130] = "Character", [140] = "Wealth", [145] = "Consumables", [147] = "Reputation", [191] = "Gear", [21] = "Player vs. Player",
    [153] = "Battlegrounds", [154] = "World", [141] = "Combat", [14807] = "Dungeons & Raids", [14821] = "Boss Kills", [128] = "Kills",
    [135] = "Creatures", [136] = "Honorable Kills", [137] = "Killing Blows", [122] = "Deaths", [124] = "Battlegrounds",
    [125] = "Dungeons and Raids", [126] = "World", [127] = "Resurrection", [133] = "Quests", [132] = "Skills",
    [178] = "Secondary Skills", [173] = "Professions", [134] = "Travel", [131] = "Social",
}
local ROWS = {
    [328] = "Total gold acquired", [333] = "Gold looted", [326] = "Gold from quest rewards", [919] = "Gold earned from auctions",
    [329] = "Auctions posted", [330] = "Auction purchases", [331] = "Most expensive bid on auction",
    [332] = "Most expensive auction sold", [921] = "Gold from vendors", [1146] = "Gold spent on travel",
    [1147] = "Gold spent at barber shops", [1148] = "Gold spent on postage", [1150] = "Gold spent on talent tree respecs",
    [334] = "Most gold ever owned",
    [839] = "Battlegrounds played", [2396] = "Battleground played the most", [840] = "Battlegrounds won",
    [2397] = "Battleground won the most", [53] = "Alterac Valley battles", [49] = "Alterac Valley victories",
    [55] = "Arathi Basin battles", [51] = "Arathi Basin victories", [52] = "Warsong Gulch battles", [105] = "Warsong Gulch victories",
    [64179] = "Darkspear Islands battles", [64176] = "Darkspear Islands victories", [393] = "Alterac Valley towers defended",
    [394] = "Alterac Valley towers captured", [395] = "Warsong Gulch flags captured", [586] = "Warsong Gulch flags returned",
    [64348] = "Arathi Basin bases assaulted", [64349] = "Arathi Basin bases defended", [64350] = "Darkspear Islands bases assaulted",
    [64351] = "Darkspear Islands bases defended", [64352] = "Darkspear Islands flags captured",
}

---------------------------------------------------------------- lo que se cambia y se devuelve
local kept, running
local swapped, moved = {}, {}
local function swap(owner, key, value)
    swapped[#swapped + 1] = { owner, key, rawget(owner, key) }
    owner[key] = value
end

-- Textos que las páginas ponen una sola vez, al construirse.
local FIXED = { "ACHIEVEMENTS", "STATISTICS", "SEARCH", "RECENT", "RECENT_NONE", "PROGRESS", "STEPS", "STEPS_NONE",
    "WELCOME_TITLE", "WELCOME_LEGACY", "WELCOME_WHERE", "WELCOME_RANK", "WELCOME_HOW", "WELCOME_SEE", "WELCOME_JOIN" }
local function translate(frame, words)
    for _, region in ipairs({ frame:GetRegions() }) do
        local text = region.GetText and region:GetText()
        if text and words[text] then region:SetText(words[text]) end
    end
    for _, child in ipairs({ frame:GetChildren() }) do translate(child, words) end
end
local function speak(from, to)
    NS.L._active = to
    if from == to then return end
    local words = {}
    for _, key in ipairs(FIXED) do words[from[key]] = to[key] end
    for _, page in ipairs({ NS.AchievementsPage.Get(), NS.StatisticsPage.Get() }) do
        page.title = words[page.title] or page.title
        translate(page, words)
        if page.Filter then page.Filter:GenerateMenu() page.Share:SetText(to.SHARE) end
    end
    translate(NS.Welcome.Frame(), words)
end

local function sample(english)
    local now, Achievements = time(), NS.Achievements
    local clientCategories = NS.Statistics.Categories
    local function earnedAt(id) return EARNED[id] and now - EARNED[id] * DAY - 3600 or nil end
    swap(NS.Read, "ready", false)
    swap(NS.Read, "Faction", function() return "Alliance" end)
    -- Como el lector, siempre las mismas filas: los puntos por marcar se casan con ellas.
    local zones = {}
    swap(NS.Read, "Zone", function(id)
        if zones[id] then return zones[id] end
        local zone = { done = EARNED[id] ~= nil, rows = {}, have = 0, need = 0, known = true }
        for index, area in ipairs(id == 772 and HILLS or {}) do
            zone.rows[index] = { asset = area[1], done = area[2], label = area[english and 4 or 3] }
            zone.have, zone.need = zone.have + (area[2] and 1 or 0), index
        end
        zones[id] = zone
        return zone
    end)
    swap(Achievements, "EarnedAt", earnedAt)
    swap(Achievements, "Recent", function(limit)
        local found = {}
        for id in pairs(EARNED) do found[#found + 1] = { entry = assert(Achievements.byId[id], id), when = earnedAt(id) } end
        table.sort(found, function(a, b)
            if a.when ~= b.when then return a.when > b.when end
            return a.entry.order < b.entry.order
        end)
        for index = #found, limit + 1, -1 do found[index] = nil end
        return found
    end)
    swap(Achievements, "Steps", function(limit)
        local found = {}
        for index = 1, math.min(limit, #STEPS) do
            local step = STEPS[index]
            found[index] = { id = step.id, have = step.have, need = step.need, step = step.step, at = now - index * 5400 }
        end
        return found
    end)
    -- Los botones de marcar salen aunque no haya con qué guiar, y sin contar con la ruta que lleve el jugador.
    swap(NS.Rares, "Stop", function(entry, rule)
        if entry[1] == 910012 and type(rule) == "table" and not DONE[rule[2]] then
            return { place = { 0, "rare:" .. rule[2], 0, 0, 0, 0, 0 }, rare = true, name = Achievements.Label(rule) }
        end
    end)
    swap(NS.Route, "State", function(entry) return NS.Places.Door(entry) and "door" or nil end)
    swap(NS.Route, "CanPoint", function() return true end)
    swap(NS.Route, "Points", function() return false end)
    swap(NS.Rules, "Check", function(kind, arg, need)
        local have = HAVE[kind]
        if kind == "ach" then have = EARNED[arg] and need or 0
        elseif kind == "zone" then have = EARNED[arg] and need or math.min(ZONES[arg] or 0, need - 1)
        elseif kind == "stat" and type(arg) == "number" and VALUES[arg] then have = VALUES[arg]
        elseif kind == "count" and DONE[arg] then have = DONE[arg]
        elseif not have then have = math.floor(need * 0.4) end
        return math.min(have, need), need, have >= need
    end)
    -- El cliente separa los miles según su idioma, no el de la captura.
    swap(NS.Parts, "Number", function(value)
        local digits = tostring(math.floor(tonumber(value) or 0)):reverse():gsub("(%d%d%d)", "%1" .. (english and "," or "."))
        return (digits:reverse():gsub("^[,.]", ""))
    end)
    swap(NS.Statistics, "Value", function(id)
        if MONEY[id] then return (C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString)(MONEY[id]) end
        local text = TEXTS[english and "en" or "es"][id]
        return text or (VALUES[id] and NS.Parts.Number(VALUES[id])) or "--"
    end)
    if english then
        swap(NS.Statistics, "Categories", function()
            local found = {}
            for _, category in ipairs(clientCategories()) do
                if CATEGORIES[category.id] then
                    local rows = {}
                    for _, row in ipairs(category.rows) do
                        if ROWS[row.id] then rows[#rows + 1] = { id = row.id, name = ROWS[row.id] } end
                    end
                    found[#found + 1] = {
                        id = category.id, name = CATEGORIES[category.id], parent = category.parent, order = category.order, rows = rows,
                    }
                end
            end
            return found
        end)
    end
    local get = NS.Settings.Get
    swap(NS.Settings, "Get", function(self, key)
        if key == "alerts.show" then return true end
        return get(self, key)
    end)
    swap(NS, "locale", english and "enUS" or "esES")
end

---------------------------------------------------------------- escenario
-- Deja la ventana centrada y lo más grande que quepa. `side` es lo que le sobresale por la derecha.
local function present(frame, side, limit)
    if not moved[frame] then
        moved[frame] = { strata = frame:GetFrameStrata(), scale = frame:GetScale(), point = { frame:GetPoint(1) } }
    end
    side = side or 0
    local width, height = math.max(frame:GetWidth(), 100) + side, math.max(frame:GetHeight(), 60)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetScale(math.min(limit or 2, UIParent:GetHeight() * 0.88 / height, UIParent:GetWidth() * 0.94 / width))
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", -side / 2, 0)
end
local function putBack()
    for frame, was in pairs(moved) do
        frame:SetFrameStrata(was.strata)
        frame:SetScale(was.scale)
        frame:ClearAllPoints()
        if was.point[1] then frame:SetPoint(unpack(was.point)) end
    end
    wipe(moved)
end

local backdrop, shield
local function stage()
    if not backdrop then
        backdrop = CreateFrame("Frame", nil, UIParent)
        backdrop:SetAllPoints()
        backdrop:SetFrameLevel(9000)
        local black = backdrop:CreateTexture(nil, "BACKGROUND")
        black:SetAllPoints()
        black:SetColorTexture(0, 0, 0, 1)
        shield = CreateFrame("Frame", nil, UIParent)
        shield:SetAllPoints()
        shield:SetFrameStrata("TOOLTIP")
        shield:EnableMouse(true)
    end
    backdrop:SetFrameStrata("DIALOG")
    backdrop:Show()
    shield:Show()
end

local about, tip
local function restore()
    if not kept then return end
    local before = kept
    kept = nil
    if about then about:Hide() end
    if tip then tip:Hide() end
    NS.Welcome.Frame():SetShown(before.welcome)
    NS.Alert.Next()
    if backdrop then backdrop:Hide() shield:Hide() end
    putBack()
    for index = #swapped, 1, -1 do
        local change = swapped[index]
        change[1][change[2]] = change[3]
    end
    wipe(swapped)
    speak(NS.L._active, before.language)
    C_CVar.SetCVar("screenshotFormat", before.format)
    NS.AchievementsPage.Select("summary")
    if before.shown then NS.Host.Open() else NS.Host.Close() end
    NS.Achievements.Mark()
end

---------------------------------------------------------------- capturas
local function window(key)
    NS.Host.Open(key)
    present(LaurelsFrame, 60)
end
-- Los avisos son marcos sin nombre.
local function alertFrame(...)
    for _, child in ipairs({ UIParent:GetChildren() }) do
        local match = not child:IsForbidden()
        for index = 1, select("#", ...) do match = match and child[select(index, ...)] end
        if match then return child end
    end
    error("sin aviso")
end
local function nearby()
    local entry = NS.Achievements.byId[910012]
    for _, rule in ipairs(entry[9]) do
        if rule[2] == "kill:472" then
            local title = NS.L.NEARBY:format(NS.Achievements.Label(rule))
            NS.Alert.Small(entry[5], title, NS.Achievements.Text(entry), "3/5", NS.L.TIP_KILL, 2)
        end
    end
    present(alertFrame("Amount", "Text", "Name", "Icon"), 0, 3)
end
local function creature(english)
    tip = tip or CreateFrame("GameTooltip", "LaurelsDemoTooltip", UIParent, "GameTooltipTemplate")
    local entry = NS.Achievements.byId[1206]
    tip:SetOwner(UIParent, "ANCHOR_NONE")
    tip:ClearLines()
    tip:AddLine(english and "Squirrel" or "Ardilla", 1, 1, 0)
    tip:AddLine(english and "Level 1 Critter" or "Nivel 1 Alimaña", 1, 1, 1)
    NS.Tooltip.Paint(tip, { { icon = entry[5], name = NS.Achievements.Text(entry), progress = "9/16", todo = NS.L.TIP_LOVE } })
    tip:Show()
    present(tip, 0, 3)
end

local function queue(english)
    local Page, Stats = NS.AchievementsPage, NS.StatisticsPage
    local list = {
        function() window("achievements") Page.Select("summary") end,
        function() window("achievements") Page.Open(1283) end,
        function() window("achievements") Page.Select("kingdoms") end,
        function() window("achievements") Page.Open(772) end,
        function() window("achievements") Page.Open(910012) end,
        function() window("achievements") Page.Select("quests") end,
        function() window("statistics") Stats.Select(140) end,
        function() window("statistics") Stats.Select(153) end,
        function()
            NS.Host.Close()
            for _, listener in ipairs(NS.Achievements.earnedListeners) do listener(NS.Achievements.byId[630]) end
            present(alertFrame("Fade", "Shield", "Points"), 0, 3)
        end,
        function()
            NS.Alert.Next()
            nearby()
        end,
        function() creature(english) end,
        function()
            tip:Hide()
            NS.Welcome.Frame():Show()
            present(NS.Welcome.Frame())
        end,
        function()
            NS.Welcome.Frame():Hide()
            about = NS.OpenWeb("Laurels", "laurels")
            present(about)
        end,
    }
    -- La página de opciones se escribe una vez, en el idioma del juego.
    if not english then
        list[#list + 1] = function()
            if about then about:Hide() end
            backdrop:SetFrameStrata("MEDIUM")
            NS.UI.OpenSettings()
        end
    end
    return list
end

function Demo.Shoot(english)
    if running then return end
    if NS.InCombat() then return NS.Say("sal del combate para hacer las capturas.") end
    if not LaurelsCharDB.settled then return NS.Say("espera un momento, aún está repasando tus logros.") end
    running = true
    if SettingsPanel and SettingsPanel:IsShown() then SettingsPanel:Close(true) end
    if LegacySystemFrame and LegacySystemFrame:IsShown() then HideUIPanel(LegacySystemFrame) end
    NS.AchievementsPage.Get()
    NS.StatisticsPage.Get()
    local welcome = NS.Welcome.Frame()
    kept = { language = NS.L._active, format = C_CVar.GetCVar("screenshotFormat"), shown = NS.Host.IsShown(), welcome = welcome:IsShown() }
    welcome:Hide()
    local quiet = _G.ActionStatus
    C_CVar.SetCVar("screenshotFormat", "png")
    if quiet then quiet:UnregisterEvent("SCREENSHOT_SUCCEEDED") end
    sample(english)
    stage()
    speak(kept.language, rawget(NS.L, english and "_enUS" or "_esES"))
    local actions, index, count, failed = queue(english), 0, 0, {}
    local function step()
        index = index + 1
        local action = actions[index]
        if not action then
            if SettingsPanel and SettingsPanel:IsShown() then SettingsPanel:Close(true) end
            restore()
            if quiet then quiet:RegisterEvent("SCREENSHOT_SUCCEEDED") end
            running = nil
            return NS.Say(count .. " capturas hechas." .. (#failed > 0 and " Han fallado: " .. table.concat(failed, ", ") .. "." or ""))
        end
        local ok, err = pcall(action)
        if not ok then
            failed[#failed + 1] = index
            geterrorhandler()(err)
        end
        C_Timer.After(1.5, function()
            Screenshot()
            count = count + 1
            C_Timer.After(1, step)
        end)
    end
    step()
end

NS.Events:On("PLAYER_LOGOUT", restore)
NS.Events:On("PLAYER_LOGIN", function()
    local page, layout = Settings.RegisterVerticalLayoutCategory("Laurels: capturas")
    local hint = "Tarda poco más de medio minuto. No toques nada hasta que lo diga el chat."
    layout:AddInitializer(CreateSettingsButtonInitializer("Capturas en español", "Hacer", function() Demo.Shoot(false) end, hint, true))
    layout:AddInitializer(CreateSettingsButtonInitializer("Capturas en inglés", "Hacer en inglés", function() Demo.Shoot(true) end, hint, true))
    Settings.RegisterAddOnCategory(page)
end)
