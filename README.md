# Transmog Route Planner

**Українська** | [English](#english)

Аддон для World of Warcraft Retail (12.1.7), схожий на Mount Route Planner, тільки для трансмогу.
Показує сети, яких речей у сеті бракує, звідки кожна річ береться, і веде туди маршрутом.

## Автономність і необов'язкові інтеграції

Аддон повністю автономний: для встановлення потрібна лише тека `TransmogRoutePlanner`. Покрокова
навігація FarstriderLib і дані про місця отримання речей уже всередині збірки. Жоден інший аддон не є
обов'язковим.

| Компонент | Що дає | Стан у збірці |
|---|---|---|
| [FarstriderLib](https://www.curseforge.com/wow/addons/farstriderlib) + [FarstriderLib Data](https://www.curseforge.com/wow/addons/farstriderlib-data) | повний покроковий маршрут через портали, польоти, кораблі та інші сполучення | вбудовано в `Libs/FarstriderLib` і `Libs/FarstriderLibData` (версія 1.4.2, дані Standard для Retail); не потребує встановлених аддонів |
| [AllTheThings](https://www.curseforge.com/wow/addons/all-the-things) | координати вендорів, квестодавців і зон | вбудована копія в `Data/AllTheThings.lua`, доповнена даними з локального AllTheThings 5.5.9 |
| [TomTom](https://www.curseforge.com/wow/addons/tomtom) | додаткова стрілка TomTom до цілі | необов'язковий зовнішній аддон; без нього працюють стандартна мітка на мапі та стрілка гри |

Між рядками таблиці немає прихованих залежностей: без TomTom і без встановленого AllTheThings
маршрути, підказки та координати працюють із вбудованих компонентів. Якщо AllTheThings усе-таки
встановлено, його свіжіші дані мають пріоритет. Якщо встановлено TomTom, він додатково показує свою
стрілку; без нього гра показує власну навігацію.

## Налаштування

Кнопка *Options* у вікні аддона:

- **Blizzard arrow and map pin**: стандартна мітка на мапі та стрілка гри на екрані разом із TomTom. Типово вимкнено. Без TomTom вони працюють завжди. Стрілку показує сама гра, тому в налаштуваннях гри має бути увімкнена внутрішньоігрова навігація (In Game Navigation).
- **Bundled AllTheThings locations**: використовувати вбудовані координати з бази AllTheThings. Типово увімкнено.

## Можливості

- Список сетів (своїх класів або всіх) з пошуком, лічильником зібраного і фільтром «сховати зібрані».
- Окремі речі, не лише сетові: у меню перегляду обираєш слот (шоломи, плечі, нагрудники...) або тип зброї (мечі, луки, посохи...), і список показує всі вигляди, які зараз можна отримати (так само, як стандартна колекція), з позначкою, чи є вони в тебе, та джерелами й маршрутом, як для речей сету.
- Фільтр за доповненням і за типом броні (тканина, шкіра, кольчуга, лати) для сетів і окремих речей.
- Фільтр і сортування за джерелом: PvE / PvP, рейди, данжі, квести, вендори, світовий дроп, досягнення, професії, Trading Post. PvP визначається за назвою PvP-сету (Gladiator, Combatant, Honor...), бо окремої позначки Blizzard не дає.
- Сортування: за доповненням (новіші або старіші спершу), за назвою, або «найменше бракує» (майже зібрані сети вгорі).
- Модель персонажа в сеті; Ctrl-клік по речі приміряє її, Shift-клік вставляє лінк у чат.
- Клік по речі показує всі способи її отримати, зокрема інші речі з тим самим виглядом (будь-яка з них зараховує слот):
  - **дроп із данжа чи рейду**: інстанс, бос і складності, кнопка *Route* веде до входу;
  - **вендор**: NPC і зона, маршрут до вендора;
  - **квест**: квест, квестодавець і зона, маршрут до NPC.
- Маршрут із поточним кроком у віконці: вбудована FarstriderLib будує покроковий шлях (портали, польоти, камінь повернення тощо), а стандартні мітка й стрілка Blizzard ведуть до кожного кроку. Якщо встановлено [TomTom](https://www.curseforge.com/wow/addons/tomtom), його стрілку можна показувати додатково або замість стрілки Blizzard.
- Кнопка *Collections* відкриває стандартну колекцію образів.
- Посилання на Wowhead для кожної речі.

## Звідки дані

Сети, речі, джерела, дроп з босів і входи в підземелля беруться з API Blizzard
(`C_TransmogSets`, `C_TransmogCollection`, Encounter Journal).

Blizzard не дає координат вендорів і квестодавців, тому аддон **запам'ятовує їх сам**: досить один раз
відкрити вікно вендора або квест з нагородою-трансмогом. Ці дані спільні для всього акаунта (`TMRP_DB`).

Місця, яких аддон ще не вивчив, беруться з бази [AllTheThings](https://www.curseforge.com/wow/addons/all-the-things): з установленого аддона, а якщо його немає, то з вбудованої копії (`Data/AllTheThings.lua`, лише координати джерел). Вбудована копія вже містить дані, тож установлювати AllTheThings не потрібно.

Для речей рейдових сетів, які падають з токенів, Blizzard не дає даних про дроп. Тоді рейд береться з самого сету, і маршрут веде до його входу.

## Команди

- `/tmrp` відкриває вікно. Також є кнопка на мінікарті (лівий клік відкриває, правий зупиняє маршрут, перетягуванням переміщується, працює і з квадратною мінікартою ElvUI) і пункт у меню аддонів.
- `/tmrp minimap` ховає або показує кнопку на мінікарті.
- `/tmrp item <Shift-клік по речі>` показує, де взяти будь-яку річ.
- `/tmrp stop` зупиняє маршрут.

## Встановлення

Скопіюй папку `TransmogRoutePlanner` в `World of Warcraft\_retail_\Interface\AddOns\` і перезавантаж гру.
Інші аддони не потрібні: усе необхідне для маршрутів і координат уже в теці аддона.

## Обмеження версії 0.1

- Вендори й квести без вивченої локації (і яких немає в базі AllTheThings) показуються без маршруту (є посилання на Wowhead).
- Для ланцюжків квестів початок ланцюжка не визначається.
- Інтерфейс англійською: стандартні шрифти enUS-клієнта не мають кирилиці.

---

## English

A World of Warcraft Retail (12.1.7) addon in the spirit of Mount Route Planner, but for transmog.
It lists transmog sets, shows which pieces you are missing and where each one comes from, and routes you there.

### Self-contained design and optional integrations

The addon is self-contained: install only the `TransmogRoutePlanner` folder. FarstriderLib's step-by-step
navigation and the source-location data ship inside the build. No other addon is required.

| Component | What it provides | Status in this build |
|---|---|---|
| [FarstriderLib](https://www.curseforge.com/wow/addons/farstriderlib) + [FarstriderLib Data](https://www.curseforge.com/wow/addons/farstriderlib-data) | full step-by-step travel through portals, flights, boats and other connections | embedded in `Libs/FarstriderLib` and `Libs/FarstriderLibData` (runtime 1.4.2, Standard Retail graph); needs no installed addons |
| [AllTheThings](https://www.curseforge.com/wow/addons/all-the-things) | vendor, quest giver and zone coordinates | bundled copy in `Data/AllTheThings.lua`, refreshed with data from a local AllTheThings 5.5.9 |
| [TomTom](https://www.curseforge.com/wow/addons/tomtom) | an additional TomTom arrow to the target | optional external addon; without it the native map pin and game arrow are used |

There are no hidden dependencies: routes, step hints and coordinates work from the embedded components
without TomTom or an installed AllTheThings. If AllTheThings is installed, its fresher data takes priority.
If TomTom is installed, it can show its own arrow as an addition; otherwise the game's navigation is used.

### Options

The *Options* button in the addon window:

- **Blizzard arrow and map pin**: the game's own map pin and on-screen arrow, next to TomTom. Off by default. Without TomTom they are always used. The game draws the arrow, so In Game Navigation has to be on in the game settings.
- **Bundled AllTheThings locations**: use the bundled coordinates from the AllTheThings database. On by default.

### Features

- Set browser (your class or all classes) with search, collected counter and a "hide completed" filter.
- Individual items, not only set pieces: pick a slot (head, shoulder, chest...) or a weapon type (swords, bows, staves...) in the view menu to list every appearance that can currently be obtained (the same list as the default collection), collected or not, with sources and routes.
- Filter by expansion and by armor type (cloth, leather, mail, plate) for sets and items.
- Filter and sort by source: PvE / PvP, raids, dungeons, quests, vendors, world drops, achievements, professions, Trading Post. PvP is detected from PvP set names (Gladiator, Combatant, Honor...), as Blizzard has no PvP flag.
- Sorting: by expansion (newest or oldest first), by name, or "fewest missing first".
- Character model wearing the set; Ctrl-click a piece to try it on, Shift-click to link it.
- Click a piece to see every way to get it, including other items that share the appearance:
  - **dungeon/raid drop**: instance, boss and difficulties; *Route* leads to the entrance;
  - **vendor**: NPC and zone, routed to the vendor;
  - **quest**: quest, quest giver and zone, routed to the NPC.
- Routes with the current step in a small window: the bundled FarstriderLib builds a step-by-step route (portals, flights, hearthstone and more), and the native Blizzard pin and arrow lead to each step. If [TomTom](https://www.curseforge.com/wow/addons/tomtom) is installed, its arrow can be shown alongside or instead of the Blizzard arrow.
- *Collections* button opens the default appearance collection.
- Wowhead link for every item.

### Data

Sets, items, sources, boss drops and dungeon entrances come from the
Blizzard API (`C_TransmogSets`, `C_TransmogCollection`, Encounter Journal).

Blizzard exposes no vendor or quest giver coordinates, so the addon **learns them**: open a vendor window or a
quest with a transmog reward once and the location is stored account-wide (`TMRP_DB`).

Places the addon has not learned yet come from the [AllTheThings](https://www.curseforge.com/wow/addons/all-the-things) database: from the installed addon, or else from the bundled copy (`Data/AllTheThings.lua`, source coordinates only). The bundled copy already contains data, so installing AllTheThings is optional.

Raid tier pieces that come from tokens have no Blizzard drop data; the raid is then taken from the set itself and the route leads to its entrance.

### Commands

- `/tmrp` toggles the window. There is also a minimap button (left-click opens, right-click stops the route, drag to move; works with square minimaps such as ElvUI) and an addon compartment entry.
- `/tmrp minimap` hides or shows the minimap button.
- `/tmrp item <shift-click item>` shows where to get any item.
- `/tmrp stop` stops the current route.

### Limitations in 0.1

- Vendors and quests that were never visited (and are not in AllTheThings) have no route yet (a Wowhead link is shown).
- Quest chain start zones are not resolved.
- English UI only.

## Development

- `python tools/test_addon.py` checks routing, options, bundled libraries and data in a stubbed Lua 5.1 (needs `pip install lupa`).
- `python tools/test_embedded_navigation.py` builds the bundled Retail navigation graph and asks the embedded Farstrider API for a real route.
- `python tools/build_att_data.py <commit>` rebuilds `Data/AllTheThings.lua` from an AllTheThings commit.
- `python tools/build_att_data.py --local "<path to AllTheThings>" --merge-existing` refreshes the bundled coordinates from an installed AllTheThings and keeps older bundled placements.

## Ліцензування та подяки / License and credits

### Українською

Оригінальний код TransmogRoutePlanner, Copyright (c) 2026 kosalex90, доступний за ліцензією MIT — повний текст у [LICENSE-MIT.txt](LICENSE-MIT.txt).

Ця автономна збірка містить FarstriderLib і FarstriderLibData, Copyright Savi, Deathwing, під GNU GPLv3. Тому комбінований пакет поширюється за GNU GPLv3; повний текст ліцензії — у [LICENSE](LICENSE), а самі вбудовані бібліотеки зберігають власні копії тексту в теках `Libs/FarstriderLib` і `Libs/FarstriderLibData`. Оригінальний код аддона й надалі доступний також на умовах MIT. Невеликі зміни для ізоляції простору імен описано в [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Вбудовані координати походять з [AllTheThings](https://github.com/ATTWoWAddon/AllTheThings), Copyright (c) 2026 AllTheThings WoW Addon, ліцензія MIT ([текст](Data/AllTheThings-LICENSE.txt)). Дякуємо команді AllTheThings і всім учасникам.

Повний відповідний вихідний код комбінованої збірки міститься в цьому архіві: Lua-файли є одночасно виконуваним кодом і джерелом. TomTom не входить до збірки: він необов'язковий і залишається під All Rights Reserved.

### English

The original TransmogRoutePlanner code, Copyright (c) 2026 kosalex90, is available under the MIT License — see the full text in [LICENSE-MIT.txt](LICENSE-MIT.txt).

This self-contained distribution bundles FarstriderLib and FarstriderLibData, Copyright Savi, Deathwing, under GNU GPLv3. The combined package is therefore conveyed under GNU GPLv3; the full licence text is in [LICENSE](LICENSE), and the embedded libraries keep their own copies in `Libs/FarstriderLib` and `Libs/FarstriderLibData`. The addon's original code remains available under MIT as well. The small namespace-isolation changes are described in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

The bundled locations come from [AllTheThings](https://github.com/ATTWoWAddon/AllTheThings), Copyright (c) 2026 AllTheThings WoW Addon, MIT License ([text](Data/AllTheThings-LICENSE.txt)). Thanks to the AllTheThings team and contributors for collecting them.

The complete corresponding source of the combined distribution is included in the archive: the Lua files are both the executable code and its source. TomTom is not bundled: it is optional and remains All Rights Reserved.
