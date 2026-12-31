local mock = dofile("tests/wowmock.lua")
local NS = mock.loadAddon("LaurelsDev")
assert(NS.Log and NS.Diag and NS.Compat)
assert(NS.L.MISSING_KEY == "[MISSING_KEY]")
NS.Log:Info("test", "before load")
mock.event("ADDON_LOADED", "LaurelsDev")
assert(LaurelsDB and #LaurelsDB.log == 2)
assert(NS.version == "0.5.0" and NS.author == "WarCrafted")

-- El idioma sale del cliente; enGB y esMX comparten los textos de enUS y esES.
local function localeHelp(locale)
    GetLocale = function() return locale end
    local localized = mock.loadAddon("LaurelsDev")
    mock.event("ADDON_LOADED", "LaurelsDev")
    return localized.L.HELP
end
local esES = localeHelp("esES")
assert(esES ~= NS.L._enUS.HELP)
assert(localeHelp("esMX") == esES)
assert(localeHelp("enGB") == NS.L._enUS.HELP)
assert(localeHelp("xxXX") == NS.L._enUS.HELP)
GetLocale = function() return "enUS" end

for i = 1, 2100 do NS.Log:Info("test", i) end
assert(#LaurelsDB.log == 2000)
NS.Settings:Set("general.debug", false)
NS.Log:Debug("test", "hidden")
assert(#LaurelsDB.log == 2000)
NS.Settings:Set("general.debug", true)
NS.Log:Debug("test", "shown")
assert(#LaurelsDB.log == 2000 and LaurelsDB.log[#LaurelsDB.log].msg == "shown")

local prefix = "|cffff4040LaurelsDev: "
local wrapped = NS.Log:Wrap("test", function() error("wrapped boom") end); wrapped()
assert(LaurelsDB.log[#LaurelsDB.log].lvl == "error")
assert(#mock.prints[#mock.prints] <= #prefix + 202)
assert(not mock.prints[#mock.prints]:find("stack traceback", 1, true))
local longError = string.rep("x", 240) .. "\nsecond line"
NS.Log:Error("test", longError)
assert(LaurelsDB.log[#LaurelsDB.log].msg == longError)
assert(#mock.prints[#mock.prints] == #prefix + 202 and not mock.prints[#mock.prints]:find("second line", 1, true))
mock.event("ADDON_ACTION_BLOCKED", "LaurelsDev", "ProtectedAction")
assert(LaurelsDB.log[#LaurelsDB.log].lvl == "error")

-- El diagnóstico funciona sin variables guardadas y detecta comandos repetidos.
local saved = LaurelsDB; LaurelsDB = nil
NS.Diag:Run()
LaurelsDB = saved
local diag = NS.Diag:Run()
assert(diag.addon == "LaurelsDev" and #diag.conflicts == 1)
NS.Diag.watch = { "Questie", "TomTom" }
C_AddOns.IsAddOnLoaded = function(name) return name == "Questie" end
diag = NS.Diag:Run()
assert(diag.addons.Questie and not diag.addons.TomTom)
C_AddOns = nil
assert(not NS.Diag:Run().addons.Questie)
NS.Diag:Extend("mio", function() return { valor = 7 } end)
NS.Diag:Extend("roto", function() error("boom") end)
diag = NS.Diag:Run()
assert(diag.extra.mio.valor == 7 and diag.extra.roto == nil)

SlashCmdList.LAURELS("log off")
assert(not NS.Settings:Get("general.debug"))
SlashCmdList.LAURELS("log on")
assert(NS.Settings:Get("general.debug"))
SlashCmdList.LAURELS("log clear")
assert(#LaurelsDB.log == 0)
SlashCmdList.LAURELS("diag"); assert(LaurelsDB.diag)
SlashCmdList.LAURELS("version")
assert(DEFAULT_CHAT_FRAME.messages[#DEFAULT_CHAT_FRAME.messages]:find("0.5.0", 1, true))
SlashCmdList.LAURELS("bogus")
