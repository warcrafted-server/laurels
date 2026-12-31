local mock = dofile("tests/wowmock.lua")
LaurelsDB, LaurelsCharDB = nil, nil
mock.clock = 1000
local combat, inside = false, false
mock.client({ UnitLevel = function() return 25 end, geterrorhandler = function() return error end,
    InCombatLockdown = function() return combat end, IsInInstance = function() return inside, inside and "party" or "none" end })
local NS = mock.loadAddon("Laurels")
mock.event("ADDON_LOADED", "Laurels")
mock.event("PLAYER_LOGIN")
mock.event("PLAYER_ENTERING_WORLD")

-- Ni antes del primer repaso, ni en combate, ni en una mazmorra.
NS.Welcome.Try()
assert(not LaurelsWelcome and not LaurelsDB.welcomed)
combat = true
mock.pass(60)
assert(LaurelsCharDB.settled and not LaurelsWelcome)
combat, inside = false, true
mock.event("PLAYER_REGEN_ENABLED")
mock.pass(5)
assert(not LaurelsWelcome)
inside = false
mock.event("PLAYER_ENTERING_WORLD")
mock.pass(5)
assert(LaurelsWelcome and LaurelsWelcome:IsShown() and LaurelsDB.welcomed)

-- Los dos botones cierran y llevan a su sitio.
local opened = {}
NS.Host.Open = function(key) opened[#opened + 1] = key end
local share = NS.CampfireDo
NS.CampfireDo = { Open = function(page) opened[#opened + 1] = page end, Achieved = function() end }
LaurelsWelcome.See:Click()
assert(not LaurelsWelcome:IsShown() and opened[1] == "achievements")
LaurelsWelcome.Join:Click()
assert(opened[2] == 3)
NS.CampfireDo = share

-- Una sola vez.
mock.event("PLAYER_ENTERING_WORLD")
mock.pass(10)
assert(not LaurelsWelcome:IsShown())

-- Los logros conseguidos llegan al diario, con su día o sin él, y solo una vez.
LaurelsCharDB.earned = { [1] = 0, [2] = 1767200000 }
local sent = {}
NS.CampfireDo = { Achieved = function(id, when) sent[id] = when end }
for _, fn in ipairs(NS.Achievements.listeners) do fn() end
assert(sent[1] == 0 and sent[2] == 1767200000)
NS.CampfireDo = share
assert(share.Achieved(1, 0) and not share.Achieved(1, 0), "el diario los apunta una vez")
