# Changelog

All notable changes to **GlorenUI** will be documented in this file.

## [Unreleased]

### Added
- Initial WoW: Forever (Interface `16001`) addon structure and core modules (`Init`, `Events`, `Database`, `Access`, `Diagnostics`, `Metrics`, `Settings`, `Main`).
- Access control tiers (`USER` vs `OWNER`) hiding developer diagnostics, metrics, and technical slash commands from regular CurseForge users.
- WoW client update watchdog detecting build/interface changes and running an extensible API & XML template health audit.
- Protected event & module execution (`xpcall` + `debugstack`) with deduplicated error logging and `ADDON_ACTION_BLOCKED` / `ADDON_ACTION_FORBIDDEN` taint tracking.
- Owner-only performance metrics logger (`C_AddOnProfiler`, memory, FPS, latency, boot & event timings) persisted to `GlorenUIDiagLog` SavedVariables, plus copyable in-game Diagnostics Window (`/gloren diag`).
- Secret Values (`issecretvalue` / `issecrettable`) compatibility helpers.
- Native Options > AddOns settings panel, Owner Diagnostics subcategory, and Addon Compartment entry.
- GitHub Actions CI + automatic CurseForge Alpha/Beta/Release sync (`BigWigsMods/packager@v2`).
