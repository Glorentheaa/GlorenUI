# Правила роботи над проєктом GlorenUI

Цей документ визначає стандарти архітектури, коду, локалізації, безпеки та релізів для аддона **GlorenUI** (World of Warcraft: Forever).

---

## 1. Цільова платформа та сумісність із рушієм

- **Гра:** World of Warcraft: Forever (`_forever_`, flavor `wowf`, `Interface: 16001`).
- **Мова:** строго **Lua 5.1** (не використовувати конструкції Lua 5.2+: `goto`, `table.unpack`, додаткові аргументи в `xpcall(fn, err, ...)`).
- **Сучасні API замість Classic-глобалів:** використовувати `C_AddOns`, `C_Item`, `C_Spell`, `C_Container`, `C_UnitAuras`, `C_NamePlate`, `C_ActionBar`, `C_ClickBindings`, `C_Map`, `C_ChatInfo`, `C_Traits`, `C_Timer`, `Settings`.
- **Перевірка клієнта:** ніколи не перевіряти версію через `interface >= 100000` (у Forever це `16001`). Використовувати `ns.client.isForever`.
- **Midnight / 12.0 Secret Values:** будь-які значення з бойових або захищених API перевіряти через `ns.IsSecret(val)` / `ns.SafeValue(val, fallback)`. Не виконувати арифметику або порівняння над secret-значеннями.
- **Combat Lockdown:** не створювати, не переміщати, не ховати і не змінювати розмір захищених фреймів під час `InCombatLockdown()`.

---

## 2. Архітектура та структура файлів

| Папка | Призначення |
|---|---|
| `Core/` | Ядро аддона (`Init`, `Events`, `Database`, `Access`, `Diagnostics`, `Metrics`, `Main`) |
| `Locales/` | Локалізація (`Locale.lua`, `enUS.lua`, `ukUA.lua`) |
| `UI/` | Загальний інтерфейс налаштувань, кнопка мінімапи, спільні віджети |
| `Modules/` | Незалежні функціональні модулі (`Interface`, `Bars`, `MoveDrop`, `ButtonGroup`, `PartyRaid`, `Nameplates`, `Bags`, `Auction`) |
| `Media/` | Власні текстури, іконки та шрифти (якщо додаються) |
| `docs/` | Технічна документація розробника (не потрапляє в архів CurseForge) |
| `scripts/` | Скрипти перевірки, деплою, логів і пакування (не потрапляють у CurseForge) |

### Вимоги до кожного нового модуля
1. Кожен модуль може бути увімкнений/вимкнений окремо через `GlorenUIDB.modules.<moduleKey>.enabled`.
2. Ініціалізація та критичні обробники викликаються через `ns:SafeCall(...)` та `ns:RegisterEvent(...)` / `ns:RegisterSafeEvent(...)`.
3. Модуль реєструє власні перевірки залежних API у `ns.Diagnostics:RegisterCheck(...)`, щоб Watchdog миттєво підсвічував поломки після оновлень WoW.
4. Замір часу завантаження реєструється через `ns.Metrics:MarkBoot(...)`.

---

## 3. Дизайн інтерфейсу (Blizzard-стиль)

- Візуальна мова має відповідати стандартному інтерфейсу Blizzard:
  - Нативні шаблони (`ButtonFrameTemplate`, `InsetFrameTemplate`, `UICheckButtonTemplate`, `UIPanelButtonTemplate`, `UIPanelScrollFrameTemplate`, `BackdropTemplate`).
  - Стандартні шрифтові об’єкти Blizzard (`GameFontNormalLarge`, `GameFontNormal`, `GameFontHighlight`, `GameFontHighlightSmall`, `ChatFontSmall`).
  - Підтримка закриття клавішею `Esc` (`UISpecialFrames`) і заборона відкриття налаштувань під час бою.

---

## 4. Локалізація

- **Мова за замовчуванням:** англійська (`enUS`).
- **Додаткова внутрішня мова:** українська (`ukUA`), перемикається наживо без `/reload`.
- **Правило:** жодних захардкоджених видимих текстів у UI — кожен рядок додається одразу в обидва файли: [Locales/enUS.lua](Locales/enUS.lua) та [Locales/ukUA.lua](Locales/ukUA.lua).

---

## 5. Рівні доступу (`USER` vs `OWNER`)

- **Звичайний користувач (`USER`):** бачить тільки чисті користувацькі налаштування та команди (`/glorenui`, `/glorenui reset`, `/glorenui minimap`, `/glorenui lang`).
- **Власник / розробник (`OWNER`):** автоматично вмикається для персонажа `Glorenthea`, локальних dev-збірок або через приховану команду `/glorenui dev on`.
- Розділ **«Діагностика та лог»**, збір метрик (`GlorenUIDiagLog`) і технічні слеш-команди мають бути повністю приховані в режимі `USER` і не створювати навантаження для звичайних гравців.

---

## 6. Політика Blizzard та CurseForge

- Аддон і весь його функціонал на 100% безкоштовні, з відкритим і читабельним кодом.
- Жодних платних функцій, paywall, реклами чи запитів донатів усередині гри.
- Жодної бойової автоматизації або обходу обмежень клієнта.

---

## 7. Процес внесення змін, лог змін та релізи

1. **Обов’язкове оновлення [CHANGELOG.md](CHANGELOG.md):** кожна значуща зміна, нова функція або виправлення багу фіксується в `CHANGELOG.md` (секція `[Unreleased]` → переноситься в номер версії при релізі).
2. **Обов’язкова перевірка перед комітом:**
   ```powershell
   .\scripts\check.ps1
   ```
   Має проходити з **0 помилок і 0 попереджень** (`GlorenUI.toc`, `StyLua`, `Luacheck`).
3. **Формат комітів (Conventional Commits):**
   - `feat:` — новий функціонал / модуль
   - `fix:` — виправлення помилки
   - `ui:` — візуальні правки інтерфейсу
   - `perf:` — оптимізація продуктивності
   - `docs:` — документація / правила / changelog
   - `chore:` — інфраструктура, CI, конфігурація
4. **Публікація:**
   - Пуш у `main` (`.\scripts\sync.ps1 -Message "..."`) → автоматична **Alpha**-збірка на CurseForge.
   - Тег `vX.Y.Z-beta.N` / `vX.Y.Z` (`.\scripts\sync.ps1 -Release "0.1.0"`) → публікація **Beta / Release** на CurseForge та GitHub Releases.
5. **Оновлення інтерфейсу гри:** коли Blizzard піднімає Interface у WoW Forever, Watchdog у `Diagnostics` підсвічує невідповідність — перевіряємо API Audit, оновлюємо `## Interface:` у `GlorenUI.toc` та `ns.EXPECTED_INTERFACE` у `Core/Init.lua`.
