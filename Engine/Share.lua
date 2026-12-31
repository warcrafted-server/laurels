local _, NS = ...
-- Los logros de este personaje pasan al diario del explorador: solo salen del ordenador si el jugador comparte su enlace.
local Achievements = NS.Achievements

local function send()
    if not LaurelsCharDB.settled then return end
    for id, when in pairs(LaurelsCharDB.earned or {}) do NS.CampfireDo.Achieved(id, when) end
end
Achievements.OnChange(send)
