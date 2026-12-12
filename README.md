# Bears Do They Know This?

[![WoW Version](https://img.shields.io/badge/WoW-Forever-darkgreen)](https://worldofwarcraft.blizzard.com/) [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT) [![GitHub](https://img.shields.io/badge/GitHub-Source-blue?logo=github)](https://github.com/N6REJ/Bears-do-they-know-this)

Checks which Hunter pet skills **you** have learned against every available rank in WoW: Forever (interface 16001) — so you always know what you can teach your pet, and what you still need to go tame to learn.

## Features

- **One row per skill rank** (all 153 ranks across 31 abilities): each row shows the ability's progression as **Rank N of M** (e.g. "Bite — Rank 4 of 8"; totals vary per ability — Bite/Claw go to 8, Great Stamina/Natural Armor to 10), plus required pet level, training points, and where to get it.
- **Gold = known.** A rank shown in gold is one *you the Hunter* have learned and can teach any eligible pet right now via Beast Training. The row also tells you when your pet already knows it.
- **Big banner on learning.** The moment you learn a new pet skill (by taming, from a pet trainer, or at Beast Training) a large "YOU LEARNED A NEW PET SKILL" banner shows the skill name and rank in huge letters. Toggle with `/bdtk banner on|off`.
- **Searchable and filterable:** the search box matches skill name, rank (e.g. "rank 4"), pet family, and source beast names. Filter buttons: All ranks · Can teach now (learned + your pet's family/level) · Not learned yet · My pet's family. Plus a **Source** picker (All sources / Tame to learn / Pet trainer) and a **Family** picker (All families / My pet's family / any specific family). The header shows how many ranks are currently showing.
- **Tooltips** show the full detail per rank: your learned state, your pet's state, pet level, training-point cost, eligible families, and the beasts that teach it (trainer price where relevant).
- **Header summary:** ranks you know (e.g. 23 of 152), your pet's family and level, and training points spent/total.
- **Automatic tracking, three ways:** your spell scan at login (finds ranks learned before install), the "You have learned..." chat line / learned-spell event live, and reading the Beast Training window. Saved per character; the learned set only grows.
- **Mark by hand** (optional button in the window) for any rank the game hasn't shown you — game-verified ranks can't be unmarked.
- **Movable minimap button** (wolf icon): left-click opens the checker, right-click opens it filtered to ranks you haven't learned yet. Hover shows your known/total count. Drag it (or double-click to reset) — its position is remembered.
- **Movable window**: drag the header/title bar anywhere; the position is remembered between sessions. Double-click the title (or `/bdtk resetpos`) to recenter.

## How "known" works

Learning a pet rank gives *your Hunter* a spell of their own. The addon checks every rank's hunter spell with `C_SpellBook.IsSpellKnown` and records the rank as known. A tamed beast's own spellbook is deliberately **not** used for this: a beast arrives already knowing its abilities before you have learned them.

## Installation

1. Copy the `Bears-do-they-know-this` folder into your `Interface/AddOns` directory.
2. Enable the addon in-game.

## Commands

| Command | Description |
|---|---|
| `/bdtk`, `/bdknow`, or `/checkpets` | Open/close the checker window |
| `/bdtk missing` (also `/checkpets missing`) | Open filtered to ranks you have not learned yet |
| `/bdtk scan` | Re-scan your spells for learned ranks |
| `/bdtk banner on\|off` | Toggle the big YOU LEARNED banner |
| `/bdtk resetpos` | Reset window + minimap button positions |
| `/bdtk debug` | Show the detection debug log |

## Notes

- Ranks your pet can learn depend on its family and level; the "Can teach now" filter accounts for both, plus your available training points are shown in the header.
- Trainer-taught ranks (resistances, Great Stamina, Natural Armor, Growl ranks) show the pet trainer price; taming-taught ranks show the lowest-level beast that teaches them, with more beast names in the tooltip.
- Pet skill data (abilities, families, source beasts, trainers) is derived from [TrueshotLodge](https://github.com/chazlander/TrueshotLodge) by chazlander under the MIT License — see `NOTICE.md`. Forever-only abilities and families are included.

## License

MIT License — see `LICENSE`. Third-party data notices: `NOTICE.md`.
