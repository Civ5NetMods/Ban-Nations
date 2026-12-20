# Ban Nations

[Русский](#ru) · [English](#en)

<a id="ru"></a>
## Русский

**Мод нужен только хосту.** В новой сетевой партии Civilization V вы можете запретить отдельные нации или включить обязательный случайный выбор для всех игроков и ИИ. Остальные участники могут играть без модов.

### Установка

Нужны Windows, Steam-версия Civilization V с Brave New World и [Net Mod Loader 0.9.12 или новее](https://github.com/Civ5NetMods/Net-Mod-Loader/releases/latest).

1. Закройте игру и скачайте [BanNations.zip](https://github.com/Civ5NetMods/Ban-Nations/releases/latest/download/BanNations.zip).
2. Распакуйте архив в `Документы\My Games\Sid Meier's Civilization 5\MODS`. Внутри должна появиться папка `Ban Nations (v 1)`.
3. Запустите Civilization V. В главном меню игры откройте **«Сетевые модификации»** и убедитесь, что Ban Nations включён.

Если Ban Nations уже есть в списке доступных модов Net Mod Loader, его также можно установить через **«Сетевые модификации»**. Обновите список, нажмите **«Установить»** рядом с Ban Nations, затем **«Активировать моды»**.

### Как настроить нации

1. Создайте открытое или приватное интернет-лобби для новой партии. Справа от заголовка нажмите **«Бан наций»**.
2. Нажмите **«Добавить»**, выберите нацию и подтвердите запрет. Чтобы снять запрет, нажмите **«Убрать»** рядом с нацией.
3. Если хотите провести жеребьёвку для всех, включите **«Обязательный рандом наций»**. Звёздочка на кнопке означает, что режим включён.

Игра сохраняет список и настройку рандома на компьютере хоста.

### Как проходит жеребьёвка

- Запрещённые нации не участвуют в жеребьёвке. Если игрок выберет такую нацию вручную, мод вернёт ему случайный выбор. Разрешённые ручные выборы сохраняются.
- При обязательном рандоме все участники, включая хоста и ИИ, получают случайные нации из разрешённых.
- До старта партии у игроков со случайным выбором остаются знаки вопроса. Если разрешённых наций меньше, чем участников, возможны повторы.
- Примерно через три секунды после начала обратного отсчёта мод отправляет в чат список запрещённых наций или сообщает, что запретов нет.
- Предупреждения в чате видны всем. Частые повторы пропускаются.

Правила действуют в новых интернет-партиях на обычных картах. Они не применяются при загрузке сохранений, в сценариях WorldBuilder, Hotseat и Pitboss. Восклицательный знак на кнопке означает, что работает только проверка в лобби и игра может выдать запрещённую нацию при жеребьёвке.

<a id="en"></a>
## English

**Only the host needs the mod.** Ban individual civilizations or require random picks for all players and AI in a new Civilization V multiplayer game. Guests can join without mods.

### Installation

Requires Windows, Civilization V with Brave New World on Steam and [Net Mod Loader 0.9.12 or later](https://github.com/Civ5NetMods/Net-Mod-Loader/releases/latest).

1. Close the game and download [BanNations.zip](https://github.com/Civ5NetMods/Ban-Nations/releases/latest/download/BanNations.zip).
2. Extract it into `Documents\My Games\Sid Meier's Civilization 5\MODS`. You should see a folder named `Ban Nations (v 1)` inside.
3. Start Civilization V. Open **Multiplayer Mods** from the main menu and make sure Ban Nations is enabled.

If Net Mod Loader lists Ban Nations as available, you can also install it through **Multiplayer Mods**. Refresh the list, select **Install** next to Ban Nations, then select **Activate mods**.

### Setting up a game

1. Host a new public or private Internet lobby. Select **Civ bans** to the right of the lobby title.
2. Select **Add**, choose a civilization and confirm. Select **Remove** to lift a ban.
3. Turn on **Require random civilizations** to give everyone a random pick. An asterisk on the button indicates that this option is enabled.

The host's PC saves both the ban list and the random selection setting.

### How the draw works

- The draw excludes banned civilizations. If a player picks one manually, the mod resets their choice to Random. Allowed picks are preserved.
- With random picks required, everyone gets a random allowed civilization, including the host and AI.
- Random picks stay hidden behind question marks until launch. Civilizations may repeat if there are fewer allowed civilizations than players.
- About three seconds into the launch countdown, the mod posts the ban list in chat or confirms that no civilizations are banned.
- Everyone sees chat notices. The mod limits repeated warnings.

Rules apply to new Internet games on standard maps. They do not apply to saved games, WorldBuilder scenarios, Hotseat or Pitboss. An exclamation mark on the button means only the lobby checks are available and the game may assign a banned civilization at launch.

[Build and test](docs/BUILD.md) · [License](LICENSE)
