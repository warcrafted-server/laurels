local _, NS = ...
-- Piezas comunes a las dos páginas, con los dibujos de la ventana de Legado del propio juego.
NS.Parts = {}
local Parts = NS.Parts
local CATEGORY_ROW = 28

local FOLD = {
    ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["ñ"] = "n",
    ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ü"] = "u", ["Ñ"] = "n",
}
-- Para buscar sin distinguir mayúsculas ni acentos.
function Parts.Fold(text)
    return (tostring(text or ""):gsub("[\195][\128-\191]", FOLD):lower())
end

function Parts.Atlas(texture, name, useSize)
    local known = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name)
    if known then texture:SetAtlas(name, useSize == true) else texture:SetColorTexture(0.16, 0.11, 0.07, 0.9) end
end

function Parts.Tooltip(owner, title, lines)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(title, 1, 0.82, 0, true)
    for _, line in ipairs(lines or {}) do GameTooltip:AddLine(line, 1, 1, 1, true) end
    GameTooltip:AddLine("Addon: Laurels", 0.5, 0.5, 0.5)
    GameTooltip:Show()
end
function Parts.HideTooltip() GameTooltip:Hide() end

function Parts.Bar(parent, height)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetHeight(height or 14)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetStatusBarColor(0.18, 0.55, 0.16)
    bar:SetMinMaxValues(0, 1)
    local back = bar:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(0, 0, 0, 0.55)
    -- El marco va en un cuadro hijo para quedar por encima del relleno.
    local edge = CreateFrame("Frame", nil, bar, "BackdropTemplate")
    edge:SetPoint("TOPLEFT", -3, 3)
    edge:SetPoint("BOTTOMRIGHT", 3, -3)
    edge:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 10 })
    edge:SetBackdropBorderColor(0.6, 0.5, 0.3)
    bar.Label = edge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.Label:SetPoint("LEFT", 8, 0)
    bar.Amount = edge:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.Amount:SetPoint("RIGHT", -8, 0)
    function bar:Fill(have, need, label)
        self:SetMinMaxValues(0, math.max(need, 1))
        self:SetValue(math.min(have, need))
        self.Label:SetText(label or "")
        self.Amount:SetText(Parts.Number(have) .. " / " .. Parts.Number(need))
    end
    return bar
end
function Parts.Number(value)
    return type(BreakUpLargeNumbers) == "function" and BreakUpLargeNumbers(value) or tostring(value)
end

function Parts.Inset(parent)
    return CreateFrame("Frame", nil, parent, "InsetFrameTemplate")
end

-- Lista con barra: `extent(entrada)` da el alto y `init(fila, entrada)` la pinta.
function Parts.List(parent, extent, init)
    local scrollBox = CreateFrame("Frame", nil, parent, "WowScrollBoxList")
    scrollBox:SetPoint("TOPLEFT", 5, -5)
    scrollBox:SetPoint("BOTTOMRIGHT", -20, 5)
    local scrollBar = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
    scrollBar:SetPoint("TOPLEFT", scrollBox, "TOPRIGHT", 5, -3)
    scrollBar:SetPoint("BOTTOMLEFT", scrollBox, "BOTTOMRIGHT", 5, 3)
    scrollBar:SetHideIfUnscrollable(true)
    local view = CreateScrollBoxListLinearView()
    if type(extent) == "number" then view:SetElementExtent(extent)
    else view:SetElementExtentCalculator(function(_, entry) return extent(entry) end) end
    view:SetElementInitializer("Button", init)
    ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)
    local list = { box = scrollBox, bar = scrollBar }
    function list:Set(entries, keep)
        local provider = CreateDataProvider()
        for _, entry in ipairs(entries) do provider:Insert(entry) end
        scrollBox:SetDataProvider(provider, keep and ScrollBoxConstants.RetainScrollPosition or ScrollBoxConstants.DiscardScrollPosition)
    end
    function list:ScrollTo(entry)
        scrollBox:ScrollToElementData(entry, ScrollBoxConstants.AlignBegin)
    end
    return list
end

function Parts.Search(parent, changed)
    local box = CreateFrame("EditBox", nil, parent, "SearchBoxTemplate")
    box:SetSize(190, 22)
    box:SetAutoFocus(false)
    if box.Instructions then box.Instructions:SetText(NS.L.SEARCH) end
    box:HookScript("OnTextChanged", function(self) changed(strtrim(self:GetText() or "")) end)
    -- En combate el teclado vuelve a los hechizos.
    NS.Events:On("PLAYER_REGEN_DISABLED", function() box:ClearFocus() end)
    return box
end

---------------------------------------------------------------- lista de categorías
-- items: { key, name, parent, note }. Una categoría con otras dentro se despliega al elegirla.
function Parts.Categories(parent, select)
    local tree = { items = {}, open = {}, selected = nil }
    local hasChildren = {}
    local list
    local function paint(row, item)
        if not row.Name then
            row.Back = row:CreateTexture(nil, "BACKGROUND")
            row.Back:SetPoint("TOPLEFT", 0, -1)
            row.Back:SetPoint("BOTTOMRIGHT", 0, 1)
            Parts.Atlas(row.Back, "Legacy-Challenge-Cards-Bar")
            row.Name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            row.Name:SetJustifyH("LEFT")
            row.Name:SetWordWrap(false)
            row.Note = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            row.Note:SetPoint("RIGHT", -10, 0)
            row.Name:SetPoint("RIGHT", row.Note, "LEFT", -4, 0)
            row.Glow = row:CreateTexture(nil, "OVERLAY")
            row.Glow:SetPoint("TOPLEFT", 2, -2)
            row.Glow:SetPoint("BOTTOMRIGHT", -2, 2)
            row.Glow:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
            row.Glow:SetBlendMode("ADD")
            row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
            row:SetScript("OnClick", function(self) tree:Click(self.item) end)
            row.Sign = CreateFrame("Button", nil, row)
            row.Sign:SetSize(16, 16)
            row.Sign:SetPoint("LEFT", 7, 0)
            row.Sign:SetScript("OnClick", function(self) tree:Toggle(self:GetParent().item) end)
        end
        row.item = item
        local child = item.parent ~= nil
        local indent = next(hasChildren) and 26 or 12
        row.Name:SetPoint("LEFT", child and indent + 12 or indent, 0)
        row.Sign:SetShown(hasChildren[item.key] == true)
        row.Sign:SetNormalTexture(tree.open[item.key] and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
        row.Name:SetFontObject(child and "GameFontHighlight" or "GameFontNormal")
        row.Name:SetText(item.name)
        row.Note:SetText(item.note or "")
        row.Back:SetAlpha(child and 0.55 or 1)
        row.Glow:SetShown(tree.selected == item.key)
    end
    list = Parts.List(parent, CATEGORY_ROW, paint)
    function tree:Refresh()
        local shown = {}
        for _, item in ipairs(self.items) do
            if not item.parent or self.open[item.parent] then shown[#shown + 1] = item end
        end
        list:Set(shown, true)
    end
    function tree:SetItems(items)
        self.items = items
        hasChildren = {}
        for _, item in ipairs(items) do if item.parent then hasChildren[item.parent] = true end end
        self:Refresh()
    end
    function tree:Reveal(key)
        for _, item in ipairs(self.items) do if item.key == key and item.parent then self.open[item.parent] = true end end
    end
    function tree:Select(key)
        self.selected = key
        self:Reveal(key)
        if key and hasChildren[key] then self.open[key] = true end
        self:Refresh()
    end
    local function click()
        if PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
    end
    function tree:Toggle(item)
        click()
        self.open[item.key] = not self.open[item.key]
        self:Refresh()
    end
    function tree:Click(item)
        -- Lo elegido ya está a la vista: volver a elegirlo desplegaría lo que se acaba de cerrar.
        if self.selected == item.key and hasChildren[item.key] then self:Toggle(item) return end
        click()
        self:Select(item.key)
        select(item.key)
    end
    return tree
end

-- Zona común: cabecera, categorías a la izquierda y contenido a la derecha.
function Parts.Page(select, search)
    local page = CreateFrame("Frame", nil, UIParent)
    page:Hide()
    page.Header = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    page.Header:SetPoint("TOPLEFT", 66, -12)
    page.Search = Parts.Search(page, search)
    page.Search:SetPoint("TOPRIGHT", -10, -9)
    page.Left = Parts.Inset(page)
    page.Left:SetPoint("TOPLEFT", 4, -40)
    page.Left:SetPoint("BOTTOMLEFT", 4, 4)
    page.Left:SetWidth(236)
    page.Right = Parts.Inset(page)
    page.Right:SetPoint("TOPLEFT", page.Left, "TOPRIGHT", 4, 0)
    page.Right:SetPoint("BOTTOMRIGHT", -4, 4)
    page.Empty = page.Right:CreateFontString(nil, "ARTWORK", "GameFontDisable")
    page.Empty:SetPoint("CENTER")
    page.Empty:SetWidth(420)
    page.Empty:Hide()
    page.Tree = Parts.Categories(page.Left, select)
    return page
end
