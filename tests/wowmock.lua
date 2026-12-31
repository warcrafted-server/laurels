local mock = { frames = {}, now = 123 }
Enum = { TooltipDataType = { Unit = 1, Item = 0, Object = 2 } }
TooltipDataProcessor = { callbacks = {}, registrations = 0 }
function TooltipDataProcessor.AddTooltipPostCall(kind, fn)
    TooltipDataProcessor.registrations = TooltipDataProcessor.registrations + 1
    local before = TooltipDataProcessor.callbacks[kind]
    TooltipDataProcessor.callbacks[kind] = before and function(...) before(...) fn(...) end or fn
end
function IsShiftKeyDown() return mock.shiftDown == true end
mock.hooks = {}
function hooksecurefunc(name, fn, hooked)
    if type(name) == "table" then
        local object, method, original = name, fn, name[fn]
        assert(type(original) == "function", "hooksecurefunc: no existe " .. tostring(method))
        object[method] = function(...)
            local results = { original(...) }
            hooked(...)
            return unpack(results)
        end
        return
    end
    mock.hooks[name] = mock.hooks[name] or {}
    mock.hooks[name][#mock.hooks[name] + 1] = fn
end
mock.prints = {}
function print(message) mock.prints[#mock.prints + 1] = tostring(message) end
function CreateFrame(frameType, name, parent, template)
    if template and mock.frameTemplatesUnavailable then error("unknown template: " .. template) end
    local frame = { events = {}, scripts = {}, parent = parent, name = name, type = frameType, template = template, shown = true }
    function frame:SetScript(name, fn) self.script = fn end
    function frame:RegisterEvent(name) self.events[name] = true end
    function frame:UnregisterEvent(name) self.events[name] = nil end
    function frame:SetSize(width, height) self.width, self.height = width, height end
    function frame:SetWidth(width) self.width = width end
    function frame:SetHeight(height) self.height = height end
    function frame:GetHeight() return self.height or 0 end
    function frame:SetScale(value) self.scale = value end
    function frame:SetResizable(value) self.resizable = value end
    function frame:SetClampedToScreen(value) self.clamped = value end
    function frame:SetMovable(value) self.movable = value end
    function frame:SetMouseClickEnabled(value) self.mouseClicks = value end
    function frame:EnableMouse(value) self.mouseEnabled = value end
    function frame:StartMoving() self.moving = true end
    function frame:StopMovingOrSizing() self.moving = false end
    function frame:ClearFocus() self.focused = false end
    function frame:CreateAnimationGroup()
        local group = { plays = 0 }
        function group:CreateAnimation() return { SetFromAlpha = function() end, SetToAlpha = function() end, SetDuration = function() end } end
        function group:SetToFinalAlpha() end
        function group:SetLooping(value) self.looping = value end
        function group:Play() self.plays = self.plays + 1 end
        function group:Stop() end
        return group
    end
    function frame:SetText(value) self.text = value end
    function frame:GetText() return self.text end
    function frame:SetChecked(value) self.checked = value end
    function frame:GetChecked() return self.checked end
    function frame:SetMinMaxValues(min, max) self.minimum, self.maximum = min, max end
    function frame:SetValue(value) self.value = value end
    function frame:SetStatusBarColor(...) self.color = { ... } end
    function frame:SetFormattedText(format, ...) self.text = string.format(format, ...) end
    function frame:SetStatusBarTexture(value) self.statusTexture = value end
    function frame:SetColorTexture(...) self.color = { ... } end
    function frame:SetVertexColor(...) self.color = { ... } end
    function frame:SetTextColor(...) self.textColor = { ... } end
    function frame:SetFontObject(value) self.font = value end
    function frame:SetJustifyH(value) self.justifyH = value end
    function frame:SetJustifyV(value) self.justifyV = value end
    function frame:SetSpacing(value) self.spacing = value end
    function frame:SetWordWrap(value) self.wrap = value end
    function frame:SetAllPoints(value) self.allPoints = value end
    function frame:SetBackdrop(value) self.backdrop = value end
    function frame:SetBackdropColor(...) self.backdropColor = { ... } end
    function frame:SetBackdropBorderColor(...) self.backdropBorder = { ... } end
    function frame:SetNormalTexture(value) self.normalTexture = value end
    function frame:SetHighlightTexture(value) self.highlightTexture = value end
    function frame:SetPushedTexture(value) self.pushedTexture = value end
    function frame:GetPoint() return unpack(self.point or {}) end
    function frame:IsMouseOver() return true end
    function frame:IsShown() return self.shown == true end
    function frame:RegisterForClicks(...) self.clicks = { ... } end
    function frame:SetParent(value) self.parent = value end
    function frame:SetAlpha(value) self.alpha = value end
    function frame:SetTexCoord(...) self.texCoord = { ... } end
    function frame:SetDrawLayer(value) self.drawLayer = value end
    function frame:SetEnabled(value) self.enabled = value end
    function frame:SetMotionScriptsWhileDisabled() end
    function frame:SetFrameStrata(value) self.strata = value end
    function frame:SetFrameLevel(value) self.level = value end
    function frame:GetFrameLevel() return self.level or 1 end
    function frame:SetID(value) self.id = value end
    function frame:SetScrollChild(value) self.scrollChild = value end
    function frame:EnableMouseWheel(value) self.mouseWheel = value end
    function frame:GetVerticalScrollRange() return self.scrollRange or 0 end
    function frame:GetVerticalScroll() return self.scroll or 0 end
    function frame:SetVerticalScroll(value) self.scroll = value end
    function frame:HookScript(name, fn)
        local previous = self.scripts[name]
        self:SetScript(name, function(...)
            if previous then previous(...) end
            fn(...)
        end)
    end
    function frame:RegisterForClicks(...) self.clicks = { ... } end
    function frame:RegisterForDrag(...) self.dragButtons = { ... } end
    function frame:CreateTexture(_, layer) local texture = CreateFrame("Texture", nil, self); texture.layer = layer; return texture end
    function frame:CreateFontString(_, layer, font) assert(font == nil or type(font) == "string", "CreateFontString: la plantilla debe ser una cadena"); local text = CreateFrame("FontString", nil, self); text.layer, text.font = layer, font; return text end
    function frame:SetTexture(value) self.texture = value end
    function frame:SetPoint(...) self.point = { ... } end
    function frame:ClearAllPoints() self.point = nil end
    function frame:SetBlendMode(value) self.blend = value end
    function frame:Show() local changed = not self.shown; self.shown = true; if changed then self:RunScript("OnShow") end end
    function frame:Hide() local changed = self.shown; self.shown = false; if changed then self:RunScript("OnHide") end end
    function frame:GetWidth() return self.width or 150 end
    function frame:GetCenter() return self.centerX or 0, self.centerY or 0 end
    function frame:GetEffectiveScale() return 1 end
    function frame:RunScript(name, ...)
        if self.scripts[name] then
            self.scripts[name](self, ...)
        end
    end
    local setScript = frame.SetScript
    function frame:SetScript(name, fn)
        self.scripts[name] = fn
        setScript(self, name, fn)
    end
    function frame:UnregisterAllEvents() self.events = {} end
    function frame:SetAtlas(value) self.atlas = value end
    function frame:SetDesaturated(value) self.desaturated = value end
    function frame:SetShown(value) if value then self:Show() else self:Hide() end end
    function frame:SetToplevel(value) self.toplevel = value end
    function frame:SetAutoFocus(value) self.autoFocus = value end
    function frame:SetFocus() self.focused = true end
    function frame:SetCursorPosition(value) self.cursor = value end
    function frame:IsTruncated() return self.truncated == true end
    function frame:GetParent() return self.parent end
    function frame:GetID() return self.id or 0 end
    function frame:Click(button) self:RunScript("OnClick", button or "LeftButton") end
    function frame:IsVisible()
        local current = self
        while current do
            if not current.shown then return false end
            current = current.parent
        end
        return true
    end
    if template == "LargeSideTabButtonTemplate" then
        frame.Icon = frame:CreateTexture(nil, "ARTWORK")
        function frame:SetCustomOnMouseUpHandler(fn) self.mouseUp = fn end
    elseif template == "SearchBoxTemplate" then
        frame.Instructions = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        function frame:SetText(value) self.text = value self:RunScript("OnTextChanged", false) end
    elseif template == "WowStyle1DropdownTemplate" then
        function frame:SetupMenu(fn) self.generator = fn self:GenerateMenu() end
        function frame:GenerateMenu() self.menu = mock.menu(self, self.generator) end
    elseif template == "MinimalScrollBar" then
        function frame:SetHideIfUnscrollable(value) self.hideIfUnscrollable = value end
    elseif template == "WowScrollBoxList" then
        -- Pinta de verdad las primeras filas, reutilizando los cuadros como hace el juego.
        frame.rows = {}
        function frame:SetDataProvider(provider, keep)
            self.provider, self.keep = provider, keep
            for index, entry in ipairs(provider.items) do
                if self.view.calculator then assert(self.view.calculator(index, entry) > 0, "fila sin alto") end
                if index <= 40 then
                    local row = self.rows[index] or CreateFrame(self.view.kind, nil, self)
                    self.rows[index] = row
                    row:Show()
                    self.view.init(row, entry)
                end
            end
            for index = #provider.items + 1, #self.rows do self.rows[index]:Hide() end
        end
        function frame:ScrollToElementData(entry) self.scrolledTo = entry end
    end
    if template == "ButtonFrameTemplate" or template == "PortraitFrameTemplate" then
        function frame:SetTitle(value) self.titleValue = value end
        function frame:SetPortraitToAsset(value) self.portraitAsset = value end
        frame.CloseButton = CreateFrame("Button", nil, frame)
        frame.TitleContainer = CreateFrame("Frame", nil, frame)
        frame.CloseButton.level, frame.TitleContainer.level = 510, 510
        frame.Inset = CreateFrame("Frame", nil, frame)
    end
    mock.frames[#mock.frames + 1] = frame
    if name then _G[name] = frame end
    return frame
end
UIParent = CreateFrame("Frame", "UIParent")
UISpecialFrames = {}
tinsert = table.insert
function strtrim(text) return (text:gsub("^%s+", ""):gsub("%s+$", "")) end
function strsplit(separator, text)
    local parts = {}
    for part in (text .. separator):gmatch("(.-)" .. separator:gsub("%p", "%%%0")) do parts[#parts + 1] = part end
    return unpack(parts)
end
date = os.date
C_Texture = { GetAtlasInfo = function() return { width = 1, height = 1 } end }
ScrollBoxConstants = { RetainScrollPosition = true, DiscardScrollPosition = false, AlignBegin = 0 }
ScrollUtil = { InitScrollBoxListWithScrollBar = function(box, _, view) box.view = view end }
function CreateScrollBoxListLinearView()
    local view = {}
    function view:SetElementExtent(value) self.extent = value end
    function view:SetElementExtentCalculator(fn) self.calculator = fn end
    function view:SetElementInitializer(kind, fn) self.kind, self.init = kind, fn end
    return view
end
function CreateDataProvider()
    local provider = { items = {} }
    function provider:Insert(entry) self.items[#self.items + 1] = entry end
    return provider
end
function mock.menu(owner, generator)
    local root = { entries = {} }
    local function add(kind) return function(self, text, a, b, c) self.entries[#self.entries + 1] = { kind = kind, text = text, a = a, b = b, c = c } return self.entries[#self.entries] end end
    root.CreateTitle, root.CreateButton, root.CreateDivider = add("title"), add("button"), add("divider")
    root.CreateRadio, root.CreateCheckbox = add("radio"), add("checkbox")
    generator(owner, root)
    return root
end
C_Map = { GetBestMapForUnit = function() return nil end }
function IsResting() return false end
IsInInstance = IsInInstance or function() return false, "none" end
MenuUtil = { CreateContextMenu = function(owner, generator) mock.lastMenu = mock.menu(owner, generator) end }
mock.options = { boxes = {}, buttons = {} }
Settings = {
    RegisterVerticalLayoutCategory = function(name)
        return { GetID = function() return name end }, { AddInitializer = function(_, value) table.insert(mock.options.buttons, value) end }
    end,
    RegisterProxySetting = function(_, variable, _, label, default, get, set)
        assert(type(label) == "string" and type(get) == "function" and type(set) == "function", variable)
        return { variable = variable, label = label, default = default, get = get, set = set }
    end,
    CreateCheckbox = function(_, setting, tip) assert(type(tip) == "string") mock.options.boxes[setting.variable] = setting end,
    RegisterAddOnCategory = function(category) mock.options.category = category end,
    OpenToCategory = function(id) mock.options.opened = id end,
}
function CreateSettingsButtonInitializer(name, text, click, tip) return { name = name, text = text, click = click, tip = tip } end
PlayerFrame = CreateFrame("Frame", "PlayerFrame")
MainMenuBarBackpackButton = CreateFrame("Button", "MainMenuBarBackpackButton")
CharacterBag1Slot = CreateFrame("Button", "CharacterBag1Slot")
C_Spell = { GetSpellName = function() return nil end, GetSpellTexture = function() return nil end }
C_Container = {
    GetContainerNumFreeSlots = function() return 0, 0 end,
    GetContainerNumSlots = function() return 0 end,
}
function GetCoinTextureString(value) return tostring(value) end
Minimap = nil
GameTooltip = {
    lines = {},
    SetOwner = function(self, owner) self.owner = owner end,
    AddLine = function(self, line) self.lines[#self.lines + 1] = line end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
}
function GetCursorPosition() return mock.cursorX or 0, mock.cursorY or 0 end
function mock.setupMinimap()
    Minimap = CreateFrame("Frame")
    Minimap.width = 150
    Minimap.height = 150
    Minimap.centerX = 100
    Minimap.centerY = 100
    return Minimap
end
DEFAULT_CHAT_FRAME = { messages = {} }
function DEFAULT_CHAT_FRAME:AddMessage(message) self.messages[#self.messages + 1] = message end
function ChatEdit_GetActiveWindow() return nil end
SlashCmdList = {}
function time() return mock.clock or 123 end
function GetLocale() return "enUS" end
function GetBuildInfo() return "1.0", "build-1", "today", 16001 end
function GetAddOnMetadata(_, key) if key == "Version" then return "0.8.0" elseif key == "Author" then return "WarCrafted" end end
function IsAddOnLoaded() return false end
C_AddOns = { IsAddOnLoaded = function() return false end }
C_QuestLog = {}
C_Timer = { queue = {} }
function C_Timer.After(seconds, fn) C_Timer.queue[#C_Timer.queue + 1] = { seconds = seconds, fn = fn, at = mock.now + seconds } end
mock.tickers = {}
function C_Timer.NewTicker(seconds, fn)
    local ticker = { every = seconds, fn = fn, at = mock.now + seconds }
    function ticker:Cancel() self.cancelled = true end
    mock.tickers[#mock.tickers + 1] = ticker
    return ticker
end
SLASH_OTHER1 = "/laurels"
function UnitExists() return false end
function UnitCanAttack() return false end
function UnitName() return nil end
function UnitDetailedThreatSituation() end
function PlaySound() end
SOUNDKIT = { RAID_WARNING = 566 }
function UnitClass() return "Mage", "MAGE" end
LOCALIZED_CLASS_NAMES_MALE = { MAGE = "Mage" }
function UnitLevel() return 10 end
function UnitFactionGroup() return "Alliance" end
function InCombatLockdown() return false end
function GetTime() return mock.now end
-- Funciones del cliente que solo necesita una prueba; `mock.clean` las quita al acabar.
local lent = {}
function mock.client(values)
    for name, value in pairs(values) do
        if lent[name] == nil then lent[name] = { _G[name] } end
        _G[name] = value
    end
end
function mock.clean()
    for name, before in pairs(lent) do _G[name] = before[1] end
    lent = {}
end
function mock.loadAddon(name)
    local NS = {}
    local files = {}
    for line in io.lines("Laurels.toc") do if line:match("%.lua$") then files[#files + 1] = line end end
    for _, path in ipairs(files) do assert(loadfile(path))(name, NS) end
    return NS
end
function mock.event(event, ...) for _, frame in ipairs(mock.frames) do if frame.events[event] then (frame.scripts.OnEvent or frame.script)(frame, event, ...) end end end
function mock.flushTimers()
    while #C_Timer.queue > 0 do
        local timer = table.remove(C_Timer.queue, 1)
        timer.fn()
    end
end
-- Deja pasar el tiempo: ejecuta en orden lo que venza por el camino.
function mock.pass(seconds)
    local finish = mock.now + seconds
    while true do
        local best, from, index
        for i, timer in ipairs(C_Timer.queue) do if timer.at <= finish and (not best or timer.at < best.at) then best, from, index = timer, C_Timer.queue, i end end
        for i = #mock.tickers, 1, -1 do
            local ticker = mock.tickers[i]
            if ticker.cancelled then table.remove(mock.tickers, i)
            elseif ticker.at <= finish and (not best or ticker.at < best.at) then best, from = ticker, nil end
        end
        if not best then break end
        mock.now = math.max(mock.now, best.at)
        if from then table.remove(from, index) else best.at = best.at + best.every end
        best.fn(best)
    end
    mock.now = finish
end
return mock
