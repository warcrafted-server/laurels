local ADDON, NS = ...
-- Dónde se ven las dos páginas: como pestañas de la ventana de Legado y en una ventana propia. Son las mismas páginas, que
-- pasan de una a otra; la propia hace falta porque Legado no se abre hasta tener algún nivel de Legado.
NS.Host = {}
local Host = NS.Host
NS.UI = NS.UI or {}

local ORDER = { "achievements", "statistics" }
local PAGES = {
    achievements = { page = function() return NS.AchievementsPage.Get() end, icon = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Icon", label = "ACHIEVEMENTS" },
    statistics = { page = function() return NS.StatisticsPage.Get() end, icon = "Interface\\Icons\\INV_Misc_Book_09", label = "STATISTICS" },
}
local window, legacyTabs
function Host.Icon(key) return PAGES[key].icon end
local active = "achievements"
local shownIn

local function hidePages()
    for _, key in ipairs(ORDER) do
        local page = PAGES[key].built
        if page then page:Hide() end
    end
end
local function check(tabs, key)
    for _, tab in ipairs(tabs or {}) do tab:SetChecked(tab.key == key) end
end
local legacyTitle
local function titleOf(frame)
    local text = type(frame.GetTitleText) == "function" and frame:GetTitleText() or frame.TitleContainer and frame.TitleContainer.TitleText
    return type(text) == "table" and text:GetText() or nil
end
local function place(owner, key)
    hidePages()
    active, shownIn = key, owner
    PAGES[key].built = PAGES[key].page()
    local page = PAGES[key].built
    page:SetParent(owner)
    page:ClearAllPoints()
    page:SetPoint("TOPLEFT", 4, -22)
    page:SetPoint("BOTTOMRIGHT", -4, 4)
    page:SetFrameLevel(owner:GetFrameLevel() + 20)
    page:Show()
    owner:SetTitle(page.title)
end

local function buildTab(owner, key, click)
    local tab = CreateFrame("Frame", nil, owner, "LargeSideTabButtonTemplate")
    tab.key = key
    tab.tooltipText = NS.L[PAGES[key].label]
    tab.Icon:SetTexture(PAGES[key].icon)
    if tab.SetFillToInterior then tab:SetFillToInterior(true) end
    tab.GetTooltipTextSetupFunction = function()
        return function(tooltip)
            tooltip:AddLine(tab.tooltipText, 1, 1, 1)
            tooltip:AddLine("Addon: Laurels", 0.5, 0.5, 0.5)
            return true
        end
    end
    tab:SetCustomOnMouseUpHandler(function(_, button, inside) if button == "LeftButton" and inside then click(key) end end)
    return tab
end

---------------------------------------------------------------- ventana de Legado
local function legacyOff()
    if shownIn == LegacySystemFrame then
        -- Al ir a otra página de Legado, Blizzard ya ha puesto su título: solo se quita el nuestro.
        local ours = PAGES[active].built
        if legacyTitle and ours and titleOf(LegacySystemFrame) == ours.title then LegacySystemFrame:SetTitle(legacyTitle) end
        hidePages()
        shownIn = nil
    end
    check(legacyTabs, nil)
end
local function legacyOn(key)
    if window then window:Hide() end
    for _, page in ipairs(LegacySystemFrame.Pages or {}) do page:Hide() end
    for _, tab in ipairs(LegacySystemFrame.Tabs or {}) do tab:SetChecked(false) end
    if shownIn ~= LegacySystemFrame then legacyTitle = titleOf(LegacySystemFrame) end
    place(LegacySystemFrame, key)
    check(legacyTabs, key)
end
-- Devuelve a Legado la página que tenía.
local function legacyBack()
    legacyOff()
    local page = LegacySystemFrame.currentPage or 1
    for index, frame in ipairs(LegacySystemFrame.Pages or {}) do frame:SetShown(index == page) end
    for _, tab in ipairs(LegacySystemFrame.Tabs or {}) do tab:SetChecked(tab:GetID() == page) end
end
local function attach()
    if legacyTabs or not LegacySystemFrame or type(LegacySystemFrame.SelectPage) ~= "function" then return end
    if not (LegacySystemFrame.Tabs and LegacySystemFrame.Tabs[1]) then return end
    legacyTabs = {}
    -- Abajo del todo, a la misma distancia del borde que la primera de Blizzard arriba: así caben las que añadan.
    for index = #ORDER, 1, -1 do
        local tab = buildTab(LegacySystemFrame, ORDER[index], legacyOn)
        if index == #ORDER then tab:SetPoint("BOTTOMLEFT", LegacySystemFrame, "BOTTOMRIGHT", 0, 60)
        else tab:SetPoint("BOTTOMLEFT", legacyTabs[index + 1], "TOPLEFT", 0, 2) end
        legacyTabs[index] = tab
    end
    hooksecurefunc(LegacySystemFrame, "SelectPage", legacyOff)
    LegacySystemFrame:HookScript("OnHide", function() if shownIn == LegacySystemFrame then legacyBack() end end)
end

---------------------------------------------------------------- ventana propia
local function savePosition(self)
    self:StopMovingOrSizing()
    local point, _, relative, x, y = self:GetPoint()
    LaurelsDB.window = { point = point, relative = relative, x = x, y = y }
end
local function restore()
    if not window then return end
    local saved = LaurelsDB.window
    window:ClearAllPoints()
    if type(saved) == "table" and saved.point then window:SetPoint(saved.point, UIParent, saved.relative, saved.x, saved.y)
    else window:SetPoint("CENTER", 0, 20) end
end
local function build()
    window = CreateFrame("Frame", "LaurelsFrame", UIParent, "PortraitFrameTemplate")
    window:Hide()
    window:SetSize(920, 575)
    window:SetFrameStrata("HIGH")
    window:SetToplevel(true)
    window:SetClampedToScreen(true)
    window:EnableMouse(true)
    window:SetMovable(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", savePosition)
    window:SetPortraitToAsset("Interface\\AddOns\\" .. ADDON .. "\\Media\\Icon")
    tinsert(UISpecialFrames, "LaurelsFrame")
    window.tabs = {}
    for index, key in ipairs(ORDER) do
        local tab = buildTab(window, key, function(chosen) Host.Open(chosen) end)
        if index == 1 then tab:SetPoint("TOPLEFT", window, "TOPRIGHT", 0, -60)
        else tab:SetPoint("TOPLEFT", window.tabs[index - 1], "BOTTOMLEFT", 0, -2) end
        window.tabs[index] = tab
    end
    window:SetScript("OnShow", function() if PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN) end end)
    window:SetScript("OnHide", function()
        if PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.IG_CHARACTER_INFO_CLOSE) end
        if shownIn == window then
            hidePages()
            shownIn = nil
        end
    end)
    restore()
end

-- Abre una página donde ya se estén viendo; si no se ven, en la ventana propia.
function Host.Open(key)
    key = key or active
    if legacyTabs and shownIn == LegacySystemFrame and LegacySystemFrame:IsShown() then return legacyOn(key) end
    if not window then build() end
    if legacyTabs and shownIn == LegacySystemFrame then legacyBack() end
    window:Show()
    place(window, key)
    check(window.tabs, key)
end
function Host.Close() if window then window:Hide() end end
function Host.IsShown() return window ~= nil and window:IsShown() end
function NS.UI.Toggle()
    if Host.IsShown() then return Host.Close() end
    if legacyTabs and shownIn == LegacySystemFrame then legacyBack() end
    Host.Open(active)
end

NS.ResetHooks = NS.ResetHooks or {}
NS.ResetHooks[#NS.ResetHooks + 1] = function()
    LaurelsDB.window = nil
    restore()
end
NS.Events:On("ADDON_LOADED", function(_, name) if name == "Blizzard_LegacySystem" then attach() end end)
NS.Events:On("PLAYER_LOGIN", attach)
