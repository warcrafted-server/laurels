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
