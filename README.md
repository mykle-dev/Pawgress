<div align="center">

<img src="docs/paw.png" width="96" alt="A paw print">

# Pawgress

**Little companions that level up from what you do anyway.**

An addon for World of Warcraft: Forever

</div>

Walk, swim, fish, craft, quest or just jump around: twelve pets each watch one thing you do. Every time you do it, the game rolls the dice, and with some luck the pet gains a level. One of them keeps you company on your screen, and the others drop by when it's their turn.

Pawgress is just for fun. Pets don't make your character stronger, and there is nothing you have to do.

## The pets

| Pet | Rolls once per | First level | Each level after |
|---|---|---|---|
| Boar | yard on foot | 1 in 850 | 5% harder |
| Rat | enemy looted | 1 in 5 | 5% harder |
| Turtle | yard swum | 1 in 55 | 7% harder |
| Frog | jump | 1 in 20 | 6% harder |
| Owl | quest completed | 1 in 1.3 | 4% harder |
| Raven | new place each day | 1 in 3 | 4% harder |
| Gryphon | yard flown | 1 in 800 | 6% harder |
| Horse | yard mounted | 1 in 800 | 5% harder |
| Ghost Wolf | yard as a ghost | 1 in 105 | 7% harder |
| Crab | fishing catch | 1 in 2 | 5% harder |
| Mole | ore or herb node | 1 in 1.6 | 4% harder |
| Whelp | item crafted | 1 in 2 | 4% harder |

There is no highest level and no bad luck protection. The bar shows how likely the level was to have come by now, so you always know whether you are lucky.

## Features

- **Skill trees:** every pet has its own, with talents that fit what it does.
- **Ranks:** Bronze, Silver, Gold and a shimmering Diamond, at levels 25, 50, 75 and 100.
- **Rare skins:** shiny, the even rarer prismatic, and cursed for those with truly bad luck.
- **Treats:** found by chance, for a while of extra luck.
- **Diary:** your luckiest and unluckiest levels, best days, and how your luck compares with the average player.
- **Milestones:** they unlock titles and backgrounds. Some are secret.
- **Your way:** pick the announcement sound, choose which news you see, name your pets, or hide the companion and let them level quietly.

## Installing

1. Download Pawgress and unpack it if it is a zip file.
2. Copy the `Pawgress` folder, the one with `Pawgress.toc` inside, into
   `World of Warcraft\_forever_\Interface\AddOns`.
3. Restart the game.

Click the paw at the minimap or type `/paw` to meet your pets. All characters on your account share them.

## Commands

| Command | What it does |
|---|---|
| `/paw` | Open the window with all pets |
| `/paw info` | How everything works |
| `/paw diary` | Open the diary |
| `/paw milestones` | Open the milestones |
| `/paw options` | Open the options |
| `/paw name Fluffy` | Name the pet that is out |
| `/paw feed` | Feed it a treat |
| `/paw companion` | Show or hide the companion |
| `/paw lock` | Lock or unlock its position |
| `/paw scale 1.5` | Change its size, from 0.5 to 3 |
| `/paw reset` | Reset its position and size. Your pets keep their levels. |
| `/paw sound` | Turn sounds on or off |
| `/paw minimap` | Show or hide the minimap button |

## Found a bug?

Please [open an issue](https://github.com/mykle-dev/Pawgress/issues/new) and tell me:

- what you did, what happened and what you expected
- the version of Pawgress, from the addon list in the game
- the language of your game
- the error message, if there is one. Type `/console scriptErrors 1` to make the game show them.
- whether it still happens with all other addons turned off

A screenshot often helps. Ideas are welcome there too.

**Good to know**

- The texts are in English for now, but your actions should count in every game language. If one doesn't, that is a bug worth reporting.
- In dungeons the game hides your position, so distance is worked out from your speed.
- Falling, running into a wall, standing on a ship and enchanting gear don't count. That is on purpose.
- Your pets are saved in `SavedVariables\Pawgress.lua`, in your account's folder under `World of Warcraft\_forever_\WTF\Account`. Copy that file if you want a backup.

## For developers

The addon is in `Pawgress/`. The tests in `tests/` run it in a simulated WoW and need [Node.js](https://nodejs.org):

```
npm install
npm test
```

---

Made by Mykle and free to use under the [MIT License](LICENSE). Inspired by the pets in Idle Obelisk Miner. Pawgress is a fan project and is not affiliated with or endorsed by Blizzard Entertainment.
