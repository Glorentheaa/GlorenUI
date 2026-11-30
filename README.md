# GlorenUI (World of Warcraft: Forever)

Модульний UI-аддон для **World of Warcraft: Forever** (клієнт `1.60.1`, продукт `wowf`, Interface `16001`, рушій на базі Retail `12.0` / Midnight).

- Технічний довідник по WoW Forever (рушій, Secret Values, правила, бібліотеки): [docs/WOW_FOREVER_GUIDE.md](docs/WOW_FOREVER_GUIDE.md)
- Покрокове підключення автосинхрону GitHub ↔ CurseForge ↔ клієнт гри: [docs/SYNC_GITHUB_CURSEFORGE.md](docs/SYNC_GITHUB_CURSEFORGE.md)

## Швидкі команди

```powershell
# 1. Встановити/оновити dev-інструменти (luacheck, stylua, типи API 16001)
.\scripts\setup-tools.ps1

# 2. Перевірити код (TOC + StyLua + Luacheck)
.\scripts\check.ps1
.\scripts\check.ps1 -FixFormat

# 3. Локальний режим розробки (миттєвий /reload у грі) або передача керування CurseForge App
.\scripts\deploy.ps1 -Action Link     # Junction -> _forever_\Interface\AddOns\GlorenUI
.\scripts\deploy.ps1 -Action Unlink   # Вимкнути Junction перед оновленням через CurseForge App
.\scripts\deploy.ps1 -Action Status   # Перевірити поточний режим

# 4. Прив'язати GitHub і CurseForge Project ID (один раз)
.\scripts\setup-curseforge.ps1 -GitHubRepoUrl "https://github.com/<user>/GlorenUI.git" -CurseProjectId "<ID>"

# 5. Запушити правки -> автобілд Alpha на CurseForge (або Beta/Release по тегу)
.\scripts\sync.ps1 -Message "feat: ..."
.\scripts\sync.ps1 -Release "0.1.0-beta.1"
.\scripts\sync.ps1 -Release "0.1.0"

# 6. Прочитати збережені ігрові логи діагностики та метрик власника (після /reload у грі)
.\scripts\read-logs.ps1 -ShowTaintFile

# 7. Зібрати локальний .zip для ручного завантаження на CurseForge
.\scripts\package.ps1 -Version 0.1.0
```
