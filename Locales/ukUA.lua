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

    -- Сторінки модулів
    MOD_ENABLE_LABEL = "Увімкнути цей модуль",
    MOD_PLANNED_TITLE = "Запланований функціонал",
    MOD_HINT_SOON = "Детальні параметри цього модуля з’являтимуться тут у міру його розробки.",

    MOD_INTERFACE_TITLE = "Інтерфейс",
    MOD_INTERFACE_DESC = "Загальне візуальне оформлення, шрифти, стиль панелей, "
        .. "покращений чат і вікна приватних повідомлень.",
    MOD_INTERFACE_ITEMS = "- Єдиний стиль у дусі Blizzard, шрифти та текстури барів\n"
        .. "- Гнучкі налаштування чату, копіювання повідомлень і посилань\n"
        .. "- Окремі вікна для приватних повідомлень (у стилі WIM)",

    MOD_BARS_TITLE = "Бари і хоткеї",
    MOD_BARS_DESC = "Налаштування панелей дій, перемикання сторінок, видимості та швидке призначення клавіш.",
    MOD_BARS_ITEMS = "- Гнучке розташування, розмір, рядки та прозорість барів\n"
        .. "- Захищені state-драйвери, сумісні з Forever 16001\n"
        .. "- Швидке призначення біндів наведенням миші та профілі",

    MOD_MOVEDROP_TITLE = "Мув та дроп",
    MOD_MOVEDROP_DESC = "Перетягування та запам’ятовування позицій стандартних ігрових вікон Blizzard.",
    MOD_MOVEDROP_ITEMS = "- Плавне переміщення будь-яких вікон інтерфейсу гри\n"
        .. "- Збереження позиції на сесію або постійно\n"
        .. "- Захист від помилок під час бою (Combat Lockdown)",

    MOD_BUTTONGROUP_TITLE = "Група кнопок",
    MOD_BUTTONGROUP_DESC = "Об’єднання кнопок усіх аддонів на мінімапі в одну акуратну розкривну кнопку.",
    MOD_BUTTONGROUP_ITEMS = "- Автоматичний збір іконок аддонів навколо мінімапи\n"
        .. "- Акуратна панель-сітка по кліку на одну кнопку\n"
        .. "- Список винятків для окремих іконок",

    MOD_PARTYRAID_TITLE = "Паті та рейд фрейми",
    MOD_PARTYRAID_DESC = "Зручні паті/рейд фрейми з клік-каст біндами мишкою для хілінгу та підтримкою Secret Values.",
    MOD_PARTYRAID_ITEMS = "- Компактні налаштовувані фрейми групи та рейду\n"
        .. "- Додаткові бінди мишкою (ЛКМ/ПКМ/СКМ + модифікатори) для хілінгу\n"
        .. "- Повна сумісність із системою Secret Values (12.0 / Forever)",

    MOD_NAMEPLATES_TITLE = "Неймплейти",
    MOD_NAMEPLATES_DESC = "Сучасні ворожі та дружні неймплейти з кастбарами, підсвіткою цілі й індикаторами аур.",
    MOD_NAMEPLATES_ITEMS = "- Чіткі смуги здоров’я, підсвітка поточної цілі та читабельні імена\n"
        .. "- Кастбари з індикацією переривання заклинань\n"
        .. "- Безпечна робота через нативні C_NamePlate та C_UnitAuras",

    MOD_BAGS_TITLE = "Сумки",
    MOD_BAGS_DESC = "Зручні об’єднані сумки та банк із пошуком, сортуванням і групуванням предметів.",
    MOD_BAGS_ITEMS = "- Єдине вікно сумок та банку в стилі Blizzard\n"
        .. "- Швидкий пошук предметів, підсвітка якості та вільних слотів\n"
        .. "- Робота на сучасних API C_Container та C_Item",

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

    -- Кнопка мінімапи та стандартні налаштування Blizzard
    MINIMAP_TT_TITLE = "GlorenUI",
    MINIMAP_TT_LEFT = "ЛКМ: Відкрити налаштування GlorenUI",
    MINIMAP_TT_RIGHT_OWNER = "ПКМ: Відкрити Діагностику та лог (Власник)",
    MINIMAP_TT_DRAG = "Перетягування: Змінити позицію на мінімапі",
    BLIZZ_SETTINGS_DESC = "GlorenUI використовує власне вікно налаштувань у стилі Blizzard.",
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
