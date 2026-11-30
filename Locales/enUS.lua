local _, ns = ...

ns.Locales.enUS = {
    -- General
    ADDON_TITLE = "GlorenUI",
    ADDON_SUBTITLE = "Modular UI Suite for World of Warcraft: Forever",
    VERSION_LABEL = "Version",
    CLIENT_LABEL = "WoW Client",
    INTERFACE_LABEL = "Interface",
    ACCESS_LABEL = "Access",
    ACCESS_OWNER = "Developer / Owner",
    ACCESS_USER = "User",
    ENABLED = "Enabled",
    DISABLED = "Disabled",
    STATUS_PLANNED = "Module Ready for Implementation",
    STATUS_ACTIVE = "Active",

    -- Navigation sections
    NAV_OVERVIEW = "Overview",
    NAV_INTERFACE = "Interface",
    NAV_BARS = "Bars & Keybinds",
    NAV_MOVEDROP = "Move & Drop",
    NAV_BUTTONGROUP = "Button Group",
    NAV_PARTYRAID = "Party & Raid Frames",
    NAV_NAMEPLATES = "Nameplates",
    NAV_BAGS = "Bags",
    NAV_AUCTION = "Auction",
    NAV_DIAGNOSTICS = "Diagnostics & Log",

    -- Overview page
    OVERVIEW_HEADING = "Welcome to GlorenUI",
    OVERVIEW_DESC = "GlorenUI is an all-in-one modular interface addon built natively for World of Warcraft: Forever "
        .. "(12.0 / Interface 16001 engine). Choose a section on the left to configure individual modules.",
    OVERVIEW_GENERAL_SETTINGS = "General Settings",
    OVERVIEW_LANGUAGE = "Addon Language",
    OVERVIEW_ENABLE_ADDON = "Enable GlorenUI",
    OVERVIEW_ENABLE_ADDON_TT = "Master toggle for GlorenUI core functionality.",
    OVERVIEW_MINIMAP_BTN = "Show Minimap Button",
    OVERVIEW_MINIMAP_BTN_TT = "Display a draggable GlorenUI button around the Minimap.",
    OVERVIEW_LOGIN_MSG = "Show Login Message",
    OVERVIEW_LOGIN_MSG_TT = "Print GlorenUI status message in chat on login.",
    OVERVIEW_MODULES_TITLE = "Modules Overview",
    OVERVIEW_RESET_BTN = "Reset Settings",
    OVERVIEW_RESET_DONE = "Settings reset to defaults.",
    OVERVIEW_COMMANDS_HINT = "Tip: Open this window anytime via /glorenui or by clicking the Minimap button.",

    -- Module pages
    MOD_ENABLE_LABEL = "Enable this module",
    MOD_PLANNED_TITLE = "Planned Capabilities",
    MOD_HINT_SOON = "Settings controls for this module will appear here as its implementation rolls out.",

    MOD_INTERFACE_TITLE = "Interface",
    MOD_INTERFACE_DESC = "Global visual theme, fonts, frame skinning, chat enhancements, and private whisper windows.",
    MOD_INTERFACE_ITEMS = "- Blizzard-inspired unified styling, fonts & status bar textures\n"
        .. "- Clean chat customization, copyable chat lines & URL links\n"
        .. "- Separate private whisper windows (WIM-style)",

    MOD_BARS_TITLE = "Bars & Keybinds",
    MOD_BARS_DESC = "Custom action bar layouts, paging, visibility states, and quick hover keybinding.",
    MOD_BARS_ITEMS = "- Flexible action bar sizing, rows, spacing & fade rules\n"
        .. "- Secure state drivers compatible with Forever 16001\n"
        .. "- Fast hover keybind mode and profile storage",

    MOD_MOVEDROP_TITLE = "Move & Drop",
    MOD_MOVEDROP_DESC = "Drag, reposition, and optionally remember positions of standard Blizzard game windows.",
    MOD_MOVEDROP_ITEMS = "- Drag any standard Blizzard frame smoothly\n"
        .. "- Optional position persistence per session or permanently\n"
        .. "- Combat-lockdown safe movement guards",

    MOD_BUTTONGROUP_TITLE = "Button Group",
    MOD_BUTTONGROUP_DESC = "Collect scattered addon minimap buttons into one tidy collapsible drawer on the minimap.",
    MOD_BUTTONGROUP_ITEMS = "- Auto-detects third-party addon minimap icons\n"
        .. "- Clean grid/bar popup attached to one minimap anchor\n"
        .. "- Whitelist / exclude specific buttons",

    MOD_PARTYRAID_TITLE = "Party & Raid Frames",
    MOD_PARTYRAID_DESC = "Healer-friendly party & raid frames with mouse click-casting binds and Secret Values safety.",
    MOD_PARTYRAID_ITEMS = "- Compact customizable party & raid unit frames\n"
        .. "- Mouse click-casting binds (Left/Right/Middle + modifiers) for healing\n"
        .. "- Midnight / Forever 12.0 Secret Values compliant bars & indicators",

    MOD_NAMEPLATES_TITLE = "Nameplates",
    MOD_NAMEPLATES_DESC = "Clean enemy and friendly nameplates with cast bars, target highlights, and aura display.",
    MOD_NAMEPLATES_ITEMS = "- Crisp health bars, target highlight & readable names\n"
        .. "- Cast bar styling with interruptible visual cues\n"
        .. "- Safe aura display built on native C_NamePlate & C_UnitAuras",

    MOD_BAGS_TITLE = "Bags",
    MOD_BAGS_DESC = "Unified bag and bank presentation with sorting, category grouping, and quick item search.",
    MOD_BAGS_ITEMS = "- Single-frame combined inventory & bank views\n"
        .. "- Smart item search, quality borders & slot highlights\n"
        .. "- Built on modern C_Container & C_Item APIs",

    MOD_AUCTION_TITLE = "Auction",
    MOD_AUCTION_DESC = "Streamlined Auction House helpers for faster posting, buying, and price tracking.",
    MOD_AUCTION_ITEMS = "- Quick undercut/stack posting helpers\n"
        .. "- Saved favorite searches & shopping lists\n"
        .. "- Price history hints in item tooltips",

    -- Diagnostics & Log (Owner only)
    DIAG_TITLE = "Diagnostics & Log (Developer)",
    DIAG_SUBTITLE = "Owner watchdog for WoW updates, API health checks, error/taint tracking, and performance metrics.",
    DIAG_TAB_SUMMARY = "Summary",
    DIAG_TAB_CHECKS = "API Checks",
    DIAG_TAB_ERRORS = "Errors / Taint",
    DIAG_TAB_METRICS = "Metrics",
    DIAG_TAB_LOG = "Log",
    DIAG_OPT_DEBUG = "Verbose [DEBUG] chat logs",
    DIAG_OPT_UPDATES = "Alert on WoW updates",
    DIAG_OPT_ISSUES = "Alert on errors & taint",
    DIAG_OPT_METRICS = "Record Owner metrics to log",
    DIAG_BTN_AUDIT = "Run Audit",
    DIAG_BTN_SNAPSHOT = "Snapshot",
    DIAG_BTN_SELECT = "Select All",
    DIAG_BTN_CLEAR = "Clear Log",
    DIAG_BTN_PREVIEW = "User Preview",
    DIAG_COPY_HINT = "Report highlighted — press Ctrl+C to copy.",
    DIAG_CLEARED = "Diagnostics logs & metrics cleared.",
    DIAG_STATUS_SYNCED = "SYNCED",
    DIAG_STATUS_UPDATED = "WOW UPDATED",
    DIAG_STATUS_MISMATCH = "INTERFACE MISMATCH",

    -- Minimap button & Blizzard Settings bridge
    MINIMAP_TT_TITLE = "GlorenUI",
    MINIMAP_TT_LEFT = "Left-Click: Open GlorenUI Settings",
    MINIMAP_TT_RIGHT_OWNER = "Right-Click: Open Diagnostics & Log (Owner)",
    MINIMAP_TT_DRAG = "Drag: Move button around Minimap",
    BLIZZ_SETTINGS_DESC = "GlorenUI uses a dedicated Blizzard-styled configuration window.",
    BLIZZ_SETTINGS_OPEN_BTN = "Open GlorenUI Settings",

    -- Chat messages
    CHAT_COMBAT_LOCKED = "Cannot open settings while in combat.",
    CHAT_LOADED_USER = "v%s loaded. Type /glorenui or click the Minimap button for settings.",
    CHAT_LOADED_OWNER = "v%s loaded [OWNER] (Interface %d). Type /glorenui or /glorenui diag.",
    CHAT_HELP_USER = "Commands: /glorenui [config | reset | minimap]",
    CHAT_HELP_OWNER = "Commands (Owner): /glorenui "
        .. "[config | diag | audit | status | metrics | debug | clearlog | reset | dev off]",
    CHAT_OWNER_ON = "|cff00ff99Owner/Developer mode ENABLED.|r Diagnostics & Log section unlocked.",
    CHAT_OWNER_OFF = "|cffffcc00User Preview mode ENABLED.|r Developer tools hidden.",
}
