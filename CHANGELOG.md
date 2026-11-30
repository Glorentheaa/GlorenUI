# Changelog

Усі помітні зміни в проєкті **GlorenUI** документуються у цьому файлі.

## [Unreleased]

### Added
- Головне вікно налаштувань **GlorenUI** у стилі Blizzard (`ButtonFrameTemplate` + `InsetFrameTemplate`) зі стартовою інформаційною сторінкою (`Overview`) та розділами:
  - `Interface` / `Інтерфейс`
  - `Bars & Keybinds` / `Бари і хоткеї`
  - `Move & Drop` / `Мув та дроп`
  - `Button Group` / `Група кнопок`
  - `Party & Raid Frames` / `Паті та рейд фрейми`
  - `Nameplates` / `Неймплейти`
  - `Bags` / `Сумки`
  - `Auction` / `Аукціон`
  - `Diagnostics & Log` / `Діагностика та лог` (тільки для власника/розробника)
- Перетягувана кнопка **GlorenUI** на мінімапі (`UI/MinimapButton.lua`) із підтримкою ЛКМ (відкрити вікно), ПКМ для власника (відкрити Діагностику), перетягування по колу мінімапи та перемикача видимості (`/glorenui minimap`).
- Внутрішня система локалізації (`Locales/Locale.lua`, `enUS.lua`, `ukUA.lua`): англійська за замовчуванням + живий перемикач на українську без `/reload`.
- Автоматичне визначення рівня доступу `OWNER` для персонажа `Glorenthea` (плюс режим попереднього перегляду користувача `/glorenui dev off`).
- Додано файл правил роботи над проєктом [PROJECT_RULES.md](PROJECT_RULES.md).
- Розширено аудит XML-шаблонів у діагностиці (`ButtonFrameTemplate`, `InsetFrameTemplate`, `UIPanelScrollFrameTemplate`).

### Changed
- Розділ `Diagnostics & Log` інтегровано безпосередньо в головне вікно налаштувань (замість окремого вікна `UI/DiagnosticsWindow.lua`).
- Панель у стандартних налаштуваннях Blizzard (`Options → AddOns → GlorenUI`) тепер відкриває головне вікно `GlorenUI`.
- Основна слеш-команда: `/glorenui` (з аліасом `/gloren`).

## [0.1.0-alpha] - 2026-11-30

### Added
- Базова структура аддона для World of Warcraft: Forever (`Interface: 16001`, рушій `12.0` / Midnight).
- Ядро подій (`xpcall` + `debugstack`), `SavedVariables` (`GlorenUIDB`, `GlorenUICharDB`, `GlorenUIDiagLog`), хелпери `Secret Values` (`ns.IsSecret`, `ns.SafeValue`).
- Модуль діагностики (Watchdog оновлень WoW, API Audit, відлов помилок і taint-блокувань) та модуль метрик власника (`C_AddOnProfiler`, пам’ять, FPS, пінг, таймінги завантаження/подій).
- Пайплайн синхронізації GitHub Actions → CurseForge (`BigWigsMods/packager@v2`, Project ID `1842466`) та локальні PowerShell-скрипти розробки (`setup-tools`, `check`, `deploy`, `sync`, `read-logs`, `package`).
