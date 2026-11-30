# Синхронізація GitHub ↔ CurseForge ↔ WoW: Forever

## Як працює ланцюжок оновлень

```text
Код у d:\GlorenUI
   │
   ├── (Режим А: Швидкий локальний тест — 2 сек)
   │     Junction → _forever_\Interface\AddOns\GlorenUI → /reload у грі
   │
   └── (Режим Б: Автосинхрон через GitHub → CurseForge App — ~1–5 хв)
         git push origin main (або .\scripts\sync.ps1)
           → GitHub Actions (BigWigsMods/packager@v2)
             → CurseForge (автоматично Alpha / Beta / Release під WoW Forever 16001)
               → CurseForge App → кнопка Update → /reload у грі
```

> **Важливо про два режими:**
> 1. **Не тримай одночасно активним локальний Junction і оновлення `GlorenUI` через CurseForge App!** Якщо `AddOns\GlorenUI` є Junction-посиланням на `d:\GlorenUI`, CurseForge App при оновленні може спробувати перезаписати чи видалити файли.
>    - Перед встановленням/оновленням через **CurseForge App** виконай: `.\scripts\deploy.ps1 -Action Unlink`
>    - Щоб повернутися в миттєвий локальний режим (без очікування CurseForge): `.\scripts\deploy.ps1 -Action Link`
> 2. **Перша модерація на CurseForge:** найперший завантажений файл нового проєкту на CurseForge проходить ручну перевірку модераторами (зазвичай від кількох годин до 1–2 днів). Після схвалення проєкту всі наступні Alpha/Beta/Release оновлення публікуються автоматично за ~1–15 хвилин.

---

## Одноразове налаштування (5 кроків)

### Крок 1. Створити репозиторій на GitHub
1. Відкрий [github.com/new](https://github.com/new) і створи репозиторій **`GlorenUI`** (публічний або приватний — обидва працюють із GitHub Actions і CurseForge; публічний рекомендується політикою Blizzard для відкритого коду).
2. Не додавай README/LICENSE при створенні (вони вже є в `d:\GlorenUI`).
3. Скопіюй URL репозиторію, наприклад: `https://github.com/Glorentheaa/GlorenUI.git`.

### Крок 2. Створити проєкт на CurseForge і отримати Project ID + API Token
1. Зайди на [authors.curseforge.com](https://authors.curseforge.com/) → **Create a Project** → **World of Warcraft** → **Addons**.
   - Назва: **GlorenUI**
   - Категорія: **UI & Media** (або **Compilation / UI**)
   - Ліцензія: **MIT License**
2. На сторінці створеного проєкту (справа в блоці *About Project*) скопіюй числовий **Project ID** (наприклад, `1234567`).
3. Створи API-токен: у профілі CurseForge Authors → **API Tokens** → **Generate Token** (назва напр. `GitHub Actions GlorenUI`) → скопіюй токен.

### Крок 3. Додати секрет `CF_API_TOKEN` у GitHub
1. Відкрий у своєму репозиторії GitHub: **Settings → Secrets and variables → Actions → New repository secret**.
2. Заповни:
   - **Name:** `CF_API_TOKEN`
   - **Secret:** вставлений API-токен із CurseForge.

### Крок 4. Прив’язати репозиторій і Project ID локально
Виконай одну команду (підставивши свої значення):
```powershell
.\scripts\setup-curseforge.ps1 -GitHubRepoUrl "https://github.com/Glorentheaa/GlorenUI.git" -CurseProjectId "1234567"
```
І зроби перший пуш:
```powershell
.\scripts\sync.ps1 -Message "chore: connect CurseForge project"
```
GitHub Actions автоматично збере архів (із `Interface: 16001` → WoW Forever `1.60.1`) і завантажить перший **Alpha**-білд на CurseForge. *(Якщо перший файл ще не пройде модерацію — можна також один раз залити `dist\GlorenUI-0.1.0.zip` через `.\scripts\package.ps1 -Version 0.1.0` вручну на сайті CurseForge.)*

### Крок 5. Налаштувати CurseForge App на комп’ютері
1. Відключи локальний Junction (щоб CurseForge App міг керувати папкою `GlorenUI`):
   ```powershell
   .\scripts\deploy.ps1 -Action Unlink
   ```
2. У **CurseForge App** вибери гру **World of Warcraft** → у випадаючому списку версій обери **Forever**.
3. Знайди і встанови **GlorenUI**.
4. Клацни правою кнопкою по **GlorenUI** → **Release Type** → обери **Alpha** (щоб CurseForge App одразу підхоплював кожен пуш у `main`).

---

## Щоденний процес після налаштування

- **Запушити правки і викласти Alpha на CurseForge:**
  ```powershell
  .\scripts\sync.ps1 -Message "feat: add minimap button collector"
  ```
  *(Скрипт сам прогонить `check.ps1`, зробить commit і push у `main` → GitHub Actions автоматично викладе Alpha на CurseForge.)*
- **Випустити Beta або Release (CurseForge + GitHub Releases):**
  ```powershell
  .\scripts\sync.ps1 -Release "0.1.0-beta.1"   # Beta
  .\scripts\sync.ps1 -Release "0.1.0"          # Release
  ```
- **Тимчасово перемкнутися на миттєвий локальний тест (2 секунди без CurseForge):**
  ```powershell
  .\scripts\deploy.ps1 -Action Link
  ```
- **Повернути керування CurseForge App:**
  ```powershell
  .\scripts\deploy.ps1 -Action Unlink
  ```
