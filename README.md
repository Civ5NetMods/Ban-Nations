# Ban Nations

[Русский](#ru) · [English](#en)

<a id="ru"></a>
## Русский

**Мод нужен только хосту.** Позволяет банить нации в режиме рандомных наций для сетевой игры Civilization V. Остальные участники могут играть без модов. Разрабатывался как решение против доставшей всех Венеции и Гуннов. Теперь просто достаточно забанить эти (или другие) нации, и никто не сможет их пикнуть в лобби, либо получить в результате рандомного распределения.

### Установка

Нужны Windows, Steam-версия Civilization V с Brave New World и [Net Mod Loader 0.9.12 или новее](https://github.com/Civ5NetMods/Net-Mod-Loader/releases/latest).

1. Закройте игру и скачайте [BanNations.zip](https://github.com/Civ5NetMods/Ban-Nations/releases/latest/download/BanNations.zip).
2. Распакуйте архив в `Документы\My Games\Sid Meier's Civilization 5\MODS`. Внутри должна появиться папка `Ban Nations (v 1)`.
3. Запустите Civilization V. В главном меню игры откройте **«Сетевые модификации»** и убедитесь, что Ban Nations включён.

Если Net Mod Loader уже установлен, запустите Civilization V. В главном меню игры выберите «Сетевые модификации». Обновите список, нажмите «Установить» рядом с Ban Nations и выберите «Активировать моды».

### Как использовать аддон (банить нации)

1. Создайте лобби. Справа от заголовка нажмите **«Бан наций»**.
2. Нажмите **«Добавить»**, выберите нацию, которую хотите добавить в бан. Для разбана, нажмите **«Убрать»** напротив нации в общем списке банов.
3. Поставьте галочку **«Запретить пик в лобби»**, если хотите, чтобы все играли на рандоме. Тогда пикнуть нацию вручную не сможет даже хост.

Игра сохраняет список банов между играми.

### Как проходит жеребьёвка

- Забаненные нации не участвуют в жеребьёвке. Если игрок выберет такую нацию вручную, мод вернёт ему случайный выбор. Остальные нации можно пикать, если хост не запретил пик в лобби.
- Если разрешённых наций меньше, чем участников, возможны повторы.
- Через три секунды после готовности всех участников мод отправляет итоговый список банов в чат. Если кто-то снимет готовность или изменится состав комнаты, отсчёт начнётся заново, когда все будут готовы. Ограничения частоты сообщений могут задержать отправку.

Правила действуют в новых интернет-партиях на обычных картах. Они не применяются при загрузке сохранений, в сценариях WorldBuilder, Hotseat и Pitboss. Восклицательный знак на кнопке означает, что работает только проверка в лобби и игра может выдать запрещённую нацию при жеребьёвке.

<a id="en"></a>
## English

**Only the host needs the mod.** Everyone else can play without mods.

Tired of seeing Venice and the Huns in your random civ games? That's why we made Ban Nations for Civilization V multiplayer. Ban those two civs (or any others) and nobody can pick them in the lobby or get them by choosing **Random**.

### Installation

You'll need Windows, the Steam version of Civilization V with Brave New World, and [Net Mod Loader 0.9.12 or later](https://github.com/Civ5NetMods/Net-Mod-Loader/releases/latest).

1. Close the game and download [BanNations.zip](https://github.com/Civ5NetMods/Ban-Nations/releases/latest/download/BanNations.zip).
2. Extract it into `Documents\My Games\Sid Meier's Civilization 5\MODS`. You should see a folder named `Ban Nations (v 1)` inside.
3. Start Civilization V. Open **Multiplayer Mods** from the main menu and make sure Ban Nations is enabled.

Already have Net Mod Loader? You can skip the download and install Ban Nations in-game. Open **Multiplayer Mods** from the main menu, refresh the list, click **Install** next to Ban Nations, then click **Activate mods**.

### How to ban civs

1. Create a lobby and click **Civ bans** to the right of the lobby name.
2. Click **Add** and choose the civ you want to ban. To unban a civ, click **Remove** next to it on the ban list.
3. Check **Disable civ picks in the lobby** to make everyone go random. With this option on, even the host can't pick a specific civ.

The game saves your ban list between games.

### How random picks work

- Banned civs are out of the random pool. If someone tries to pick one in the lobby, the mod switches them back to **Random**. Players can still pick any other civ unless the host disables civ picks in the lobby.
- If there are fewer civs left than players, two or more players may get the same civ.
- Three seconds after everyone clicks **Ready**, the mod posts the final ban list in chat. If anyone unreadies, joins or leaves, the countdown starts over once everyone is ready again. The game's chat rate limit can delay the message.

These rules apply to new Internet games on standard maps. They don't apply when loading a save or playing a WorldBuilder scenario, Hotseat or Pitboss.

If you see an exclamation mark on the **Civ bans** button, the mod can only block manual picks in the lobby. The game may still assign a banned civ at launch.

[Build and test](docs/BUILD.md) · [License](LICENSE)
