-- Análisis estático del Lua del addon. Lo ejecuta el CI (tests.yml); en local: luacheck .
std = "lua51"
max_line_length = false
-- La API del juego la pone el cliente; las pruebas y las herramientas no son código del addon.
exclude_files = { "tests/", "tools/", "dist/", ".git/" }
ignore = {
    "212", -- argumento sin usar (los manejadores de eventos reciben los que da el cliente)
    "213", -- variable de bucle sin usar
    "211/ADDON", -- el nombre del addon que el cliente pasa a cada archivo no siempre se usa
}
-- Globales que el addon crea.
globals = {
    "Laurels", "LaurelsDB", "LaurelsCharDB", "Laurels_OnCompartmentClick",
    "SlashCmdList", "SLASH_LAURELS1", "SLASH_LAURELS2",
    "CampfireData", "CampfireAsked", -- Campfire.lua
}
-- Globales del cliente que el addon solo lee. Añade aquí las que use tu código.
read_globals = {
    "C_ChatInfo", "C_MapExplorationInfo", "Enum", "GetNumGroupMembers", "IsInGroup", "IsInGuild", "IsInInstance", "IsInRaid", -- Updates.lua
    "CreateFrame", "UIParent", "GameTooltip", "Minimap", "UISpecialFrames", "DEFAULT_CHAT_FRAME",
    "C_Timer", "C_AddOns", "GetAddOnMetadata", "IsAddOnLoaded", "InCombatLockdown", "GetCursorPosition",
    "Trailwise", "C_Map", "CreateVector2D", "UiMapPoint", "GetLocale", "GetBuildInfo", "GetTime", "time", "debugstack", "issecretvalue",
    "UnitName", "UnitLevel", "UnitClass", "LOCALIZED_CLASS_NAMES_MALE",
    "PanelTemplates_SetTab", "PanelTemplates_SetNumTabs", "PanelTemplates_TabResize",
    "ButtonFrameTemplate_HideButtonBar", "ScrollUtil",
    "BreakUpLargeNumbers", "C_Container", "C_Item", "C_Texture", "CreateDataProvider",
    "CreateScrollBoxListLinearView", "CreateSettingsButtonInitializer", "DoEmote", "GetAchievementCriteriaInfo",
    "GetAchievementInfo", "GetAchievementNumCriteria", "GetActionInfo", "GetBattlefieldArenaFaction",
    "GetCategoryInfo", "GetCategoryNumAchievements", "GetInstanceInfo", "GetInventoryItemID",
    "GetInventoryItemQuality", "GetLootSlotLink", "GetLootSourceInfo", "GetMaxLevelForPlayerExpansion",
    "GetMinimapZoneText", "GetNumBattlefieldScores", "GetNumLootItems", "GetPVPLifetimeStats",
    "GetPlayerInfoByGUID", "GetRealZoneText", "GetRealmName", "GetStatistic", "GetStatisticsCategoryList",
    "GetSubZoneText", "IsControlKeyDown", "IsFalling", "IsFishingLoot", "IsIndoors", "IsMetaKeyDown",
    "IsPlayerSpell", "IsSpellKnown", "IsTitleKnown", "ItemTextGetItem", "JumpOrAscendStart", "LegacySystemFrame",
    "MenuUtil", "PlaySound", "RequestBattlefieldScoreData", "SOUNDKIT", "ScrollBoxConstants", "Settings",
    "Uniframe", "UnitAffectingCombat", "UnitExists", "UnitFactionGroup", "UnitGUID", "UnitIsDead",
    "UnitIsDeadOrGhost", "UnitOnTaxi", "UnitPlayerControlled", "UnitIsEnemy", "UnitIsPlayer", "UnitRace", "UnitCanAttack", "UnitPosition", "UnitTokenFromGUID", "UseAction", "date", "hooksecurefunc",
    "strsplit", "strtrim", "tinsert", "TooltipDataProcessor", "ItemRefTooltip", "geterrorhandler",
}
