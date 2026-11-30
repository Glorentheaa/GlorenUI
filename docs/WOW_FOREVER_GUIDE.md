# Довідник розробника аддонів для World of Warcraft: Forever

Актуально для локального клієнта **`1.60.1.71139`** (`_forever_`, продукт `wowf`, внутрішня кодова назва **Camelot**, `Interface: 16001`).

---

## 1. Рушій та архітектура клієнта

| Параметр | Значення у WoW: Forever |
|---|---|
| Папка клієнта | `C:\Program Files (x86)\World of Warcraft\_forever_` |
| Product Flavor | `wowf` (кодова назва *Camelot*) |
| Interface у `.toc` | **`16001`** |
| Базовий рушій | Сучасний **12.0 / Midnight** (НЕ старий Classic 1.12/1.15!) |
| Мова скриптів | **Lua 5.1** (у пісочниці WoW — без `io`, `os`, `package`, `debug`) |
| UI-система | Сучасний `Settings` API, `Edit Mode`, `AddonCompartment`, `C_Traits` |

### Критичні відмінності API (на чому найчастіше ламаються аддони)

1. **Старі Classic-глобали видалені** — використовуй сучасні `C_*` простори імен:
   - `GetAddOnMetadata` → `C_AddOns.GetAddOnMetadata`
   - `GetItemInfo` → `C_Item.GetItemInfo`
   - `GetSpellInfo` → `C_Spell.GetSpellInfo`
   - `UnitAura` → `C_UnitAuras.GetAuraDataByIndex`
   - `GetContainerNumSlots` → `C_Container.GetContainerNumSlots`
   - Таланти та Legacy-дерево працюють через `C_Traits`, а `GetSpecialization()` відсутній.
2. **Пастка перевірки версії (`16001 < 100000`)**:
   - `select(4, GetBuildInfo())` повертає `16001`.
   - Retail-код виду `tocVersion >= 100000` помилково вважатиме Forever старим Classic!
   - Правильна перевірка Forever:
     ```lua
     local iface = select(4, GetBuildInfo())
     local isForever = iface >= 16000 and iface < 20000
     ```
3. **Система Secret Values (`12.0` / Midnight)**:
   - У бойових енкаунтерах, інстансах (підземелля/рейди/PvP) частина бойових даних повертається як непрозорі **Secret Values**.
   - З ними не можна виконувати арифметику, порівняння (`<`, `>`, `==`) або рядкові операції в Lua — це викликає помилку або taint.
   - У Forever-аддонах обов’язково перевіряй значення через `issecretvalue(v)` та `issecrettable(t)` (у `GlorenUI` для цього вже є `ns.IsSecret(val)` та `ns.SafeValue(val, fallback)`).
   - Для відображення бойових барів/таймерів передавай нативні об’єкти напряму у білі віджети Blizzard (`StatusBar`, `Cooldown`, `ColorCurve`, `Duration`), а не обчислюй логіку вручну.

---

## 2. Правила Blizzard та обмеження

1. **Політика Blizzard (UI Add-On Development Policy)**:
   - Аддон і весь його функціонал повинні бути **повністю безкоштовними** (заборонені платні версії, paywall-функції, платні профілі/дані).
   - Код має бути **відкритим і читабельним** (без обфускації).
   - Заборонена реклама та запити донатів **всередині клієнта гри** (посилання на сторінці CurseForge / GitHub дозволені).
2. **Бойові обмеження (`C_Secrets`, `C_RestrictedActions`, Combat Lockdown)**:
   - Не можна створювати, переміщати, змінювати розмір або приховувати `Protected` фрейми під час бою (`InCombatLockdown()`).
   - Заборонена автоматизація бою / ротаційні підказники на основі бойового логу.
   - Усередині інстансів обмежені аддон-до-аддона комунікації та парсинг бойового логу (CLEU).
   - **Безпечні напрямки для UI-аддона**: косметика та кастомізація фреймів, зручні панелі/навігація, QoL-утиліти, профілі, трекінг у відкритому світі, робота через офіційні API Blizzard.

---

## 3. Бібліотеки: що працює у WoW: Forever

Перевірено безпосередньо на актуальних аддонах у твоєму `_forever_\Interface\AddOns`:

| Бібліотека | Статус у Forever | Коли варто брати |
|---|---|---|
| **Нативний API Blizzard (`Settings`, `CreateFrame`, `C_Timer`)** | 100% нативно | Найкращий вибір для легкого, швидкого UI-аддона без зайвих залежностей (уже налаштовано в `GlorenUI`). |
| **LibStub + CallbackHandler-1.0** | Працює | База для підключення майже будь-яких сторонніх WoW-бібліотек. |
| **Ace3** (`AceAddon`, `AceDB`, `AceEvent`, `AceConsole`, `AceConfig`, `AceGUI`, `AceHook`, `AceTimer`) | Працює | Якщо потрібні складні профілі (`AceDB` з перемиканням профілів між персонажами), багато вкладок налаштувань або хуки. |
| **LibSharedMedia-3.0** | Працює | Для UI-аддонів, щоб користувач міг обирати шрифти/текстури статусбарів з інших аддонів (Details, ElvUI тощо). |
| **LibDataBroker-1.1 + LibDBIcon-1.0** | Працює | Кнопка на мінікарті (хоча сучасний `AddonCompartmentFunc` у `.toc` уже дає вбудовану кнопку біля мінікарти без бібліотек). |
| **LibDeflate** | Працює | Імпорт/експорт профілів у вигляді стиснутих рядків. |
| **HereBeDragons** | Працює | Робота з координатами карти та зонами. |

> Готові URL для `.pkgmeta` уже закоментовані у кореневому файлі `.pkgmeta` — достатньо розкоментувати потрібні бібліотеки.

---

## 4. Локальний цикл розробки й тестування в грі

1. **Підключити робочу папку через Junction**:
   ```powershell
   .\scripts\deploy.ps1 -Action Link
   ```
   (Зміни у `d:\GlorenUI` одразу бачить гра; відключити можна через `.\scripts\deploy.ps1 -Action Unlink` без видалення вихідного коду.)
2. **Увімкнути діагностику у WoW: Forever** (один раз у чаті гри):
   ```text
   /console scriptErrors 1
   ```
   За бажанням для відлову taint-конфліктів:
   ```text
   /console taintLog 1
   ```
   Логи taint зберігаються у `_forever_\Logs\taint.log`.
3. **Корисні вбудовані інструменти гри**:
   - `/reload` — перезавантажити UI після редагування `.lua` (нові файли, додані у `.toc`, потребують перезапуску клієнта або виходу на екран персонажів).
   - `/fstack` — інспектор фреймів під курсором (показує назви, рівні, якорі).
   - `/etrace` — живий монітор подій клієнта (`EventTrace`).
   - `/dump GlorenUI` — інспекція таблиці аддона в чаті.
   - `/api` — вбудована довідка API прямо у клієнті.
4. **Рекомендовані dev-аддони для тестування** (встанови через CurseForge App для версії *Forever*):
   - **BugGrabber + BugSack** (або **ForeverBugs**) — перехоплюють повні стектрейси Lua-помилок без спаму.
5. **Перевірка коду перед тестом / комітом**:
   ```powershell
   .\scripts\check.ps1            # TOC + luacheck + stylua --check
   .\scripts\check.ps1 -FixFormat # автоформатування StyLua
   ```

---

## 5. Публікація на CurseForge

### Перший реліз (вручну через сайт)
1. Створи проєкт на [authors.curseforge.com](https://authors.curseforge.com/) → Game: **World of Warcraft** → Category: UI / інша відповідна.
2. Скопіюй **Project ID** зі сторінки проєкту й впиши його в `GlorenUI.toc`:
   ```toc
   ## X-Curse-Project-ID: 1234567
   ```
3. Збери локальний архів:
   ```powershell
   .\scripts\package.ps1 -Version 0.1.0
   ```
4. Завантаж `dist/GlorenUI-0.1.0.zip` на CurseForge і вкажи підтримувану версію гри **WoW Forever (`1.60.1`)**.

### Автоматичні релізи (GitHub Actions + `BigWigsMods/packager@v2`)
Репозиторій вже містить `.pkgmeta` та `.github/workflows/release.yml` (packager `v2.7+` нативно підтримує Forever / `16001`, CurseForge game ID `88568`):
1. Опублікуй репозиторій на GitHub.
2. Згенеруй API-токен на CurseForge (`authors.curseforge.com` → API Tokens) і додай його у GitHub Secrets як **`CF_API_KEY`**.
3. Онови `CHANGELOG.md` і створи тег релізу:
   ```powershell
   git tag v0.1.0
   git push origin v0.1.0
   ```
   GitHub Actions автоматично підтягне бібліотеки з `.pkgmeta`, підставить версію у `@project-version@`, збере чистий `.zip` і викладе реліз одночасно на **CurseForge** та **GitHub Releases**.

---

## Корисні посилання
- Інтерактивна довідка API WoW Forever (`16001`): https://atraeau.github.io/WoW-Addons/
- BigWigs Packager (документація `.pkgmeta`): https://github.com/BigWigsMods/packager
