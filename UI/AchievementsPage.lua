local _, NS = ...
NS.AchievementsPage = {}
local Page = NS.AchievementsPage
local Parts, Achievements = NS.Parts, NS.Achievements

local CARD, LINE, HEADER, SHORT = 92, 18, 30, 50
local COLUMN = 262
local SUMMARY, STEPS = "summary", "steps"
local page, list, summary
local selected, words, filter, expanded = SUMMARY, "", "all", nil

---------------------------------------------------------------- qué se enseña
-- De una serie («nivel 10, 20, 30…») solo se ve lo último conseguido y lo siguiente.
local function onShow(entry)
    local earned = Achievements.EarnedAt(entry[1])
    if earned then
        local after = entry[6] and Achievements.byId[entry[6]]
        return not (after and Achievements.Mine(after) and Achievements.EarnedAt(after[1]))
    end
    local before = Achievements.Previous(entry)
    return not before or not Achievements.Mine(before) or Achievements.EarnedAt(before[1]) ~= nil
end
local function passes(entry)
    local earned = Achievements.EarnedAt(entry[1]) ~= nil
    -- Una proeza solo se enseña cuando se tiene.
    if entry[2] == "feats" and not earned then return false end
    return filter == "all" or (filter == "earned") == earned
end
local function matches(entry, query)
    local name, text = Achievements.Text(entry)
    if Parts.Fold(name):find(query, 1, true) or Parts.Fold(text):find(query, 1, true) then return true end
    for _, rule in ipairs(entry[9]) do
        if Parts.Fold(Achievements.Label(rule)):find(query, 1, true) then return true end
    end
    return false
end
function Page.Entries()
    local result = {}
    local query = Parts.Fold(words)
    for _, category in ipairs(NS.Data.categories) do
        local key = category[1]
        if query ~= "" or key == selected or category[2] == selected then
            local found = {}
            for _, entry in ipairs(NS.Data.achievements) do
                if entry[2] == key and Achievements.Mine(entry) and passes(entry) then
                    if query ~= "" and matches(entry, query) or query == "" and onShow(entry) then found[#found + 1] = entry end
                end
            end
            table.sort(found, function(a, b)
                local left, right = Achievements.EarnedAt(a[1]) ~= nil, Achievements.EarnedAt(b[1]) ~= nil
                if left ~= right then return left end
                return a.order < b.order
            end)
            if #found > 0 then
                if query ~= "" or category[2] or key ~= selected then result[#result + 1] = { header = Achievements.CategoryName(category) } end
                for _, entry in ipairs(found) do result[#result + 1] = { entry = entry } end
            end
        end
    end
    -- Con un solo apartado, su nombre ya está en la lista de la izquierda.
    if query == "" then
        local headers = 0
        for _, item in ipairs(result) do if item.header then headers = headers + 1 end end
        if headers == 1 and result[1].header then table.remove(result, 1) end
    end
    return result
end

-- Lo que se ve al desplegar: los pasos de la serie, las zonas por descubrir o la lista de requisitos.
function Page.Details(entry)
    local rows, done, need = Achievements.Progress(entry)
    local earned = Achievements.EarnedAt(entry[1]) ~= nil
    local lines, have, total = {}, done, need
    local only = #rows == 1 and rows[1]
    if only then
        have, total = only.have, only.need
        if only.rule[1] == "zone" then
            local zone = NS.Read.Zone(only.rule[2])
            have, total = zone.have or have, zone.need or total
            local stops = {}
            for _, stop in ipairs(NS.Places.Missing(entry)) do stops[stop.row] = stop end
            for _, row in ipairs(zone.rows or {}) do
                lines[#lines + 1] = { label = row.label, done = earned or row.done, stop = stops[row] }
            end
        end
    else
        for _, row in ipairs(rows) do
            local label = Achievements.Label(row.rule)
            if row.need > 1 and not row.done then label = ("%s (%s/%s)"):format(label, Parts.Number(row.have), Parts.Number(row.need)) end
            local rare = not row.done and not earned and NS.Rares.Is(row.rule)
            local stop = rare and NS.Rares.Stop(entry, row.rule) or nil
            lines[#lines + 1] = { label = label, done = row.done, open = row.rule[1] == "ach" and row.rule[2] or nil,
                stop = stop, unseen = rare and not stop }
        end
    end
    if #lines == 0 then
        local series = Achievements.Series(entry)
        if #series > 1 then
            for _, step in ipairs(series) do
                lines[#lines + 1] = { label = (Achievements.Text(step)), done = Achievements.EarnedAt(step[1]) ~= nil, current = step == entry }
            end
        end
    end
    if earned then have = total end
    return lines, have, total
end

---------------------------------------------------------------- tarjeta
local function when(stamp)
    if not stamp then return "" end
    if stamp == 0 then return NS.L.EARNED_BEFORE end
    return date(NS.L.DATE_FORMAT, stamp)
end
Page.When = when

local function buildCard(row)
    local card = CreateFrame("Frame", nil, row)
    card:SetAllPoints()
    row.Card = card
    card.Back = card:CreateTexture(nil, "BACKGROUND")
    card.Back:SetPoint("TOPLEFT", 0, -2)
    card.Back:SetPoint("BOTTOMRIGHT", 0, 2)
    card.Ribbon = card:CreateTexture(nil, "BORDER")
    card.Ribbon:SetPoint("TOPLEFT", 5, -7)
    card.Ribbon:SetPoint("TOPRIGHT", -84, -7)
    card.Ribbon:SetHeight(30)
    Parts.Atlas(card.Ribbon, "Legacy-Challenge-Cards-Ribbon-Brown")
    card.Icon = card:CreateTexture(nil, "ARTWORK")
    card.Icon:SetSize(46, 46)
    card.Icon:SetPoint("TOPLEFT", 17, -21)
    card.IconFrame = card:CreateTexture(nil, "OVERLAY")
    card.IconFrame:SetSize(56, 56)
    card.IconFrame:SetPoint("CENTER", card.Icon)
    Parts.Atlas(card.IconFrame, "Legacy-Tree-Frame-icon-frame")
    card.Name = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightMedium")
    card.Name:SetPoint("LEFT", card.Ribbon, "LEFT", 74, 1)
    card.Name:SetPoint("RIGHT", card.Ribbon, "RIGHT", -12, 1)
    card.Name:SetJustifyH("LEFT")
    card.Name:SetWordWrap(false)
    card.Text = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    card.Text:SetPoint("TOPLEFT", 79, -40)
    card.Text:SetPoint("RIGHT", -92, 0)
    card.Text:SetHeight(26)
    card.Text:SetJustifyH("LEFT")
    card.Text:SetJustifyV("TOP")
    card.Bar = Parts.Bar(card, 12)
    card.Bar:SetPoint("TOPLEFT", 80, -71)
    card.Bar:SetPoint("RIGHT", -100, 0)
    card.Shield = card:CreateTexture(nil, "ARTWORK")
    card.Shield:SetSize(38, 55)
    card.Shield:SetPoint("TOPRIGHT", -24, -10)
    Parts.Atlas(card.Shield, "Legacy-Tree-Frame-Points-Icon")
    card.Points = card:CreateFontString(nil, "OVERLAY", "GameFontNormalMed3")
    card.Points:SetPoint("CENTER", card.Shield, "CENTER", 0, -3)
    card.Date = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    card.Date:SetPoint("TOP", card.Shield, "BOTTOM", 0, -3)
    card.Date:SetTextColor(0.55, 0.9, 0.45)
    -- Comparte sitio con la fecha: solo sale en los logros de exploración y de mazmorras pendientes.
    card.Route = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
    card.Route:SetSize(82, 20)
    card.Route:SetPoint("TOP", card.Shield, "BOTTOM", 0, -2)
    card.Route:SetMotionScriptsWhileDisabled(true)
    card.Route:SetScript("OnClick", function() NS.Route.Toggle(row.item.entry) end)
    card.Route:SetScript("OnEnter", function(self)
        Parts.Tooltip(self, self:GetText(), { NS.L["ROUTE_TIP_" .. self.state] })
    end)
    card.Route:SetScript("OnLeave", Parts.HideTooltip)
    card.More = card:CreateTexture(nil, "OVERLAY")
    card.More:SetSize(14, 14)
    card.More:SetPoint("TOPLEFT", 6, -72)
    card.Lines = {}
end
local function buildLine(card, index)
    local line = CreateFrame("Button", nil, card)
    line:SetSize(COLUMN, LINE)
    line.Check = line:CreateTexture(nil, "ARTWORK")
    line.Check:SetSize(14, 14)
    line.Check:SetPoint("LEFT")
    line.Check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    line.Dot = line:CreateFontString(nil, "ARTWORK", "GameFontDisable")
    line.Dot:SetPoint("CENTER", line.Check)
    line.Dot:SetText("-")
    line.Pin = line:CreateTexture(nil, "ARTWORK")
    line.Pin:SetSize(15, 15)
    line.Pin:SetPoint("CENTER", line.Check)
    line.Label = line:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    line.Label:SetPoint("LEFT", 19, 0)
    line.Label:SetPoint("RIGHT")
    line.Label:SetJustifyH("LEFT")
    line.Label:SetWordWrap(false)
    line:SetScript("OnClick", function(self)
        if self.stop then
            NS.Route.Point(self:GetParent():GetParent().item.entry, self.stop)
            if self:IsMouseOver() then self:Hint() end
        elseif self.open then Page.Open(self.open) else self:GetParent():GetParent():Click() end
    end)
    function line:Hint()
        local hint = self.stop and (self.guiding and NS.L.LINE_UNMARK or NS.L.LINE_MARK) or self.open and NS.L.LINE_OPEN
            or self.unseen and NS.L.LINE_UNSEEN
        if hint then self.Label:SetTextColor(1, 1, 1) end
        if hint or self.Label:IsTruncated() then
            Parts.Tooltip(self, self.full, hint and { hint } or nil)
        end
    end
    line:SetScript("OnEnter", line.Hint)
    line:SetScript("OnLeave", function(self) Parts.HideTooltip() self:Colour() end)
    function line:Colour()
        if self.done then self.Label:SetTextColor(0.55, 0.9, 0.45)
        elseif self.open or self.guiding then self.Label:SetTextColor(1, 0.82, 0)
        else self.Label:SetTextColor(0.65, 0.65, 0.65) end
    end
    card.Lines[index] = line
    return line
end

-- Fila corta: un logro reciente o un paso dado.
local function buildShort(parent)
    local row = CreateFrame("Button", nil, parent)
    local back = row:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    Parts.Atlas(back, "Legacy-Challenge-Cards-Bar")
    row.Icon = row:CreateTexture(nil, "ARTWORK")
    row.Icon:SetSize(34, 34)
    row.Icon:SetPoint("LEFT", 10, 0)
    row.Amount = row:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    row.Amount:SetPoint("RIGHT", -14, 0)
    row.Name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.Name:SetPoint("TOPLEFT", 54, -8)
    row.Text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.Text:SetPoint("TOPLEFT", 54, -25)
    for _, text in ipairs({ row.Name, row.Text }) do
        text:SetPoint("RIGHT", row.Amount, "LEFT", -8, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
    end
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row:SetScript("OnClick", function(self) Page.Open(self.id) end)
    row:SetScript("OnEnter", function(self) Parts.Tooltip(self, self.title, self.lines) end)
    row:SetScript("OnLeave", Parts.HideTooltip)
    function row:Fill(entry, title, text, amount, lines)
        self.id, self.title, self.lines = entry[1], title, lines
        self.Icon:SetTexture(entry[5] or 134400)
        self.Name:SetText(title)
        self.Text:SetText(text)
        self.Amount:SetText(amount)
    end
    return row
end
local function paintStep(row, line, dated)
    local entry = Achievements.byId[line.id]
    local name, text = Achievements.Text(entry)
    local label = Achievements.StepLabel(line)
    local second = label and name or text
    if dated then second = ("%s  |cff8c8c8c%s|r"):format(second, when(line.at)) end
    row:Fill(entry, label or name, second, ("%s/%s"):format(Parts.Number(line.have), Parts.Number(line.need)),
        label and { name, text, when(line.at) } or { text, when(line.at) })
end

local function rowsOf(count) return math.ceil(count / 2) end
local function extent(item)
    if item.line then return SHORT end
    if item.header then return HEADER end
    if expanded ~= item.entry[1] then return CARD end
    local lines = Page.Details(item.entry)
    return CARD + (#lines > 0 and rowsOf(#lines) * LINE + 22 or 0)
end

local function paint(row, item)
    if not row.Card then
        buildCard(row)
        row.Header = row:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
        row.Header:SetPoint("BOTTOMLEFT", 8, 6)
        row:SetScript("OnClick", function(self) if self.item and self.item.entry then Page.Toggle(self.item.entry) end end)
    end
    row.item = item
    row.Header:SetShown(item.header ~= nil)
    row.Card:SetShown(item.entry ~= nil)
    if item.line and not row.Step then
        row.Step = buildShort(row)
        row.Step:SetPoint("TOPLEFT", 7, -2)
        row.Step:SetPoint("BOTTOMRIGHT", -2, 2)
    end
    if row.Step then row.Step:SetShown(item.line ~= nil) end
    if item.line then paintStep(row.Step, item.line, true) return end
    if item.header then row.Header:SetText(item.header) return end

    local card, entry = row.Card, item.entry
    local earned = Achievements.EarnedAt(entry[1])
    local lines, have, need = Page.Details(entry)
    local open = expanded == entry[1] and #lines > 0
    Parts.Atlas(card.Back, "Legacy-Challenge-Cards")
    local name, text = Achievements.Text(entry)
    card.Name:SetText(name)
    card.Text:SetText(text)
    card.Icon:SetTexture(entry[5] or 134400)
    card.Points:SetText(entry[3] > 0 and entry[3] or "")
    card.Shield:SetShown(entry[3] > 0)
    card.Date:SetText(when(earned))
    local route = not earned and NS.Route.State(entry) or nil
    card.Route.state = route
    card.Route:SetShown(route ~= nil)
    if route then
        card.Route:SetText(route == "stop" and NS.L.ROUTE_STOP or route == "door" and NS.L.ROUTE_DOOR or NS.L.ROUTE)
        card.Route:SetEnabled(route ~= "far")
    end
    for _, texture in ipairs({ card.Back, card.Ribbon, card.Icon, card.IconFrame, card.Shield }) do texture:SetDesaturated(not earned) end
    local tone = earned and 1 or 0.75
    card.Back:SetVertexColor(tone, tone, tone)
    card.Name:SetTextColor(earned and 1 or 0.8, earned and 0.82 or 0.8, earned and 0 or 0.8)
    card.Points:SetTextColor(earned and 1 or 0.7, earned and 0.82 or 0.7, earned and 0 or 0.7)
    card.Bar:SetShown(not earned and need > 1)
    if not earned and need > 1 then card.Bar:Fill(have, need) end
    card.More:SetShown(#lines > 0)
    card.More:SetTexture(open and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
    local perColumn = rowsOf(#lines)
    for index = 1, math.max(#lines, #card.Lines) do
        local data = open and lines[index]
        local line = card.Lines[index] or data and buildLine(card, index)
        if line then line:SetShown(data and true or false) end
        if data then
            -- Se lee de arriba abajo, primero la columna izquierda.
            local column = index > perColumn and 1 or 0
            line:ClearAllPoints()
            line:SetPoint("TOPLEFT", 40 + column * (COLUMN + 14), -(CARD - 2) - (index - 1 - column * perColumn) * LINE)
            line.full, line.done, line.open, line.unseen = data.label, data.done, data.open, data.unseen
            line.Label:SetText(data.label)
            line.Check:SetShown(data.done)
            line.stop = data.stop and NS.Route.CanPoint(data.stop) and data.stop or nil
            line.guiding = line.stop ~= nil and NS.Route.Points(entry, line.stop)
            line.Dot:SetShown(not data.done and not line.stop)
            line.Pin:SetShown(line.stop ~= nil)
            if line.stop then Parts.Atlas(line.Pin, line.guiding and "Waypoint-MapPin-Tracked" or "Waypoint-MapPin-Untracked") end
            line:Colour()
        end
    end
end

---------------------------------------------------------------- resumen y progresos
local function buildSummary()
    summary = CreateFrame("Frame", nil, page.Right)
    summary:SetAllPoints()
    -- Dos columnas: lo conseguido y lo que avanza.
    local function shortList(right, title, none)
        local rows = {}
        local name = summary:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
        name:SetPoint("TOPLEFT", summary, right and "TOP" or "TOPLEFT", right and 10 or 16, -14)
        name:SetText(title)
        rows.None = summary:CreateFontString(nil, "ARTWORK", "GameFontDisable")
        rows.None:SetPoint("TOPLEFT", summary, right and "TOP" or "TOPLEFT", right and 10 or 16, -44)
        rows.None:SetPoint("RIGHT", summary, right and "RIGHT" or "CENTER", -16, 0)
        rows.None:SetJustifyH("LEFT")
        rows.None:SetText(none)
        for index = 1, 4 do
            local row = buildShort(summary)
            row:SetHeight(46)
            row:SetPoint("TOPLEFT", summary, right and "TOP" or "TOPLEFT", right and 6 or 12, -36 - (index - 1) * 49)
            row:SetPoint("RIGHT", summary, right and "RIGHT" or "CENTER", right and -12 or -6, 0)
            rows[index] = row
        end
        return rows
    end
    summary.Recent = shortList(false, NS.L.RECENT, NS.L.RECENT_NONE)
    summary.Steps = shortList(true, NS.L.STEPS, NS.L.STEPS_NONE)
    local progress = summary:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    progress:SetPoint("TOPLEFT", 16, -244)
    progress:SetText(NS.L.PROGRESS)
    summary.Total = Parts.Bar(summary, 20)
    summary.Total:SetPoint("TOPLEFT", 18, -270)
    summary.Total:SetPoint("RIGHT", -18, 0)
    summary.Bars = {}
    for _, category in ipairs(NS.Data.categories) do
        if not category[2] and category[1] ~= "feats" then
            local index = #summary.Bars
            local bar = Parts.Bar(summary, 18)
            local column = index % 2
            bar:SetPoint("TOPLEFT", summary, column == 0 and "TOPLEFT" or "TOP", column == 0 and 18 or 8, -304 - math.floor(index / 2) * 31)
            bar:SetPoint("RIGHT", summary, column == 0 and "CENTER" or "RIGHT", column == 0 and -8 or -18, 0)
            bar.category = category
            bar:EnableMouse(true)
            bar:SetScript("OnMouseUp", function(self) Page.Select(self.category[1]) end)
            summary.Bars[index + 1] = bar
        end
    end
end
local function paintSummary()
    local recent, steps = Achievements.Recent(4), Achievements.Steps(4)
    summary.Recent.None:SetShown(#recent == 0)
    summary.Steps.None:SetShown(#steps == 0)
    for index = 1, 4 do
        local data, row = recent[index], summary.Recent[index]
        row:SetShown(data ~= nil)
        if data then
            local name, text = Achievements.Text(data.entry)
            row:Fill(data.entry, name, when(data.when), data.entry[3] > 0 and data.entry[3] or "", { text })
        end
        summary.Steps[index]:SetShown(steps[index] ~= nil)
        if steps[index] then paintStep(summary.Steps[index], steps[index]) end
    end
    local earned, total = Achievements.Totals()
    summary.Total:Fill(earned, total, NS.L.TOTAL)
    for _, bar in ipairs(summary.Bars) do
        local have, need = Achievements.Totals(bar.category[1])
        bar:Fill(have, need, Achievements.CategoryName(bar.category))
    end
end

---------------------------------------------------------------- página
local function tree()
    local items = { { key = SUMMARY, name = NS.L.SUMMARY }, { key = STEPS, name = NS.L.STEPS } }
    for _, category in ipairs(NS.Data.categories) do
        local earned, total = Achievements.Totals(category[1])
        local feats = category[1] == "feats"
        if total > 0 and (not feats or earned > 0) then
            items[#items + 1] = {
                key = category[1], parent = category[2], name = Achievements.CategoryName(category),
                note = feats and tostring(earned) or earned .. "/" .. total,
            }
        end
    end
    return items
end
local current
function Page.Refresh(keep)
    if not page or not page:IsVisible() then return end
    if NS.Read.ready then NS.Read.Begin() end
    local _, _, points, all = Achievements.Totals()
    page.Header:SetText(NS.L.POINTS:format(Parts.Number(points), Parts.Number(all)))
    page.Tree.selected = words == "" and selected or nil
    page.Tree:SetItems(tree())
    local home = words == "" and selected == SUMMARY
    summary:SetShown(home)
    list.box:SetShown(not home)
    local steps = words == "" and selected == STEPS
    page.Filter:SetShown(not home and not steps)
    page.Empty:Hide()
    if home then
        list.bar:Hide()
        paintSummary()
        return
    end
    if steps then
        current = {}
        for index, line in ipairs(Achievements.Steps(30)) do current[index] = { line = line } end
    else
        current = Page.Entries()
    end
    list:Set(current, keep)
    page.Empty:SetShown(#current == 0)
    page.Empty:SetText(steps and NS.L.STEPS_NONE or words ~= "" and NS.L.SEARCH_NONE or NS.L.LIST_NONE)
end
function Page.Select(key)
    selected, expanded = key, nil
    if words ~= "" then
        words = ""
        page.Search:SetText("")
    end
    page.Tree:Select(key)
    Page.Refresh()
end
function Page.Toggle(entry)
    if #Page.Details(entry) == 0 then return end
    expanded = expanded ~= entry[1] and entry[1] or nil
    Page.Refresh(true)
end
function Page.SetFilter(value) filter = value Page.Refresh() end
function Page.Search(text)
    if text == words then return end
    words, expanded = text, nil
    Page.Refresh()
end
-- Va a un logro concreto, desde un aviso, el resumen o la lista de otro logro.
function Page.Open(id)
    local entry = Achievements.byId[id]
    if not entry then return end
    NS.Host.Open("achievements")
    filter, selected, expanded = "all", entry[2], id
    words = ""
    page.Search:SetText("")
    page.Filter:GenerateMenu()
    page.Tree:Select(selected)
    Page.Refresh()
    local shown = entry
    -- Si la serie ya va más adelante, se enseña el paso que está a la vista.
    if not onShow(entry) then
        for _, step in ipairs(Achievements.Series(entry)) do if onShow(step) then shown = step break end end
        expanded = shown[1]
        Page.Refresh()
    end
    for _, item in ipairs(current) do if item.entry == shown then list:ScrollTo(item) return end end
end
function Page.Get()
    if page then return page end
    page = Parts.Page(Page.Select, Page.Search)
    page.title = NS.L.ACHIEVEMENTS
    page.Share = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
    page.Share:SetSize(150, 22)
    page.Share:SetPoint("RIGHT", page.Search, "LEFT", -14, 0)
    page.Share:SetText(NS.L.SHARE)
    page.Share:SetScript("OnClick", function() NS.CampfireDo.Open(3) end)
    page.Share:SetScript("OnEnter", function(self) Parts.Tooltip(self, NS.L.SHARE, { NS.L.SHARE_TIP }) end)
    page.Share:SetScript("OnLeave", Parts.HideTooltip)
    page.Filter = CreateFrame("DropdownButton", nil, page, "WowStyle1DropdownTemplate")
    page.Filter:SetWidth(150)
    page.Filter:SetPoint("RIGHT", page.Share, "LEFT", -14, 0)
    page.Filter:SetupMenu(function(_, root)
        for _, option in ipairs({ { "all", NS.L.FILTER_ALL }, { "earned", NS.L.FILTER_EARNED }, { "missing", NS.L.FILTER_MISSING } }) do
            root:CreateRadio(option[2], function(value) return filter == value end, Page.SetFilter, option[1])
        end
    end)
    list = Parts.List(page.Right, extent, paint)
    buildSummary()
    page:SetScript("OnShow", function() Page.Refresh() end)
    page.Tree.selected = selected
    return page
end
Achievements.OnChange(function() Page.Refresh(true) end)
NS.Route.OnChange(function() Page.Refresh(true) end)
NS.Rares.OnChange(function() Page.Refresh(true) end)
