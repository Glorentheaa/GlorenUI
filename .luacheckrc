-- Luacheck configuration for World of Warcraft: Forever (Interface 16001 / Lua 5.1)
std = "lua51"

exclude_files = {
    ".tools/**",
    "Libs/**",
    "dist/**",
    ".release/**",
}

-- Load generated WoW Forever 16001 API globals if downloaded via scripts/setup-tools.ps1
local ok, forever_globals = pcall(dofile, ".tools/types/luacheck-globals.lua")
if ok and type(forever_globals) == "table" then
    stds.wow_forever = { read_globals = forever_globals }
    std = "lua51+wow_forever"
end

-- Addon-specific globals and modern 12.0/Forever safety globals (also fallback if types not yet fetched)
read_globals = {
    "ButtonFrameTemplate_HideButtonBar",
    "ButtonFrameTemplate_HidePortrait",
    "C_ActionBar",
    "C_AddOnProfiler",
    "C_AddOns",
    "C_CVar",
    "C_ChatInfo",
    "C_ClickBindings",
    "C_Container",
    "C_Item",
    "C_Map",
    "C_NamePlate",
    "C_RestrictedActions",
    "C_Secrets",
    "C_Spell",
    "C_Timer",
    "C_Traits",
    "C_UnitAuras",
    "C_XMLUtil",
    "ChatFrame1",
    "CreateFrame",
    "DEFAULT_CHAT_FRAME",
    "Enum",
    "GameTooltip",
    "GetAddOnMemoryUsage",
    "GetBuildInfo",
    "GetCursorPosition",
    "GetFramerate",
    "GetNetStats",
    "GetRealZoneText",
    "GetRealmName",
    "GetZoneText",
    "HideUIPanel",
    "InCombatLockdown",
    "IsInInstance",
    "Minimap",
    "RegisterStateDriver",
    "Settings",
    "SettingsPanel",
    "UIParent",
    "UnitClass",
    "UnitLevel",
    "UnitName",
    "UpdateAddOnMemoryUsage",
    "WOW_PROJECT_CAMELOT",
    "WOW_PROJECT_CLASSIC",
    "WOW_PROJECT_ID",
    "WOW_PROJECT_MAINLINE",
    "WorldMapFrame",
    "date",
    "debugprofilestop",
    "debugstack",
    "geterrorhandler",
    "issecrettable",
    "issecretvalue",
    "wipe",
}

globals = {
    "GlorenUI",
    "GlorenUIDB",
    "GlorenUICharDB",
    "GlorenUIDiagLog",
    "GlorenUI_OnAddonCompartmentClick",
    "SLASH_GLORENUI1",
    "SLASH_GLORENUI2",
    "SlashCmdList",
    "UISpecialFrames",
}

-- WoW addons commonly have long UI strings and unused callback args (self, event, ...)
max_line_length = 120
unused_args = false
ignore = {
    "212/_.*", -- Explicitly ignored variables prefixed with underscore
}
