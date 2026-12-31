local _, NS = ...
NS.Options = {}
local Options = NS.Options
NS.UI = NS.UI or {}
-- Lo próximo, sin fechas; la misma lista va en la ficha de la web.
NS.Coming = {
    es = { "Mazmorras de Forever", "Más idiomas" },
    en = { "Forever dungeons", "More languages" },
}
local category

function Options:About() NS.OpenWeb("Laurels", "laurels") end
function Options:Open()
    if NS.InCombat() then NS.Say(NS.L.OPTIONS_COMBAT) return end
    if category then Settings.OpenToCategory(category:GetID()) end
end
NS.UI.OpenSettings = function() Options:Open() end

local function checkbox(key, label, tip, get, set)
    local setting = Settings.RegisterProxySetting(category, "Laurels_" .. key, "boolean", label, true, get, set)
    Settings.CreateCheckbox(category, setting, tip)
end
local function build()
    if category or not (Settings and Settings.RegisterVerticalLayoutCategory) then return end
    local L, layout = NS.L
    category, layout = Settings.RegisterVerticalLayoutCategory("Laurels")
    layout:AddInitializer(CreateSettingsButtonInitializer(L.ABOUT, L.ABOUT_BUTTON, function() Options:About() end, L.ABOUT_TIP, true))
    checkbox("alerts", L.ALERTS, L.ALERTS_TIP, function() return NS.Settings:Get("alerts.show") end, function(value) NS.Settings:Set("alerts.show", value) end)
    checkbox("steps", L.STEPS_ALERT, L.STEPS_ALERT_TIP, function() return NS.Settings:Get("alerts.steps") end, function(value) NS.Settings:Set("alerts.steps", value) end)
    checkbox("nearby", L.NEARBY_ALERT, L.NEARBY_ALERT_TIP, function() return NS.Settings:Get("alerts.nearby") end, function(value) NS.Settings:Set("alerts.nearby", value) end)
    checkbox("places", L.PLACES_ALERT, L.PLACES_ALERT_TIP, function() return NS.Settings:Get("alerts.places") end, function(value) NS.Settings:Set("alerts.places", value) end)
    checkbox("tooltip", L.TOOLTIPS, L.TOOLTIPS_TIP, function() return NS.Settings:Get("tooltip.show") end, function(value) NS.Settings:Set("tooltip.show", value) end)
    checkbox("minimap", L.MINIMAP, L.MINIMAP_TIP, NS.MinimapShown, NS.SetMinimapShown)
    local label, tip = NS.Updates.Option()
    checkbox("updates", label, tip, NS.Updates.IsEnabled, NS.Updates.SetEnabled)
    local diary = NS.Campfire.Texts()
    layout:AddInitializer(CreateSettingsButtonInitializer(diary.openRow, diary.openButton, function() NS.CampfireDo.Open(1) end, diary.openTip, true))
    for _, option in ipairs(NS.Campfire.Options()) do checkbox(option[1], option[2], option[3], option[4], option[5]) end
    Settings.RegisterAddOnCategory(category)
end
NS.Events:On("PLAYER_LOGIN", build)
