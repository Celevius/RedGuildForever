# RedGuildForever

An EPGP loot addon for our guild on World of Warcraft Forever. It follows the guild loot rule book, so the addon and the Discord rules always agree.

Version 2.6.1, updated on 2 December 2026 for World of Warcraft Forever 1.60.1 (interface 16001).

## What it does

Show up and you go up the list, take loot and you go down the list.

* Raiders get a small card when loot is up for bids and click **Main spec**, **Off spec** or **Pass**
* The loot master has one window for a boss kill: the items, every bid sorted by the rules, and one button for the next step. Several items can be up for bids at once
* **Start raid** gives the on time bonus, **End raid** gives the EP for the raid night, to everyone in the raid and on the bench
* Two raids on the same evening work, every change of every loot master counts and nobody gets the raid EP twice
* Alts share points with their main
* Weekly decay with a reminder, undo for every change, price overrides and a standings window with search
* Players without the addon whisper `ms`, `os` or `pass`, and `!ep`, `!bid`, `!top` or `!loot` to look things up
* Points are saved in the addon's own save file, shared with **Sync** and backed up by themselves
* A **test mode** in the settings that simulates the whole addon, so you can try everything alone
* The windows are built from Blizzard's own frame templates, so they look like the guild and character windows of the game

## Install

1. Download `RedGuildForever.zip` from CurseForge or from the [releases on GitHub](https://github.com/Celevius/RedGuildForever/releases), or build it with `./build.sh`
2. Extract it so the folder sits at `World of Warcraft\_forever_\Interface\AddOns\RedGuildForever`
3. Enable **Red Guild EPGP** on the character selection screen

Do not use the green **Code** button and **Download ZIP** on GitHub. That zip has the folder `RedGuildForever-main`, and the game only loads the addon when the folder is called `RedGuildForever` like the `.toc` file.

**Updating from version 1.7 or older?** Version 2.0 syncs in a new way and does not talk to 1.7 and older. Everyone who changes data has to update at the same time. Your points stay, they become the starting points of the new version.

## Where the points live

The points are saved in the addon's own save file, `WTF\Account\<your account>\SavedVariables\RedGuildForever.lua`. Every player keeps a copy, separate for each guild.

**Every change is kept.** The addon never stores a total. Every award, raid EP, decay, alt link and undo is kept as a change, and the points are the starting points plus all changes in the order they happened. That is why two loot masters in two raids can give out loot at the same time, and both changes count, even when they cannot reach each other during the raid.

**Sync** hands the changes to everyone online. The addon syncs by itself after login, every 15 minutes and right after every change. To sync by hand, click **Sync now** in the **Data** tab of the `/rgf` window or in the minimap menu.

* Editors send, everyone else only receives
* Both sides compare a short summary first, so only what is missing is sent
* The game takes ten addon messages at once and then one per second. The addon counts that itself, so no message is refused, and it always keeps room for bids and auctions, which go out right away
* During a boss fight the game takes no addon messages. They wait and go out after the fight
* A transfer that arrives with a piece missing is thrown away and asked for again
* The bench, the rules, fixed prices, the editor list and the history are shared too

**Starting out.** A new guild needs nothing to set up. The guild leader and the editors can give EP, link alts and start a raid right away, also when the addon has no data yet. Sync only adds changes and never overwrites, so an empty save file can never wipe the real points.

**Automatic backup.** Ten minutes after changes, at the end of a raid and when you log out, the addon writes a backup into a second save file of your character, `WTF\Account\<your account>\<realm>\<character>\SavedVariables\RedGuildForever.lua`. The newest three are kept. If the main save file comes back empty, the newest backup is put back by itself and sync brings the newest changes. The **Data** tab shows the date and has **Restore automatic backup**.

**Backup for Discord.** In the **Data** tab, click **Show backup**, press Ctrl C and keep the text in Discord or a text file. To restore, paste it with Ctrl V and click **Import backup**. Importing merges, nothing is counted twice. Backups of version 1.7 can be imported too.

**Coming from version 1.3 or older?** Those versions saved points in the officer notes. In the **Data** tab, click **Import officer notes** once. The button shows while the addon has no data yet. The notes are not changed, you can clear them yourself afterwards.

## The rules in the addon

All values below are the defaults from the guild rule book. The guild leader and editors can change every one of them in the game's Options under **AddOns**, **Red Guild EPGP**, **Guild rules**, or with `/rgf rules`. The rules are saved with the guild data and shared with **Sync**, so every editor uses the same values, and the newest change wins.

| Setting | Default |
|---|---|
| Starting GP and lowest possible GP | 100 |
| EP per raid night (raid and bench) | 100 |
| On time bonus (raid and bench) | 25 |
| Weekly decay of EP and GP | 10 percent |
| New members until | 300 EP |
| Bidding time | 30 seconds |
| Guests' main spec before guild off spec | 1, so yes. 0 puts the guild's off spec first |
| Off spec costs | 0 percent of the price, so free |
| Who may change data | the guild leader and the editors, see below |

Item prices are the base price times the slot.

| Where it drops | Default base GP |
|---|---|
| Normal boss | 100 |
| End boss | 150 |
| Very rare | 200 |

| Slot | Default multiplier |
|---|---|
| Two handed weapon | 2 |
| One handed weapon, chest, legs, head | 1.5 |
| Shoulders, hands, feet, waist, trinket, ranged | 1 |
| Wrist, neck, ring, cloak, off hand, shield, relic | 0.75 |
| Items without a slot, like tokens | 1 |

Shirts and tabards are always free. A single item can also get a fixed price with `/rgf price [item] 250`, and fixed prices are shared with Sync too.

Who wins

1. Main spec always goes before off spec
2. In main spec, members with 300 EP or more go before new members
3. Then the highest priority wins, priority is EP divided by GP
4. A tie is decided by `/roll`, the addon reads the rolls and shows the winner
5. Off spec costs the off spec percent of the price, free by default. If several people want it they roll

**Guests.** A guest is a player outside the guild, a pug who fills a spot. The guild goes first, guests roll.

* Guests bid like everyone else, with the bid card if they have the addon, or by whisper. The answer tells them that they are a guest
* The order is guild main spec, guest main spec, guild off spec, guest off spec. With the rule set to 0, the guild's off spec goes before all guests
* Guests have no priority. When several guests want an item and no guild member is ahead of them, the addon asks them to `/roll`
* A guest pays no GP and gets no EP, and never shows up in the standings
* The Loot Master window marks guests and lists them in their own sections. The loot history and the loot list of the raid show what a guest won, marked as guest
* A guest who joins the guild later starts as a new member

**Raid EP once per night.** The EP for the raid night and the on time bonus count once per player in 12 hours. With two raids on one evening, a player on the bench, or an alt in the second raid, gets them once. The addon lists who already got them.

**Who may change data.** The guild leader and the **editors**. The guild leader picks the editors by hand, whatever their guild rank is, so a raid leader does not need an officer rank. See [Editors](#editors) below. Sync only accepts data from the guild leader and the editors.

## Minimap button

You never need to type a command. Click the coin button at the minimap.

* **Left click** opens the standings
* **Right click** opens a short menu with what you need during a raid. Editors get **Loot Master**, **Start raid** or **End raid** and **Undo last change**. Everyone gets **Sync now**, **Guild rules** and **Settings**, which open the game's Options, and while test mode is on there is a quick **Turn test mode off**
* Everything else, like the bench, the history, the weekly decay and the backup, is in the window
* **Drag** moves the button around the minimap
* The button can be hidden in the game's Options under **AddOns**, **Red Guild EPGP**, `/rgf minimap` brings it back. The addon is also listed in the game's addon list next to the minimap

## For raiders

* When loot is up for bids, a small card shows up above your action bars, one card for each item. It shows the item, the price, and your priority now and after a win. Click **Main Spec**, **Off Spec** or **Pass** and the card goes away. To change a bid while bidding is open, type `/rgf rebid`
* When the item's tooltip has a red line, for example **Plate** for a rogue, the card warns that you may not be able to use it. You can still bid, the warning never blocks a button
* Drag a card or the winner popup anywhere you like, the place is remembered. `/rgf resetpos` puts them back
* You can bid with keys: the game's key bindings have **Bid Main Spec**, **Bid Off Spec** and **Pass** under **Red Guild EPGP**. They answer the lowest card
* When an item is given out, a small popup at the top of the screen shows everyone with the addon who won it, the item and the price. It goes away after five seconds, or right away with a click. You can turn it off in the game's Options under **AddOns**, **Red Guild EPGP** with **Show a popup with the winner when loot is given out**
* When you win, the loot master's addon whispers you the item and your new priority
* `/rgf` opens the standings and `/rgf me` shows your own points. Your own row is always at the top. Hover a player to see the last items they got
* The first time the addon runs, a short welcome explains these things. `/rgf welcome` shows it again

**No addon?** Whisper the loot master, or anyone with the addon.

| Whisper | Answer |
|---|---|
| `ms`, `os`, `pass` | your bid, while bidding is open. With several items add the number, for example `ms 2` |
| `!ep` | your EP, GP, priority and place |
| `!ep Lisa` | the same for another player |
| `!bid` | what is up for bids right now, the price and the time left |
| `!top`, `!top mage` | the five highest priorities, or the five of one class |
| `!loot`, `!loot Lisa` | the last items you got, or another player got |
| `!help` | this list |

Every bid gets an answer, also when bidding is closed or nothing is open. A `+` for a raid invite gets no answer.

## For the loot master

**The raid night.**

1. Click **Start raid** in the **Raid** tab or in the minimap menu. Everyone in the raid and on the bench gets the on time bonus, and the loot list of the raid starts
2. The addon notes everyone who joins the raid
3. Click **End raid** at the end. Everyone in the raid and on the bench gets the raid EP. When players left early, the addon asks whether they get the raid EP too
4. The **Raid** tab shows the loot of the raid. **Loot list for Discord** opens it as text to copy

**Loot.** Everything for a boss kill is in one window, the **Loot Master** window. The items are on the left, the bids for the chosen item on the right, and one big button always does the next step.

1. Open it: choose **Loot Master** in the minimap menu, click **Loot Master** in the `/rgf` window or type `/rgf bid`. Or **Alt click an item** in your bags or in the loot window, that opens the window with the item chosen
2. The items of the corpse are listed on the left, items you saw this session stay there. You can also drag an item from your bags onto the slot
3. Choose where it dropped, **Normal boss**, **End boss** or **Very rare**, and click the big button, **Start bidding**. **Bid on all** opens every rare and better item of the corpse at once, numbered 1, 2, 3 in one raid announcement
4. The right side always shows the full list: Main Spec, Off Spec, Passed and No answer yet, with the winner marked. Hover a bidder to see their last items. With several items, click one on the left to see its bids. You get the bid card too and can bid yourself
5. Change the price with the **Normal boss**, **End boss** and **Very rare** buttons, or type any price and click **Set**
6. Bidding closes by itself after 30 seconds, or click the big button, now **Close bids now**
7. On a tie the addon asks the tied players to `/roll` and marks the highest roll
8. The big button now says for example **Award to Lisa (main spec, 100 GP)**. Click it, or click **Award** next to anyone else in the list. The addon asks once before it gives the item out. **Bank or Disenchant** is for an item nobody wants

The window comes up when bidding starts and closes when nothing is left to do. While a bidding runs you can close it, it does not come back with every bid.

Loot is announced in raid chat, so everyone can follow. The addon never writes in guild or officer chat.

In the game's Options under **AddOns**, **Red Guild EPGP** you can turn off **Ask before I award an item** and **Alt click an item to choose it for bidding**, and turn on **Open the Loot Master window when I loot good items in a group**.

## Test mode

Turn it on in the game's Options under **AddOns**, **Red Guild EPGP**, or with `/rgf test`. It simulates the whole addon, so you can try everything alone without a group.

* The addon works on a **copy of your data**. Your real points, bench and history stay exactly as they are
* You are in a **simulated raid** with up to 9 guild members. Start raid, End raid, raid EP, on time EP and the bench work with it
* Every bidding is answered by the simulated raid over a few seconds, one or two never answer, ties are rolled for them, and you can bid yourself
* Awards, decay, the editor, alts, undo, backup and import all work on the copy
* **Sync** is simulated, a made up editor sends one change so you see how it arrives
* Nothing is sent to other players and no chat message goes out. Messages show up only in your own chat window, marked [Test]. Real whispers get no answer while test mode is on
* Every window says **Test mode** in its title, and the minimap button turns orange
* Members can use the editor tools in test mode too, and try the editor list on the copy

**Reset test data** copies the real data again, **New simulated raid** picks other guild members. The test data stays until you reset it. Test mode cannot be switched while a real bidding runs, and the addon reminds you at login if it is still on.

## The window

`/rgf` opens the window. Members see the standings and the loot history, editors also get the tabs **Raid**, **EPGP history** and **Data** at the bottom. The buttons explain themselves when you hover them, and a small **i** next to a heading explains the rest.

* **Standings** with your own row always at the top, your place, class icons and a bar that shows each priority against the best one. There is a search box, a class filter and **Copy for Discord**, which copies the shown list as text. Click a column header to sort. Editors get **Loot Master**, **+100 EP raid**, **+25 EP on time** and **Undo** at the bottom. Hover the EP buttons to see who would get the EP, and **Undo** to see what it would take back
* **Loot history** with every item that was given out: the date and time, the item with its icon, the winner, main spec or off spec, the price, and how many players bid main spec, off spec or passed. Hover an item for its tooltip, shift click puts it into chat. Click an item and the lower half shows **everyone who bid**: their answer, their EP, GP and priority at that moment, their roll, who won and the winner's priority afterwards. Items for the bank or the disenchanter are listed too, and the top right shows how many items and how much GP the list adds up to
    * **Search** finds an item or a player, as winner and as bidder
    * The **time** button switches between all time, the last 7 days and the last 30 days
    * **Only mine** shows the items you won or bid on, with any of your characters
    * Editors can take an award back with **Take back**. The item stays in the list, marked as taken back
    * Items given out before version 2.4 are listed without bids, they were not kept then
* **Raid** with **Start raid** and **End raid**, the bench and the loot of the raid. Editors can add their target to the bench or clear it
* **EPGP history** with every EP and GP change of every editor: raid EP, the on time bonus, decay, edits, alt links and undos. A search box finds a player, an editor or a kind of change. GP from loot is left out, tick **Also show GP from loot** to see it here too. Editors can undo any change with **Undo** in its row, also an old one or one of another editor. Undone changes stay in the list, marked as undone
* **Data** with sync, the weekly decay, the backups and the imports
* **Raid plan**, for editors: put the raid together in eight groups, invite everyone with one click, and every player is moved into the planned group. See [Raid plan](#raid-plan) below
* **Characters**, only for the guild leader, to link mains and alts and to pick the editors. See [Alts](#for-editors) below

**Key bindings.** In the game's key binding settings, under **Red Guild EPGP**, you can set keys to open the standings, open the Loot Master window, and to bid Main Spec, Off Spec or Pass.

## Raid plan

Editors plan the raid in the **Raid plan** tab of the `/rgf` window, or with `/rgf plan`.

1. The left side lists the guild, online players by default. Drag a name into a slot of one of the eight groups. You can also click a name and then click a slot, or double click a name to put it into the first group with room
2. Drag a planned player onto another slot to move him, onto another player to swap the two. Right click a slot, or drag the name back onto the guild list, to take a player out
3. **Take the current raid** starts the plan from the raid you have, **Clear** empties it
4. Click **Invite all**. Everyone planned who is online gets an invite. When you are alone, the first four are invited, the group becomes a raid as soon as one of them joins, then the rest is invited
5. Every player who joins is moved into the group you planned. When a group is full, the player there who is not planned for it swaps with him. **Sort groups** does the same by hand, for example after you changed the plan

Each slot shows where the player is: **ok** in the right group, **in 3** in the raid but in group 3, **inv** invited, **off** offline. The line below the groups counts them.

Only the raid leader can invite, and the raid leader or an assistant can move players. During a fight the game does not let addons move players, the groups are sorted right after it. The plan is saved on your computer for your guild, every raid leader keeps his own.

## Settings and rules

The settings and the guild rules are not in the addon window. They are in the game's Options, where every addon has its page: press Escape, **Options**, **AddOns**, **Red Guild EPGP**. `/rgf settings` and `/rgf rules` open them directly, and so do **Settings** and **Guild rules** in the minimap menu. During a fight the game does not let addons open the Options, the addon then tells you where to click.

* **Red Guild EPGP** has test mode, the minimap button, **Open the Loot Master window when I loot good items in a group** (off by default), **Show a popup with the winner when loot is given out**, **Ask before I award an item**, **Alt click an item to choose it for bidding** (all three on by default) and the editors. These settings are only for you, except the editors
* **Guild rules**, the page below it, has every price, multiplier, EP amount, the decay, the new member limit and the bidding time. Type the new values and click **Save rules**, or press Enter. An example line shows right away what a two handed weapon from the end boss and a ring would cost. **Discard changes** shows the saved values again, **Reset to defaults** goes back to the rule book after asking. Wrong values like a starting GP of 0 are refused. Members can look at the rules but not change them. In test mode changed rules stay in the test data

## Editors

The guild leader and the editors can change all data: points, bidding and awards, the rules, decay and the backup import.

**Adding editors.** The guild leader can always edit. Everyone else only when the guild leader made them an editor by hand. The guild rank plays no part, an officer rank gives no rights and a low rank takes none away. Loot masters are editors, there is one role for both.

* In the **Characters** tab of the `/rgf` window: click a character and click **Make editor**, or **Remove editor**. The list shows who is an editor in the **Rights** column, and the button at the top can show only the editors.

* In the game's Options under **AddOns**, **Red Guild EPGP**, section **Editors**. Type a name and click **Add** or **Remove**, or leave the box empty to use your target
* Or type `/rgf editor add Cel Dru` and `/rgf editor remove Cel Dru`. `/rgf editors` shows the list, everyone can use it

The list is saved with the guild data and shared with **Sync** and the backup. Everyone only accepts list changes the guild leader made, an editor can pass them on but cannot change the list.

**Coming from version 2.4 or older?** Until 2.4, guild rank 1 could edit as long as the guild leader had not picked any editor, and a line like `EPGP officers 2` in the Guild Information could allow more ranks. That is gone. After the update only the guild leader can edit until the editors are on the list, so add your officers and loot masters in the **Characters** tab before the next raid. The addon reminds the guild leader at login while the list is empty.

## For editors

**Editing a player.** Click a player in the standings, or type `/rgf edit Cel Dru`, without a name for your target. In the editor you can

* set exact EP and GP, or use the quick buttons like +100 EP
* add a reason, which shows up in the EPGP history
* link the player as an alt of a main, or make an alt a main again
* put the player on the bench or take them off

**Alts in the Characters tab.** The guild leader has a **Characters** tab, `/rgf alts` opens it.

* The left side lists every character of the guild with its role: main with its number of alts, alt of someone, or not linked. Search by name, or switch the list to mains, alts or characters that are not linked
* Click the main. The right side shows its alts, each with **Unlink**, and below them every character that can be linked, each with **Link**. The list says what the character brings along, for example "300 EP, 150 GP"
* Click an alt on the left to see whose alt it is. **Make main again** separates it, **Show the main** jumps to the main
* **Copy for Discord** gives the list of all mains with their alts as text

Editors who are not the guild leader link alts in the player editor or with `/rgf alt`, as before.

**Alts.** When you link an alt, its EP and the GP above the start move to the main. Undo takes the link back and the alt has its own points again. An alt that becomes a main again starts at 0 EP.

**Undo.** **Undo last change** takes back your newest change, also one from an earlier day. The **EPGP history** tab can undo any change, and the **Loot history** tab can take an award back.

**Weekly decay.** The **Data** tab shows when the last decay was and who ran it. A week later the addon reminds editors after login and at the end of a raid. If someone ran a decay in the last six days, also another editor, the addon warns before a second one.

| Command | What it does |
|---|---|
| `/rgf edit Cel Dru` | open the editor, without a name for your target |
| `/rgf start` | start the raid, gives the on time EP and starts the loot list |
| `/rgf end` | end the raid, gives the raid EP |
| `/rgf raid` | 100 EP to the raid and the bench, once per night |
| `/rgf ontime` | 25 EP to the raid and the bench, once per night |
| `/rgf bench` | open the bench, or `bench add Cel Dru`, `bench remove Cel Dru`, `bench clear` |
| `/rgf ep Cel Dru 50 reason` | give EP, use a minus to take |
| `/rgf gp Cel Dru 100` | give or take GP |
| `/rgf alt Cel Rog, Cel Dru` | link the alt Cel Rog to the main Cel Dru, they share points from now on |
| `/rgf unalt Cel Rog` | the alt becomes a main again |
| `/rgf plan` | open the raid plan, `plan invite` invites everyone planned, `plan sort` sorts the groups |
| `/rgf alts` | the guild leader opens the Characters tab, everyone else gets the list of mains and alts in chat |
| `/rgf decay` | weekly decay, asks before it runs |
| `/rgf undo` | undo your newest change |
| `/rgf price [item] 250` | fixed price for one item, `clear` removes it |
| `/rgf loot` | the loot of the raid, or `loot Cel Dru` for the items of a player |
| `/rgf sync` | sync the data with everyone online |
| `/rgf export` | open the Data tab with the backup |
| `/rgf discord` | the standings as text for Discord |
| `/rgf bid` | open the Loot Master window |
| `/rgf test` | turn test mode on or off |
| `/rgf settings` | open the settings in the game's Options |
| `/rgf rules` | open the guild rules in the game's Options |
| `/rgf rebid` | show the bid cards again to change your bid |
| `/rgf resetpos` | put the bid cards and the winner popup back where they were |
| `/rgf welcome` | show the short introduction again |
| `/rgf log` | last changes |
| `/rgf check` | check that your game version has everything the addon needs |
| `/rgf editors` | who may change data |
| `/rgf editor add Cel Dru` | guild leader only, make a player an editor, `editor remove Cel Dru` takes it away |
| `/rgf help` | all commands |

Names work with first and last name, in any letter case. The first name alone is enough when only one guild member has it, and the start of a name works too, so `/rgf ep Ang 50` finds Anglicus Boniface. If a name fits more than one player, the addon lists them and changes nothing. Between two names a comma is always safe, for example `/rgf alt Cel Rog, Cel Dru`.

Pick one loot master per raid. Two raids at the same time each have their own loot master.

## Known limits

* The addon is tested against a simulated game and checked against the published functions of Forever 1.60.1, but the author's tests do not run inside the game. Type `/rgf check` to see whether your game version has everything the addon needs, and please report Lua errors with that report and the steps that caused them
* A save file can get lost, for example after a crash. The automatic backup in the second save file is meant for that. **Keep a backup in Discord** after big changes too
* Trial and Veteran accounts cannot send addon messages in Forever. Such a player can read the standings and bids by whisper, the popup falls back to a whisper by itself, but cannot work as an editor
* Forever blocks addon messages during boss fights. Open bidding after the boss is dead. Messages from a fight wait and go out afterwards, and whispering `ms` or `os` always works
* Every change is kept forever, so the data grows by a few hundred changes a month. A player who starts with an empty save file gets the whole history once, at one message per second. With a few thousand changes that takes around ten minutes in the background

## Changelog

Every version and its changes are listed in [CHANGELOG.md](CHANGELOG.md).

## License

Red Guild EPGP is free software under the [MIT License](LICENSE). You may use, change and share it, also in your own addons, as long as you keep the copyright notice and the license text. It comes without any warranty.

## Development

Run the tests from the repository root with Lua 5.1.

```
lua5.1 tests/run.lua
```

Build the zip for players. It lands in `dist/RedGuildForever.zip` with the folder `RedGuildForever` inside, the tests, `build.sh` and the notes for Claude stay out.

```
./build.sh
```

**Releasing a version.** Push a tag with the version, for example `git tag v2.0.1` and `git push origin v2.0.1`. The GitHub workflow runs the tests, builds the zip and attaches it to a new GitHub release, with the changelog entry as release notes. Upload that zip to CurseForge. The `.pkgmeta` file is there for the CurseForge packager, in case the project gets connected to the repository later.
