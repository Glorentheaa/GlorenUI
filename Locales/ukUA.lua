local _, ns = ...

ns.Locales.ukUA = {
    -- Загальні
    ADDON_TITLE = "GlorenUI",
    ADDON_SUBTITLE = "Модульний інтерфейс для World of Warcraft: Forever",
    VERSION_LABEL = "Версія",
    CLIENT_LABEL = "Клієнт WoW",
    INTERFACE_LABEL = "Interface",
    ACCESS_LABEL = "Доступ",
    ACCESS_OWNER = "Розробник / Власник",
    ACCESS_USER = "Користувач",
    ENABLED = "Увімкнено",
    DISABLED = "Вимкнено",
    STATUS_PLANNED = "Готовий до реалізації",
    STATUS_ACTIVE = "Активний",

    -- Розділи навігації
    NAV_OVERVIEW = "Огляд",
    NAV_INTERFACE = "Інтерфейс",
    NAV_BARS = "Бари і хоткеї",
    NAV_MOVEDROP = "Мув та дроп",
    NAV_BUTTONGROUP = "Група кнопок",
    NAV_PARTYRAID = "Паті та рейд фрейми",
    NAV_NAMEPLATES = "Неймплейти",
    NAV_BAGS = "Сумки",
    NAV_AUCTION = "Аукціон",
    NAV_DIAGNOSTICS = "Діагностика та лог",

    -- Стартова інформаційна сторінка
    OVERVIEW_HEADING = "Ласкаво просимо до GlorenUI",
    OVERVIEW_DESC = "GlorenUI — модульний інтерфейсний аддон, створений спеціально для World of Warcraft: Forever "
        .. "(рушій 12.0 / Interface 16001). Обери потрібний розділ ліворуч для налаштування модулів.",
    OVERVIEW_GENERAL_SETTINGS = "Основні налаштування",
    OVERVIEW_LANGUAGE = "Мова аддона",
    OVERVIEW_ENABLE_ADDON = "Увімкнути GlorenUI",
    OVERVIEW_ENABLE_ADDON_TT = "Головний перемикач роботи аддона GlorenUI.",
    OVERVIEW_MINIMAP_BTN = "Показувати кнопку на мінімапі",
    OVERVIEW_MINIMAP_BTN_TT = "Відображати перетягувану кнопку GlorenUI на краю мінімапи.",
    OVERVIEW_LOGIN_MSG = "Показувати повідомлення при вході",
    OVERVIEW_LOGIN_MSG_TT = "Виводити короткий статус GlorenUI в чат після входу в гру.",
    OVERVIEW_MODULES_TITLE = "Огляд модулів",
    OVERVIEW_RESET_BTN = "Скинути налаштування",
    OVERVIEW_RESET_DONE = "Налаштування скинуто до стандартних.",
    OVERVIEW_COMMANDS_HINT = "Підказка: відкрити це вікно можна командою /glorenui або кліком по кнопці на мінімапі.",

    -- Спільні рядки модулів
    MOD_ENABLE_LABEL = "Увімкнути цей модуль",
    MOD_PLANNED_TITLE = "Запланований функціонал",
    MOD_HINT_SOON = "Детальні параметри цього модуля з’являтимуться тут у міру його розробки.",

    -- Інтерфейс (Мінімапа + Чат + Приватні повідомлення)
    MOD_INTERFACE_TITLE = "Інтерфейс",
    MOD_INTERFACE_DESC = "Сучасне налаштування ігрового інтерфейсу: форма та розмір мінімапи, "
        .. "розширений чат і окремі вікна з вкладками для приватних повідомлень.",
    MOD_INTERFACE_ITEMS = "- Вибір форми мінімапи (кругла або квадратна) та безпечне масштабування\n"
        .. "- Час повідомлень, кольори класів, короткі канали, копіювання посилань та чату\n"
        .. "- Вікно приватних повідомлень з вкладками та окремою кнопкою на мінімапі",

    IFACE_MINIMAP_TITLE = "1. Мінімапа",
    IFACE_MINIMAP_DESC = "Перемикання між стандартною круглою мапою та квадратною мінімапою, "
        .. "а також безпечне регулювання її розміру в розумних межах.",
    IFACE_MINIMAP_SHAPE = "Форма мінімапи",
    IFACE_MINIMAP_ROUND = "Кругла (стандартна)",
    IFACE_MINIMAP_SQUARE = "Квадратна",
    IFACE_MINIMAP_SCALE = "Розмір мінімапи",
    IFACE_MINIMAP_RESET = "Скинути мінімапу",
    IFACE_MINIMAP_COMBAT_DEFER = "Зміну розміру мінімапи відкладено до завершення бою.",

    IFACE_CHAT_TITLE = "2. Чат",
    IFACE_CHAT_DESC = "Зручне форматування повідомлень, клікабельні посилання, швидке копіювання тексту "
        .. "та комфортне керування прокруткою і полем введення.",
    IFACE_CHAT_ENABLE = "Увімкнути покращення чату",
    IFACE_CHAT_TIMESTAMPS = "Показувати час повідомлень",
    IFACE_CHAT_CLASS_COLORS = "Кольори класів для імен гравців",
    IFACE_CHAT_SHORT_CHANNELS = "Скорочувати назви каналів ([G], [P], [R], [1])",
    IFACE_CHAT_URLS = "Клікабельні URL-посилання (клік для копіювання)",
    IFACE_CHAT_COPY_BTN = "Кнопка копіювання тексту в основному чаті",
    IFACE_CHAT_WHEEL = "Прокрутка чату коліщатком миші",
    IFACE_CHAT_ALT_ARROWS = "Стрілки рухають курсор без затискання Alt",
    IFACE_CHAT_HIDE_BUTTONS = "Приховати бічні кнопки вікна чату",
    IFACE_CHAT_STICKY = "Запам’ятовувати останній канал вводу (sticky)",
    IFACE_CHAT_FADE = "Автоматично ховати старі повідомлення",
    IFACE_CHAT_EDITBOX_POS = "Позиція поля вводу",
    IFACE_CHAT_EDITBOX_BOTTOM = "Знизу",
    IFACE_CHAT_EDITBOX_TOP = "Зверху",
    IFACE_CHAT_FONT_SIZE = "Розмір шрифту чату",
    CHAT_COPY_DIALOG_TITLE = "Копіювання тексту чату",
    CHAT_URL_DIALOG_TITLE = "Копіювання посилання",
    CHAT_COPY_DIALOG_HINT = "Натисни Ctrl+C, щоб скопіювати виділений текст.",
    CHAT_COPY_BTN_TT = "Скопіювати останні повідомлення чату",
    CHAT_TT_NO_TARGET = "Для /tt обери дружнього гравця в ціль.",

    IFACE_WHISPER_TITLE = "3. Приватні повідомлення",
    IFACE_WHISPER_DESC = "Окреме вікно з вкладками для вхідних та вихідних приватних повідомлень, "
        .. "збереженням історії та власною кнопкою на мінімапі.",
    IFACE_WHISPER_ENABLE = "Увімкнути окреме вікно приватних повідомлень",
    IFACE_WHISPER_MINIMAP = "Показувати кнопку приватних повідомлень на мінімапі",
    IFACE_WHISPER_POP_RECV = "Відкривати вікно при новому вхідному повідомленні",
    IFACE_WHISPER_POP_SEND = "Відкривати вікно при надсиланні повідомлення",
    IFACE_WHISPER_COMBAT = "Не відкривати вікно автоматично під час бою",
    IFACE_WHISPER_HIDE_CHAT = "Приховувати приватні повідомлення із загального чату",
    IFACE_WHISPER_SOUND = "Звукове сповіщення про нове повідомлення",
    IFACE_WHISPER_HISTORY = "Зберігати історію листування між перезавантаженнями",
    IFACE_WHISPER_OPEN_BTN = "Відкрити чати",
    IFACE_WHISPER_CLEAR_BTN = "Очистити історію",
    IFACE_WHISPER_CLEARED = "Історію приватних повідомлень очищено.",

    WHISPER_WIN_TITLE = "Приватні повідомлення",
    WHISPER_NO_CHATS = "Поки немає активних діалогів.",
    WHISPER_REPLY_HINT = "Введи відповідь і натисни Enter...",
    WHISPER_BTN_INVITE = "Запросити",
    WHISPER_BTN_WHO = "Хто",
    WHISPER_BTN_COPY = "Копіювати",
    WHISPER_BTN_CLOSE_TAB = "Закрити вкладку",
    WHISPER_MENU_RECENT = "Останні діалоги",
    WHISPER_MENU_OPEN_WIN = "Відкрити вікно повідомлень",
    WHISPER_MENU_MARK_READ = "Позначити все прочитаним",
    WHISPER_MENU_CLEAR = "Очистити список останніх",
    WHISPER_MINIMAP_TT_TITLE = "Приватні повідомлення",
    WHISPER_MINIMAP_TT_UNREAD = "Непрочитаних повідомлень: %d",
    WHISPER_MINIMAP_TT_LEFT = "ЛКМ: Відкрити вікно повідомлень",
    WHISPER_MINIMAP_TT_RIGHT = "ПКМ: Меню останніх діалогів",
    WHISPER_MINIMAP_TT_DRAG = "Перетягування: Змінити позицію на мінімапі",

    -- Бари і хоткеї
    MOD_BARS_TITLE = "Бари і хоткеї",
    MOD_BARS_DESC = "Налаштування панелей дій, перемикання сторінок, видимості та швидке призначення клавіш.",
    MOD_BARS_ITEMS = "- Гнучке розташування, розмір, рядки та прозорість барів\n"
        .. "- Захищені state-драйвери, сумісні з Forever 16001\n"
        .. "- Швидке призначення біндів наведенням миші та профілі",

    -- Мув та дроп
    MOD_MOVEDROP_TITLE = "Мув та дроп",
    MOD_MOVEDROP_DESC = "Перетягування будь-яких стандартних ігрових вікон у зручне місце на екрані "
        .. "із запам’ятовуванням позицій та захистом під час бою.",
    MOD_MOVEDROP_ITEMS = "- Плавне перетягування вікон за саме вікно або заголовок\n"
        .. "- Збереження позиції після переміщення\n"
        .. "- Безпечна робота без помилок під час бою",
    MOVEDROP_REMEMBER = "Запам’ятовувати позиції переміщених вікон",
    MOVEDROP_CLAMP = "Не дозволяти вікнам виходити за межі екрана",
    MOVEDROP_RESET_BTN = "Скинути позиції вікон",
    MOVEDROP_RESET_DONE = "Збережені позиції вікон очищено. Відкрий вікна знову для стандартного розташування.",

    -- Група кнопок
    MOD_BUTTONGROUP_TITLE = "Група кнопок",
    MOD_BUTTONGROUP_DESC = "Збирає кнопки аддонів навколо мінімапи в одне акуратне спадне меню. "
        .. "Із затиснутим Shift можна змінювати порядок іконок, витягувати їх на край мінімапи "
        .. "або затягувати назад у спадне меню.",
    MOD_BUTTONGROUP_ITEMS = "- Автоматичний збір кнопок аддонів навколо мінімапи\n"
        .. "- Shift + Перетягування всередині меню для зміни порядку\n"
        .. "- Shift + Перетягування на край мінімапи або назад у меню",
    BTNGRP_COLUMNS = "Кнопок у рядку",
    BTNGRP_RESCAN_BTN = "Оновити список кнопок",
    BTNGRP_DOCK_ALL_BTN = "Зібрати всі в меню",
    BTNGRP_DOCK_DONE = "Усі винесені кнопки повернуто до спадного меню.",
    BTNGRP_DRAWER_EMPTY = "Зібраних кнопок аддонів немає",
    BTNGRP_DRAWER_HINT = "Shift + Перетягування: порядок, на мапу або назад",
    BTNGRP_TOGGLE_TT_TITLE = "Група кнопок аддонів",
    BTNGRP_TOGGLE_TT_COUNT = "Зібрано кнопок: %d",
    BTNGRP_TOGGLE_TT_LEFT = "ЛКМ: Відкрити / закрити спадне меню",
    BTNGRP_TOGGLE_TT_DRAG = "Перетягування: Змінити позицію на мінімапі",

    -- Паті та рейд фрейми
    MOD_PARTYRAID_TITLE = "Паті та рейд фрейми",
    MOD_PARTYRAID_DESC = "Зручні паті/рейд фрейми з клік-каст біндами мишкою для хілінгу та підтримкою Secret Values.",
    MOD_PARTYRAID_ITEMS = "- Компактні налаштовувані фрейми групи та рейду\n"
        .. "- Додаткові бінди мишкою (ЛКМ/ПКМ/СКМ + модифікатори) для хілінгу\n"
        .. "- Повна сумісність із системою Secret Values (12.0 / Forever)",

    -- Неймплейти
    MOD_NAMEPLATES_TITLE = "Неймплейти",
    MOD_NAMEPLATES_DESC = "Сучасні ворожі та дружні неймплейти з кастбарами, підсвіткою цілі й індикаторами аур.",
    MOD_NAMEPLATES_ITEMS = "- Чіткі смуги здоров’я, підсвітка поточної цілі та читабельні імена\n"
        .. "- Кастбари з індикацією переривання заклинань\n"
        .. "- Безпечна робота через нативні C_NamePlate та C_UnitAuras",

    -- Сумки
    MOD_BAGS_TITLE = "Сумки",
    MOD_BAGS_DESC = "Єдине сучасне вікно сумок та банку з розумними категоріями, сіткою, миттєвим пошуком, "
        .. "рамками якості, сортуванням та продажем хламу торговцю.",
    MOD_BAGS_ITEMS = "- Об’єднане вікно інвентарю та банку персонажа\n"
        .. "- Режим категорій або суцільної сітки слотів\n"
        .. "- Пошук, рівень предметів, сортування та кнопка продажу хламу",
    BAGS_VIEW_MODE = "Режим відображення",
    BAGS_VIEW_CATEGORY = "Категорії",
    BAGS_VIEW_SINGLE = "Суцільна сітка",
    BAGS_COLUMNS = "Слотів у рядку",
    BAGS_ICON_SIZE = "Розмір іконки слота",
    BAGS_SHOW_ILVL = "Показувати рівень предмета (iLvl)",
    BAGS_SHOW_QUALITY = "Показувати рамки якості предметів",
    BAGS_SHOW_JUNK = "Показувати монетку на хламі (Junk)",
    BAGS_SHOW_EMPTY = "Показувати плитку порожніх слотів",
    BAGS_RESET_POS_BTN = "Скинути позиції сумок і банку",
    BAGS_RESET_POS_DONE = "Позиції вікон сумок і банку скинуто.",
    BAGS_WIN_BAGS = "Сумки",
    BAGS_WIN_BANK = "Банк",
    BAGS_SEARCH_PLACEHOLDER = "Пошук предметів...",
    BAGS_BTN_SORT = "Сортувати",
    BAGS_BTN_BAGS = "Сумки",
    BAGS_BTN_SELL_JUNK = "Продати хлам",
    BAGS_BTN_SETTINGS_TT = "Відкрити налаштування сумок",
    BAGS_BTN_SORT_TT = "Впорядкувати предмети",
    BAGS_BTN_VIEW_TT = "Перемкнути між категоріями та сіткою",
    BAGS_BTN_BAGBAR_TT = "Показати / приховати панель сумок",
    BAGS_SOLD_JUNK = "Продано %d предмет(ів) хламу за %s.",
    BAGS_EMPTY_SLOTS = "Вільні слоти",
    BAGS_SLOTS_FREE = "Вільно: %d / %d",
    BAGS_CAT_NEW = "Нові предмети",
    BAGS_CAT_HEARTH = "Камінь повернення та інструменти",
    BAGS_CAT_QUEST = "Завдання",
    BAGS_CAT_CONSUMABLE = "Витратні матеріали",
    BAGS_CAT_EQUIPMENT = "Спорядження",
    BAGS_CAT_TRADE = "Реагенти та ремесло",
    BAGS_CAT_RECIPE = "Рецепти та самоцвіти",
    BAGS_CAT_MISC = "Різне",
    BAGS_CAT_JUNK = "Хлам",
    BAGS_COMBAT_DEFER = "Сітку слотів буде оновлено після завершення бою.",

    -- Аукціон
    MOD_AUCTION_TITLE = "Аукціон",
    MOD_AUCTION_DESC = "Інструменти для зручнішої купівлі, швидкого виставлення лотів та контролю цін на аукціоні.",
    MOD_AUCTION_ITEMS = "- Швидке виставлення предметів і зручні списки покупок\n"
        .. "- Збережені обрані пошукові запити\n"
        .. "- Підказки щодо цін у тултіпах предметів",

    -- Діагностика та лог (тільки для власника)
    DIAG_TITLE = "Діагностика та лог (Розробник)",
    DIAG_SUBTITLE = "Інструменти власника: відстеження оновлень WoW, аудит API, "
        .. "перехоплення помилок/taint і збір метрик.",
    DIAG_TAB_SUMMARY = "Зведення",
    DIAG_TAB_CHECKS = "API Аудит",
    DIAG_TAB_ERRORS = "Помилки / Taint",
    DIAG_TAB_METRICS = "Метрики",
    DIAG_TAB_LOG = "Лог",
    DIAG_OPT_DEBUG = "Детальні [DEBUG] повідомлення в чат",
    DIAG_OPT_UPDATES = "Сповіщати про оновлення WoW",
    DIAG_OPT_ISSUES = "Сповіщати про помилки та taint",
    DIAG_OPT_METRICS = "Записувати метрики власника в лог",
    DIAG_BTN_AUDIT = "Запустити аудит",
    DIAG_BTN_SNAPSHOT = "Знімок метрик",
    DIAG_BTN_SELECT = "Виділити все",
    DIAG_BTN_CLEAR = "Очистити лог",
    DIAG_BTN_PREVIEW = "Режим користувача",
    DIAG_COPY_HINT = "Звіт виділено — натисни Ctrl+C для копіювання.",
    DIAG_CLEARED = "Логи діагностики та метрики очищено.",
    DIAG_STATUS_SYNCED = "АКТУАЛЬНО",
    DIAG_STATUS_UPDATED = "ОНОВЛЕННЯ WOW",
    DIAG_STATUS_MISMATCH = "ІНШИЙ INTERFACE",

    -- Кнопка мінімапи та стандартні налаштування Blizzard (внутрішні вікна аддона)
    MINIMAP_TT_TITLE = "GlorenUI",
    MINIMAP_TT_LEFT = "ЛКМ: Відкрити налаштування GlorenUI",
    MINIMAP_TT_RIGHT_OWNER = "ПКМ: Відкрити Діагностику та лог (Власник)",
    MINIMAP_TT_DRAG = "Перетягування: Змінити позицію на мінімапі",
    BLIZZ_SETTINGS_DESC = "Внутрішні вікна налаштувань GlorenUI оформлені в стилі Blizzard.",
    BLIZZ_SETTINGS_OPEN_BTN = "Відкрити налаштування GlorenUI",

    -- Чат-повідомлення
    CHAT_COMBAT_LOCKED = "Неможливо відкрити налаштування під час бою.",
    CHAT_LOADED_USER = "v%s завантажено. Введи /glorenui або натисни кнопку на мінімапі.",
    CHAT_LOADED_OWNER = "v%s завантажено [OWNER] (Interface %d). Команди: /glorenui, /glorenui diag.",
    CHAT_HELP_USER = "Команди: /glorenui [config | reset | minimap]",
    CHAT_HELP_OWNER = "Команди (Owner): /glorenui "
        .. "[config | diag | audit | status | metrics | debug | clearlog | reset | dev off]",
    CHAT_OWNER_ON = "|cff00ff99Режим розробника (OWNER) УВІМКНЕНО.|r Розділ «Діагностика та лог» відкрито.",
    CHAT_OWNER_OFF = "|cffffcc00Режим перегляду користувача УВІМКНЕНО.|r Технічні інструменти приховано.",
}
