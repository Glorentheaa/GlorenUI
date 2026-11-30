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

    -- Generic Module Strings
    MOD_ENABLE_LABEL = "Enable this module",
    MOD_PLANNED_TITLE = "Planned Capabilities",
    MOD_HINT_SOON = "Settings controls for this module will appear here as its implementation rolls out.",

    -- Interface (Minimap + Chat + Private Whispers)
    MOD_INTERFACE_TITLE = "Interface",
    MOD_INTERFACE_DESC = "Modern interface customization: minimap shape & scale, enhanced chat formatting, "
        .. "and dedicated tabbed windows for private whispers.",
    MOD_INTERFACE_ITEMS = "- Minimap shape switching (round or square) and safe size scaling\n"
        .. "- Chat timestamps, class colors, short channels, URL copying & quick copy button\n"
        .. "- Tabbed private whisper messenger with a dedicated minimap button",

    IFACE_MINIMAP_TITLE = "1. Minimap Customization",
    IFACE_MINIMAP_DESC = "Switch between the default round Blizzard minimap and a clean square minimap, "
        .. "and adjust its size within comfortable limits.",
    IFACE_MINIMAP_SHAPE = "Minimap Shape",
    IFACE_MINIMAP_ROUND = "Round (Default)",
    IFACE_MINIMAP_SQUARE = "Square",
    IFACE_MINIMAP_SCALE = "Minimap Size",
    IFACE_MINIMAP_RESET = "Reset Minimap",
    IFACE_MINIMAP_COMBAT_DEFER = "Minimap size update queued until combat ends.",

    IFACE_CHAT_TITLE = "2. Chat Enhancements",
    IFACE_CHAT_DESC = "Clean message formatting, clickable web links, fast chat copying, "
        .. "and comfortable scrolling and input controls.",
    IFACE_CHAT_ENABLE = "Enable Chat Enhancements",
    IFACE_CHAT_TIMESTAMPS = "Show timestamps",
    IFACE_CHAT_CLASS_COLORS = "Class-colored player names",
    IFACE_CHAT_SHORT_CHANNELS = "Shorten channel tags ([G], [P], [R], [1])",
    IFACE_CHAT_URLS = "Clickable URL links (click to copy)",
    IFACE_CHAT_COPY_BTN = "Show Copy Chat button on main chat",
    IFACE_CHAT_WHEEL = "Scroll chat with mouse wheel",
    IFACE_CHAT_ALT_ARROWS = "Arrow keys move cursor without holding Alt",
    IFACE_CHAT_HIDE_BUTTONS = "Hide side chat frame buttons",
    IFACE_CHAT_STICKY = "Remember last used chat channel (sticky)",
    IFACE_CHAT_FADE = "Fade old chat messages automatically",
    IFACE_CHAT_EDITBOX_POS = "Input Box Position",
    IFACE_CHAT_EDITBOX_BOTTOM = "Bottom",
    IFACE_CHAT_EDITBOX_TOP = "Top",
    IFACE_CHAT_FONT_SIZE = "Chat Font Size",
    CHAT_COPY_DIALOG_TITLE = "Copy Chat Log",
    CHAT_URL_DIALOG_TITLE = "Copy URL",
    CHAT_COPY_DIALOG_HINT = "Press Ctrl+C to copy the highlighted text.",
    CHAT_COPY_BTN_TT = "Copy recent chat messages",
    CHAT_TT_NO_TARGET = "No friendly player target selected for /tt.",

    IFACE_WHISPER_TITLE = "3. Private Whispers Messenger",
    IFACE_WHISPER_DESC = "Separate tabbed window for incoming and outgoing private whispers "
        .. "with persistent history and a dedicated minimap notification button.",
    IFACE_WHISPER_ENABLE = "Enable Private Whisper Windows",
    IFACE_WHISPER_MINIMAP = "Show Whisper Button on Minimap",
    IFACE_WHISPER_POP_RECV = "Open window on incoming whisper",
    IFACE_WHISPER_POP_SEND = "Open window on outgoing whisper",
    IFACE_WHISPER_COMBAT = "Do not auto-popup during combat",
    IFACE_WHISPER_HIDE_CHAT = "Suppress whispers from main chat frame",
    IFACE_WHISPER_SOUND = "Play sound on incoming whisper",
    IFACE_WHISPER_HISTORY = "Save whisper history across reloads",
    IFACE_WHISPER_OPEN_BTN = "Open Whispers",
    IFACE_WHISPER_CLEAR_BTN = "Clear History",
    IFACE_WHISPER_CLEARED = "Whisper conversation history cleared.",

    WHISPER_WIN_TITLE = "Whispers",
    WHISPER_NO_CHATS = "No active whisper conversations yet.",
    WHISPER_REPLY_HINT = "Type a reply and press Enter...",
    WHISPER_BTN_INVITE = "Invite",
    WHISPER_BTN_WHO = "Who",
    WHISPER_BTN_COPY = "Copy",
    WHISPER_BTN_CLOSE_TAB = "Close tab",
    WHISPER_MENU_RECENT = "Recent Whispers",
    WHISPER_MENU_OPEN_WIN = "Open Whisper Window",
    WHISPER_MENU_MARK_READ = "Mark All Read",
    WHISPER_MENU_CLEAR = "Clear Recent List",
    WHISPER_MINIMAP_TT_TITLE = "Private Whispers",
    WHISPER_MINIMAP_TT_UNREAD = "Unread messages: %d",
    WHISPER_MINIMAP_TT_LEFT = "Left-Click: Open Whisper Window",
    WHISPER_MINIMAP_TT_RIGHT = "Right-Click: Recent Conversations",
    WHISPER_MINIMAP_TT_DRAG = "Drag: Move around Minimap",

    -- Bars & Keybinds
    MOD_BARS_TITLE = "Bars & Keybinds",
    MOD_BARS_DESC = "Custom action bar layouts, paging, visibility states, and quick hover keybinding.",
    MOD_BARS_ITEMS = "- Flexible action bar sizing, rows, spacing & fade rules\n"
        .. "- Secure state drivers compatible with Forever 16001\n"
        .. "- Fast hover keybind mode and profile storage",

    -- Move & Drop
    MOD_MOVEDROP_TITLE = "Move & Drop",
    MOD_MOVEDROP_DESC = "Drag and drop standard game windows anywhere on screen, with optional position memory "
        .. "and full combat-lockdown safety.",
    MOD_MOVEDROP_ITEMS = "- Drag any standard game window smoothly by its frame or title bar\n"
        .. "- Remembers dropped window positions automatically\n"
        .. "- Combat-safe guards prevent protected-frame errors",
    MOVEDROP_REMEMBER = "Remember dropped window positions",
    MOVEDROP_CLAMP = "Keep windows clamped inside screen bounds",
    MOVEDROP_RESET_BTN = "Reset Saved Positions",
    MOVEDROP_RESET_DONE = "Saved window positions cleared. Re-open windows to restore default placement.",

    -- Button Group
    MOD_BUTTONGROUP_TITLE = "Button Group",
    MOD_BUTTONGROUP_DESC = "Collect scattered addon minimap buttons into a collapsible dropdown drawer. "
        .. "Hold Shift + Drag to reorder icons inside the menu, pull them onto the minimap edge, "
        .. "or drag them back into the drawer.",
    MOD_BUTTONGROUP_ITEMS = "- Automatically collects addon icons around the minimap\n"
        .. "- Shift + Drag inside drawer to reorder buttons\n"
        .. "- Shift + Drag out to snap to minimap edge, or back in to dock",
    BTNGRP_COLUMNS = "Buttons per Row",
    BTNGRP_RESCAN_BTN = "Rescan Icons",
    BTNGRP_DOCK_ALL_BTN = "Dock All to Drawer",
    BTNGRP_DOCK_DONE = "All detached minimap buttons docked back into Button Group.",
    BTNGRP_DRAWER_EMPTY = "No collected addon buttons",
    BTNGRP_DRAWER_HINT = "Shift + Drag: reorder, pull to minimap, or dock back",
    BTNGRP_TOGGLE_TT_TITLE = "Addon Button Group",
    BTNGRP_TOGGLE_TT_COUNT = "Collected buttons: %d",
    BTNGRP_TOGGLE_TT_LEFT = "Left-Click: Toggle Button Drawer",
    BTNGRP_TOGGLE_TT_DRAG = "Drag: Move anchor around Minimap",

    -- Party & Raid Frames
    MOD_PARTYRAID_TITLE = "Party & Raid Frames",
    MOD_PARTYRAID_DESC = "Healer-friendly party & raid frames with mouse click-casting binds and Secret Values safety.",
    MOD_PARTYRAID_ITEMS = "- Compact customizable party & raid unit frames\n"
        .. "- Mouse click-casting binds (Left/Right/Middle + modifiers) for healing\n"
        .. "- Midnight / Forever 12.0 Secret Values compliant bars & indicators",

    -- Nameplates
    MOD_NAMEPLATES_TITLE = "Nameplates",
    MOD_NAMEPLATES_DESC = "Clean enemy and friendly nameplates with cast bars, target highlights, and aura display.",
    MOD_NAMEPLATES_ITEMS = "- Crisp health bars, target highlight & readable names\n"
        .. "- Cast bar styling with interruptible visual cues\n"
        .. "- Safe aura display built on native C_NamePlate & C_UnitAuras",

    -- Bags
    MOD_BAGS_TITLE = "Bags",
    MOD_BAGS_DESC = "Unified inventory and bank interface with smart item categories, single-grid mode, "
        .. "instant search, quality borders, sorting, and merchant junk selling.",
    MOD_BAGS_ITEMS = "- Combined backpack and character bank windows\n"
        .. "- Category grouping or unified single-grid view\n"
        .. "- Live search, item levels, quality borders, sorting & sell junk",
    BAGS_VIEW_MODE = "Default View Mode",
    BAGS_VIEW_CATEGORY = "Categories",
    BAGS_VIEW_SINGLE = "Single Grid",
    BAGS_COLUMNS = "Grid Columns",
    BAGS_ICON_SIZE = "Slot Icon Size",
    BAGS_SHOW_ILVL = "Show item level on gear",
    BAGS_SHOW_QUALITY = "Show item quality borders",
    BAGS_SHOW_JUNK = "Show junk coin badge on poor items",
    BAGS_SHOW_EMPTY = "Show empty slot summary / tiles",
    BAGS_RESET_POS_BTN = "Reset Bag & Bank Positions",
    BAGS_RESET_POS_DONE = "Bag and bank window positions reset.",
    BAGS_WIN_BAGS = "Bags",
    BAGS_WIN_BANK = "Bank",
    BAGS_SEARCH_PLACEHOLDER = "Search items...",
    BAGS_BTN_SORT = "Sort",
    BAGS_BTN_BAGS = "Bags",
    BAGS_BTN_SELL_JUNK = "Sell Junk",
    BAGS_BTN_SETTINGS_TT = "Open Bags Settings",
    BAGS_BTN_SORT_TT = "Sort items cleanly",
    BAGS_BTN_VIEW_TT = "Switch between Category and Single Grid view",
    BAGS_BTN_BAGBAR_TT = "Toggle equipped bag slots bar",
    BAGS_SOLD_JUNK = "Sold %d junk item(s) for %s.",
    BAGS_EMPTY_SLOTS = "Empty Slots",
    BAGS_SLOTS_FREE = "%d / %d Free",
    BAGS_CAT_NEW = "New Items",
    BAGS_CAT_HEARTH = "Hearthstone & Tools",
    BAGS_CAT_QUEST = "Quest",
    BAGS_CAT_CONSUMABLE = "Consumables",
    BAGS_CAT_EQUIPMENT = "Equipment",
    BAGS_CAT_TRADE = "Trade Goods",
    BAGS_CAT_RECIPE = "Recipes & Gems",
    BAGS_CAT_MISC = "Miscellaneous",
    BAGS_CAT_JUNK = "Junk",
    BAGS_COMBAT_DEFER = "Bag slot layout will update after combat.",

    -- Auction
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

    -- Minimap button & Blizzard Settings bridge (internal addon windows)
    MINIMAP_TT_TITLE = "GlorenUI",
    MINIMAP_TT_LEFT = "Left-Click: Open GlorenUI Settings",
    MINIMAP_TT_RIGHT_OWNER = "Right-Click: Open Diagnostics & Log (Owner)",
    MINIMAP_TT_DRAG = "Drag: Move button around Minimap",
    BLIZZ_SETTINGS_DESC = "GlorenUI uses an internal Blizzard-styled configuration window.",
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
