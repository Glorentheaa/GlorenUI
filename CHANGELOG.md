# Changelog

All notable changes to **GlorenUI** are documented in this file.

## [Unreleased]

### Added
- **Move & Drop** (`Modules/MoveDrop.lua`): Smooth dragging and position persistence for standard game frames with optional screen clamping, combat-lockdown protection, and a position reset control (enabled by default).
- **Button Group** (`Modules/ButtonGroup.lua`): Collapsible minimap button collector drawer with automatic icon discovery, customizable column count, and `Shift+Drag` support to reorder buttons, detach them onto the minimap perimeter, or dock them back into the drawer (enabled by default).
- **Minimap Customization** (`Modules/Minimap.lua`, first section in **Interface**): Toggle between the default round Blizzard minimap and a crisp square minimap, adjust minimap size safely, and enable mousewheel zoom.
- **Chat Enhancements** (`Modules/Chat.lua`, under **Interface**): Configurable message timestamps, class-colored player names, shortened channel tags, clickable URL copying, a quick chat-copy button, mousewheel scrolling, adjustable font size, top/bottom input box placement, and `/tt` whisper-target support.
- **Private Whisper Messenger** (`Modules/WhisperWindows.lua`, under **Interface**): Tabbed private whisper window for WoW and Battle.net whispers with persistent message history, unread notifications, combat popup suppression, optional main-chat suppression, and a dedicated draggable minimap button with unread badge and quick-jump menu.
- **Unified Bags & Bank** (`Modules/Bags.lua`): Combined backpack and bank interface featuring Category and Single Grid views, live item search, quality borders, item level badges, junk indicators, one-click bag/bank sorting, merchant sell-junk button, tracked currencies, and live gold display.
- Shared internal settings widgets (`UI/Widgets.lua`) with scrollable module configuration pages and live EN/UK localization updates.

### Changed
- Updated module descriptions and settings pages so internal addon windows use native Blizzard styling while gameplay interface modules use a clean modern UI.

## [0.1.0-alpha] - 2026-11-30

### Added
- Initial **GlorenUI** addon structure for World of Warcraft: Forever (`Interface: 16001`, 12.0 engine).
- Blizzard-styled main configuration window (`UI/MainWindow.lua`) with Overview page and module navigation sections (`Interface`, `Bars & Keybinds`, `Move & Drop`, `Button Group`, `Party & Raid Frames`, `Nameplates`, `Bags`, `Auction`).
- Draggable minimap button (`UI/MinimapButton.lua`) and integration with Blizzard AddOns Settings (`Options -> AddOns -> GlorenUI`).
- Built-in live localization (`Locales/Locale.lua`, `enUS.lua`, `ukUA.lua`) supporting English (default) and Ukrainian without `/reload`.
- Core event dispatcher, `SavedVariables` persistence (`GlorenUIDB`, `GlorenUICharDB`), and `/glorenui` (`/gloren`) slash commands.
