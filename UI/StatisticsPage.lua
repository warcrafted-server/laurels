local _, NS = ...
NS.StatisticsPage = {}
local Page = NS.StatisticsPage
local Parts, Statistics = NS.Parts, NS.Statistics
local ROW = 24
local page, list, selected
local words = ""

function Page.Entries()
    local result = {}
    for _, category in ipairs(words ~= "" and Statistics.Search(words) or Statistics.Categories()) do
        if #category.rows > 0 and (words ~= "" or category.id == selected or category.parent == selected) then
            if words ~= "" or category.id ~= selected then result[#result + 1] = { header = category.name } end
            for index, row in ipairs(category.rows) do result[#result + 1] = { id = row.id, name = row.name, odd = index % 2 == 1 } end
        end
    end
    return result
end

local function paint(row, item)
    if not row.Name then
        row.Back = row:CreateTexture(nil, "BACKGROUND")
        row.Back:SetAllPoints()
        row.Name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        row.Name:SetPoint("LEFT", 12, 0)
        row.Name:SetPoint("RIGHT", -190, 0)
        row.Name:SetJustifyH("LEFT")
        row.Name:SetWordWrap(false)
        row.Value = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        row.Value:SetPoint("RIGHT", -12, 0)
        row.Value:SetJustifyH("RIGHT")
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row:SetScript("OnEnter", function(self)
            if self.Name:IsTruncated() then Parts.Tooltip(self, self.Name:GetText()) end
        end)
        row:SetScript("OnLeave", Parts.HideTooltip)
    end
    row.Name:SetFontObject(item.header and "GameFontNormal" or "GameFontHighlight")
    row.Name:SetText(item.header or item.name)
    local value = item.id and Statistics.Value(item.id) or ""
    row.Value:SetText(value)
    if value == "--" then row.Value:SetTextColor(0.5, 0.5, 0.5) else row.Value:SetTextColor(1, 1, 1) end
    if item.header then row.Back:SetColorTexture(0.35, 0.22, 0.08, 0.6)
    else row.Back:SetColorTexture(1, 1, 1, item.odd and 0.05 or 0) end
end

function Page.Refresh(keep)
    if not page or not page:IsVisible() then return end
    if NS.Read.ready then NS.Read.Begin() end
    local items = {}
    for _, category in ipairs(Statistics.Categories()) do
        items[#items + 1] = { key = category.id, name = category.name, parent = category.parent }
        selected = selected or category.id
    end
    page.Tree.selected = words == "" and selected or nil
    page.Tree:SetItems(items)
    local entries = Page.Entries()
    list:Set(entries, keep)
    page.Empty:SetShown(#entries == 0)
    page.Empty:SetText(words ~= "" and NS.L.SEARCH_NONE or NS.L.STATS_NONE)
end
function Page.Select(key)
    selected = key
    if words ~= "" then
        words = ""
        page.Search:SetText("")
    end
    page.Tree.selected = key
    page.Tree:Reveal(key)
    Page.Refresh()
end
function Page.Search(text)
    if text == words then return end
    words = text
    Page.Refresh()
end
function Page.Get()
    if page then return page end
    page = Parts.Page(Page.Select, Page.Search)
    page.title = NS.L.STATISTICS
    page.Header:SetText(NS.L.STATISTICS)
    list = Parts.List(page.Right, ROW, paint)
    page:SetScript("OnShow", function() Page.Refresh() end)
    return page
end
NS.Events:OnThrottled("CRITERIA_UPDATE", function() Page.Refresh(true) end, 2)
