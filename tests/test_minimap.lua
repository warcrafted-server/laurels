local mock = dofile("tests/wowmock.lua")
mock.setupMinimap()
local NS = mock.loadAddon("LaurelsDev")
assert(NS.Settings:Get("general.minimap") == true)
mock.event("ADDON_LOADED", "LaurelsDev")
mock.event("PLAYER_LOGIN")
local button
for _, frame in ipairs(mock.frames) do
    if frame.parent == Minimap then button = frame end
end
assert(button and button.shown)
assert(button.point[4] < 0 and button.point[5] < 0)
assert(button.name == "LaurelsMinimapButton")
local hasIcon = false
for _, frame in ipairs(mock.frames) do
    if frame.texture == "Interface\\AddOns\\LaurelsDev\\Media\\MinimapIcon" then hasIcon = true end
end
assert(hasIcon)
assert(LaurelsDB.minimap.angle == 220)

button:RunScript("OnClick", "LeftButton")
assert(NS.Host.IsShown())
button:RunScript("OnClick", "LeftButton")
assert(not NS.Host.IsShown())
button:RunScript("OnClick", "RightButton")
assert(mock.lastMenu.entries[1].text == "Laurels" and #mock.lastMenu.entries == 6)
local toggled, opened = 0, 0
NS.UI.Toggle = function() toggled = toggled + 1 end
NS.Menu.Open = function() opened = opened + 1 end
button:RunScript("OnClick", "LeftButton")
button:RunScript("OnClick", "RightButton")
assert(toggled == 1 and opened == 1)

button:RunScript("OnEnter")
assert(GameTooltip.shown and GameTooltip.lines[1] == "Laurels")
assert(#GameTooltip.lines == 4 and GameTooltip.lines[2] == "Version 0.2.0")

button:RunScript("OnDragStart")
mock.cursorX, mock.cursorY = 100, 200
button:RunScript("OnUpdate")
assert(math.abs(LaurelsDB.minimap.angle - 90) < 0.01)
button:RunScript("OnDragStop")
assert(button.point[4] > 0)
SlashCmdList.LAURELS("reset")
assert(LaurelsDB.minimap.angle == 220)
SlashCmdList.LAURELS("minimap")
assert(NS.Settings:Get("general.minimap") == false and not button.shown)
SlashCmdList.LAURELS("minimap")
assert(NS.Settings:Get("general.minimap") == true and button.shown)
Laurels_OnCompartmentClick()
assert(toggled == 2)

-- En combate la ventana también se abre: no toca nada protegido.
InCombatLockdown = function() return true end
button:RunScript("OnEnter")
assert(GameTooltip.shown)
button:RunScript("OnClick", "LeftButton")
assert(toggled == 3)
Laurels_OnCompartmentClick()
assert(toggled == 4)
InCombatLockdown = function() return false end

-- Sin minimapa el módulo sigue activo y no falla.
local noMapMock = dofile("tests/wowmock.lua")
local noMapNS = noMapMock.loadAddon("Laurels")
noMapMock.event("PLAYER_LOGIN")
assert(noMapNS.Modules:Status().minimap.state == "enabled")
