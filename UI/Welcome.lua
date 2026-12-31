local _, NS = ...
-- La primera vez, una por cuenta: dónde están los logros y la clasificación de la web.
NS.Welcome = {}
local Welcome = NS.Welcome
local Parts = NS.Parts
local WIDTH, HEIGHT = 470, 400
local frame

local function text(parent, font, width)
    local line = parent:CreateFontString(nil, "OVERLAY", font)
    line:SetWidth(width)
    line:SetJustifyV("TOP")
    return line
end

-- El dibujo: el botón de Legado de la barra del juego y, al lado, su ventana en pequeño con nuestras dos pestañas.
local function picture(parent)
    local L = NS.L
    local box = Parts.Inset(parent)
    box:SetPoint("TOPLEFT", 14, -66)
    box:SetPoint("TOPRIGHT", -14, -66)
    box:SetHeight(150)

    local button = box:CreateTexture(nil, "ARTWORK")
    button:SetSize(38, 49)
    button:SetPoint("LEFT", 34, 10)
    Parts.Atlas(button, "UI-HUD-MicroMenu-Legacy-Up")
    local name = text(box, "GameFontHighlightSmall", 96)
    name:SetPoint("TOP", button, "BOTTOM", 0, -6)
    name:SetText(L.WELCOME_LEGACY)

    local arrow = box:CreateTexture(nil, "ARTWORK")
    arrow:SetSize(36, 36)
    arrow:SetPoint("LEFT", button, "RIGHT", 20, 0)
    Parts.Atlas(arrow, "NPE_ArrowRight")

    local book = CreateFrame("Frame", nil, box, "BackdropTemplate")
    book:SetSize(150, 104)
    book:SetPoint("LEFT", arrow, "RIGHT", 14, -2)
    book:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 })
    book:SetBackdropBorderColor(0.75, 0.6, 0.35)
    local leaf = book:CreateTexture(nil, "BACKGROUND")
    leaf:SetPoint("TOPLEFT", 3, -3)
    leaf:SetPoint("BOTTOMRIGHT", -3, 3)
    Parts.Atlas(leaf, "Legacy-Challenge-BG")

    local above
    for _, key in ipairs({ "statistics", "achievements" }) do
        local icon = box:CreateTexture(nil, "ARTWORK")
        icon:SetSize(26, 26)
        if above then icon:SetPoint("BOTTOM", above, "TOP", 0, 7) else icon:SetPoint("BOTTOMLEFT", book, "BOTTOMRIGHT", 3, 8) end
        icon:SetTexture(NS.Host.Icon(key))
        local label = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        label:SetPoint("LEFT", icon, "RIGHT", 6, 0)
        label:SetText(L[key:upper()])
        above = icon
    end
end

local function build()
    local L = NS.L
    frame = CreateFrame("Frame", "LaurelsWelcome", UIParent, "PortraitFrameTemplate")
    frame:Hide()
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER", 0, 60)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetPortraitToAsset(NS.Host.Icon("achievements"))
    frame:SetTitle("Laurels")
    tinsert(UISpecialFrames, "LaurelsWelcome")

    local head = text(frame, "GameFontNormalLarge", WIDTH - 100)
    head:SetPoint("TOP", 20, -36)
    head:SetText(L.WELCOME_TITLE)
    picture(frame)
    local where = text(frame, "GameFontHighlight", WIDTH - 50)
    where:SetPoint("TOP", 0, -226)
    where:SetText(L.WELCOME_WHERE)
    local rank = text(frame, "GameFontNormal", WIDTH - 50)
    rank:SetPoint("TOP", where, "BOTTOM", 0, -16)
    rank:SetText(L.WELCOME_RANK)
    local how = text(frame, "GameFontHighlight", WIDTH - 50)
    how:SetPoint("TOP", rank, "BOTTOM", 0, -4)
    how:SetText(L.WELCOME_HOW)

    local function button(label, anchor, x, click)
        local made = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
        made:SetSize(190, 26)
        made:SetPoint(anchor, frame, "BOTTOM", x, 18)
        made:SetText(label)
        made:SetScript("OnClick", function() frame:Hide() click() end)
        return made
    end
    frame.See = button(L.WELCOME_SEE, "BOTTOMRIGHT", -6, function() NS.Host.Open("achievements") end)
    frame.Join = button(L.WELCOME_JOIN, "BOTTOMLEFT", 6, function() NS.CampfireDo.Open(3) end)
end

function Welcome.Frame()
    if not frame then build() end
    return frame
end
-- Espera a tener hecho el primer repaso de logros y a un momento tranquilo.
function Welcome.Try()
    if LaurelsDB.welcomed or not LaurelsCharDB.settled or NS.InCombat() or IsInInstance() then return end
    LaurelsDB.welcomed = true
    Welcome.Frame():Show()
end

local function later() C_Timer.After(2, Welcome.Try) end
NS.Achievements.OnChange(later)
NS.Events:On("PLAYER_REGEN_ENABLED", later)
NS.Events:On("PLAYER_ENTERING_WORLD", later)
