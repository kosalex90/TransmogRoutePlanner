# Transmog Route Planner

**Українська** | [English](#english)

Аддон для World of Warcraft Retail (12.1.7), схожий на Mount Route Planner, тільки для трансмогу.
Показує сети, яких речей у сеті бракує, звідки кожна річ береться, і веде туди маршрутом.

## Необов'язкові аддони

Аддон працює сам. Ці аддони його доповнюють, встановлюються окремо (в комплект не входять):

| Аддон | Що дає | Без нього |
|---|---|---|
| [TomTom](https://www.curseforge.com/wow/addons/tomtom) | стрілка TomTom до цілі | мітка Blizzard на мапі та стрілка гри |
| [FarstriderLib](https://www.curseforge.com/wow/addons/farstriderlib) + [FarstriderLib Data](https://www.curseforge.com/wow/addons/farstriderlib-data) | повний покроковий маршрут через портали й польоти | наступний крок підказує навігація гри, якщо вона його знає |
| [AllTheThings](https://www.curseforge.com/wow/addons/all-the-things) | найсвіжіші координати вендорів, квестодавців і зон | вбудована копія цих координат, оновлюється разом з аддоном |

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
- Маршрут із поточним кроком у віконці: стрілка [TomTom](https://www.curseforge.com/wow/addons/tomtom) або стандартні мітка й стрілка Blizzard, чи все разом. З [FarstriderLib](https://www.curseforge.com/wow/addons/farstriderlib) маршрут покроковий (портали, польоти, камінь повернення).
- Кнопка *Collections* відкриває стандартну колекцію образів.
- Посилання на Wowhead для кожної речі.

## Звідки дані

Сети, речі, джерела, дроп з босів і входи в підземелля беруться з API Blizzard
(`C_TransmogSets`, `C_TransmogCollection`, Encounter Journal).

Blizzard не дає координат вендорів і квестодавців, тому аддон **запам'ятовує їх сам**: досить один раз
відкрити вікно вендора або квест з нагородою-трансмогом. Ці дані спільні для всього акаунта (`TMRP_DB`).

Місця, яких аддон ще не вивчив, беруться з бази [AllTheThings](https://www.curseforge.com/wow/addons/all-the-things): з установленого аддона, а якщо його немає, то з вбудованої копії (`Data/AllTheThings.lua`, лише координати джерел).

Для речей рейдових сетів, які падають з токенів, Blizzard не дає даних про дроп. Тоді рейд береться з самого сету, і маршрут веде до його входу.

## Команди

- `/tmrp` відкриває вікно. Також є кнопка на мінікарті (лівий клік відкриває, правий зупиняє маршрут, перетягуванням переміщується, працює і з квадратною мінікартою ElvUI) і пункт у меню аддонів.
- `/tmrp minimap` ховає або показує кнопку на мінікарті.
- `/tmrp item <Shift-клік по речі>` показує, де взяти будь-яку річ.
- `/tmrp stop` зупиняє маршрут.

## Встановлення

Скопіюй папку `TransmogRoutePlanner` в `World of Warcraft\_retail_\Interface\AddOns\`.
Інші аддони не обов'язкові, див. «Необов'язкові аддони».

## Обмеження версії 0.1

- Вендори й квести без вивченої локації (і яких немає в базі AllTheThings) показуються без маршруту (є посилання на Wowhead).
- Для ланцюжків квестів початок ланцюжка не визначається.
- Інтерфейс англійською: стандартні шрифти enUS-клієнта не мають кирилиці.

---

## English

A World of Warcraft Retail (12.1.7) addon in the spirit of Mount Route Planner, but for transmog.
It lists transmog sets, shows which pieces you are missing and where each one comes from, and routes you there.

### Optional addons

The addon works on its own. These addons extend it and are installed separately (they are not bundled):

| Addon | What it provides | Without it |
|---|---|---|
| [TomTom](https://www.curseforge.com/wow/addons/tomtom) | the TomTom arrow to the target | the Blizzard map pin and the game's own arrow |
| [FarstriderLib](https://www.curseforge.com/wow/addons/farstriderlib) + [FarstriderLib Data](https://www.curseforge.com/wow/addons/farstriderlib-data) | full step-by-step travel through portals and flights | the game's navigation names the next step when it knows one |
| [AllTheThings](https://www.curseforge.com/wow/addons/all-the-things) | the latest vendor, quest giver and zone coordinates | a bundled copy of these coordinates, updated with this addon |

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
- Routes with the current step in a small window: the [TomTom](https://www.curseforge.com/wow/addons/tomtom) arrow, the Blizzard map pin and arrow, or both. With [FarstriderLib](https://www.curseforge.com/wow/addons/farstriderlib) the route is step by step (portals, flights, hearthstone).
- *Collections* button opens the default appearance collection.
- Wowhead link for every item.

### Data

Sets, items, sources, boss drops and dungeon entrances come from the
Blizzard API (`C_TransmogSets`, `C_TransmogCollection`, Encounter Journal).

Blizzard exposes no vendor or quest giver coordinates, so the addon **learns them**: open a vendor window or a
quest with a transmog reward once and the location is stored account-wide (`TMRP_DB`).

Places the addon has not learned yet come from the [AllTheThings](https://www.curseforge.com/wow/addons/all-the-things) database: from the installed addon, or else from the bundled copy (`Data/AllTheThings.lua`, source coordinates only).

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

- `python tools/test_addon.py` checks routing, options and data in a stubbed Lua 5.1 (needs `pip install lupa`).
- `python tools/build_att_data.py <commit>` rebuilds `Data/AllTheThings.lua` from an AllTheThings commit.

## License and credits

MIT, see [LICENSE](LICENSE).

The bundled locations come from [AllTheThings](https://github.com/ATTWoWAddon/AllTheThings), Copyright (c) 2026 AllTheThings WoW Addon, MIT License ([text](Data/AllTheThings-LICENSE.txt)). Thanks to the AllTheThings team and contributors for collecting them.
