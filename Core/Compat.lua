local ADDON, NS = ...
-- Funciones del cliente que el addon usa. Añade aquí las tuyas: el diagnóstico (/laurels diag) dice cuáles existen.
NS.Compat = { capabilities = {
    "C_Timer.After",
    "C_AddOns.GetAddOnMetadata",
    "C_AddOns.IsAddOnLoaded",
    "InCombatLockdown",
    "CreateFrame",
    "GetCursorPosition",
    "GetTime",
    "GetLocale",
    "GetBuildInfo",
    "UnitName",
    "UnitLevel",
    "UnitClass",
    "issecretvalue",
    "hooksecurefunc",
    "GetStatistic",
    "GetStatisticsCategoryList",
    "GetCategoryInfo",
    "GetCategoryNumAchievements",
    "GetAchievementInfo",
    "GetAchievementNumCriteria",
    "GetAchievementCriteriaInfo",
    "GetPVPLifetimeStats",
    "C_SkillInfo.GetNumSkillLines",
    "C_SkillInfo.GetSkillLineInfo",
    "C_Reputation.GetNumFactions",
    "C_Reputation.GetFactionDataByID",
    "C_MountJournal.GetMountIDs",
    "C_PvP.GetScoreInfoByPlayerGuid",
    "C_AreaPoiInfo.GetAreaPOIForMap",
    "C_UnitAuras.GetPlayerAuraBySpellID",
    "C_Container.UseContainerItem",
    "C_Texture.GetAtlasInfo",
    "CreateScrollBoxListLinearView",
    "TooltipDataProcessor.AddTooltipPostCall",
    "C_Item.GetItemSpell",
    "C_Item.GetItemNameByID",
} }
function NS.Compat:has(path)
    local value = _G
    for part in tostring(path or ""):gmatch("[^%.]+") do
        if type(value) ~= "table" then return false end
        value = value[part]
    end
    return type(value) == "function"
end
function NS.Compat:call(fn, ...)
    if type(fn) ~= "function" then return false, "function unavailable" end
    return pcall(fn, ...)
end
