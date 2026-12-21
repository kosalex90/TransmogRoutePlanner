# Transmog Route Planner

**Українська** | [English](#english)

Аддон для World of Warcraft Retail (12.1.7), схожий на Mount Route Planner, тільки для трансмогу.
Показує сети, яких речей у сеті бракує, звідки кожна річ береться, і веде туди маршрутом.

## Потрібні аддони

Для повної та коректної роботи встанови ці аддони окремо (в комплект вони не входять):

| Аддон | Що дає | Без нього |
|---|---|---|
| [TomTom](https://www.curseforge.com/wow/addons/tomtom) | точки маршруту і стрілка до цілі | лише мітка Blizzard на мапі |
| [FarstriderLib](https://www.curseforge.com/wow/addons/farstriderlib) + [FarstriderLib Data](https://www.curseforge.com/wow/addons/farstriderlib-data) | покроковий маршрут через портали й польоти | лише пряма точка на ціль |
| [AllTheThings](https://www.curseforge.com/wow/addons/all-the-things) | координати вендорів, квестодавців і зон | маршрут лише до тих вендорів і квестодавців, яких ти вже відкривав |

Перегляд сетів, речей і джерел, приміряння та маршрут до входу в данж чи рейд працюють і без них.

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
- Маршрут через [FarstriderLib](https://www.curseforge.com/wow/addons/farstriderlib) (портали, польоти, камінь повернення) з кроками у віконці, точки ставить у [TomTom](https://www.curseforge.com/wow/addons/tomtom). Без них ставить звичайну мітку Blizzard на мапі.
- Кнопка *Collections* відкриває стандартну колекцію образів.
- Посилання на Wowhead для кожної речі.

## Звідки дані

Власної бази речей немає. Сети, речі, джерела, дроп з босів і входи в підземелля беруться з API Blizzard
(`C_TransmogSets`, `C_TransmogCollection`, Encounter Journal).

Blizzard не дає координат вендорів і квестодавців, тому аддон **запам'ятовує їх сам**: досить один раз
відкрити вікно вендора або квест з нагородою-трансмогом. Ці дані спільні для всього акаунта (`TMRP_DB`).

Якщо встановлено [AllTheThings](https://www.curseforge.com/wow/addons/all-the-things), координати вендорів, квестодавців і зон, яких аддон ще не вивчив, беруться з його бази.

Для речей рейдових сетів, які падають з токенів, Blizzard не дає даних про дроп. Тоді рейд береться з самого сету, і маршрут веде до його входу.

## Команди

- `/tmrp` відкриває вікно. Також є кнопка на мінікарті (лівий клік відкриває, правий зупиняє маршрут, перетягуванням переміщується, працює і з квадратною мінікартою ElvUI) і пункт у меню аддонів.
- `/tmrp minimap` ховає або показує кнопку на мінікарті.
- `/tmrp item <Shift-клік по речі>` показує, де взяти будь-яку річ.
- `/tmrp stop` зупиняє маршрут.

## Встановлення

Скопіюй папку `TransmogRoutePlanner` в `World of Warcraft\_retail_\Interface\AddOns\`.
Також встанови аддони з розділу «Потрібні аддони».

## Обмеження версії 0.1

- Вендори й квести без вивченої локації (і без AllTheThings) показуються без маршруту (є посилання на Wowhead).
- Для ланцюжків квестів початок ланцюжка не визначається.
- Інтерфейс англійською: стандартні шрифти enUS-клієнта не мають кирилиці.

---

## English

A World of Warcraft Retail (12.1.7) addon in the spirit of Mount Route Planner, but for transmog.
It lists transmog sets, shows which pieces you are missing and where each one comes from, and routes you there.

### Required addons

For full and correct operation, install these addons separately (they are not bundled):

| Addon | What it provides | Without it |
|---|---|---|
| [TomTom](https://www.curseforge.com/wow/addons/tomtom) | route waypoints and an arrow to the target | only a Blizzard map pin |
| [FarstriderLib](https://www.curseforge.com/wow/addons/farstriderlib) + [FarstriderLib Data](https://www.curseforge.com/wow/addons/farstriderlib-data) | step-by-step travel through portals and flights | only a direct waypoint to the target |
| [AllTheThings](https://www.curseforge.com/wow/addons/all-the-things) | vendor, quest giver and zone coordinates | routes only to vendors and quest givers you have already opened |

Browsing sets, items and sources, previews and routes to dungeon and raid entrances work without them.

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
- Routes use [FarstriderLib](https://www.curseforge.com/wow/addons/farstriderlib) (portals, flights, hearthstone) with step-by-step guidance and [TomTom](https://www.curseforge.com/wow/addons/tomtom) waypoints. Without them a Blizzard map pin is placed.
- *Collections* button opens the default appearance collection.
- Wowhead link for every item.

### Data

There is no bundled item database. Sets, items, sources, boss drops and dungeon entrances come from the
Blizzard API (`C_TransmogSets`, `C_TransmogCollection`, Encounter Journal).

Blizzard exposes no vendor or quest giver coordinates, so the addon **learns them**: open a vendor window or a
quest with a transmog reward once and the location is stored account-wide (`TMRP_DB`).

With [AllTheThings](https://www.curseforge.com/wow/addons/all-the-things) installed, vendor, quest giver and zone coordinates the addon has not learned yet come from its database.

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

## License

MIT
