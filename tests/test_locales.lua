local mock = dofile("tests/wowmock.lua")
local NS = mock.loadAddon("Laurels")
local en = NS.L._enUS
assert(en and en.HELP)

-- Cada idioma de la lista se activa con el idioma del cliente y todos traen los mismos textos.
for _, locale in ipairs(NS.Locales.all) do
    GetLocale = function() return locale end
    local loaded = mock.loadAddon("Laurels")
    mock.event("ADDON_LOADED", "Laurels")
    local target = NS.Locales.alias[locale] or locale
    assert(loaded.L._active == loaded.L["_" .. target], locale)
    for key in pairs(en) do
        assert(loaded.L._active[key] ~= nil and loaded.L._active[key] ~= "", locale .. " " .. key)
    end
end

-- Un idioma elegido en los ajustes manda sobre el del cliente.
GetLocale = function() return "enUS" end
local chosen = mock.loadAddon("Laurels")
mock.event("ADDON_LOADED", "Laurels")
assert(chosen.Settings:Set("general.language", "esES"))
chosen.SetLocale()
assert(chosen.L._active == chosen.L._esES and chosen.L.ACHIEVEMENTS == "Logros")
assert(chosen.Settings:Set("general.language", "auto"))
chosen.SetLocale()
assert(chosen.L._active == chosen.L._enUS)
