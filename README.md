# Bears Check Pets

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
![Size](https://img.shields.io/github/repo-size/N6REJ/Bears-Check-Pets)
[![Build Curse Release](https://github.com/N6REJ/Bears-Check-Pets/actions/workflows/release.yml/badge.svg)](https://github.com/N6REJ/Bears-Check-Pets/actions/workflows/release.yml)
[![GitHub release](https://img.shields.io/github/release/N6REJ/Bears-Check-Pets.svg)](https://GitHub.com/N6REJ/Bears-Check-Pets/releases/)

![Supports](https://img.shields.io/badge/Supports-Forever-0B68D7)
![Ready for](https://img.shields.io/badge/Ready_for-Forever-darkgreen)
[![curse](https://img.shields.io/badge/Curseforge_Project_ID:-1868971-purple)](https://www.curseforge.com/wow/addons/bears-check-pets)

Checks which Hunter pet skills **you** have learned against every available rank in WoW: Forever (interface 16001) — so you always know what you can teach your pet, and what you still need to go tame to learn.

> **Forever only.** This addon targets World of Warcraft: Forever (interface 16001) exclusively. It is not built for, tested on, or supported on retail or Classic — the `.toc` declares `AllowLoadGameType: camelot, forever` / `ExcludeLoadGameType: standard, classic`, and a runtime guard makes it inert if force-loaded elsewhere.

## Features

- **One row per skill rank** (all 153 ranks across 31 abilities): each row shows the ability's progression as **Rank N of M** (e.g. "Bite — Rank 4 of 8"; totals vary per ability — Bite/Claw go to 8, Great Stamina/Natural Armor to 10), plus required pet level, training points, and where to get it. Click any row for a details window with your pet's readiness, the full rank progression of that ability (which ranks you know and which your pet knows), and all sources: every source beast with family, level, elite status, and zone/coordinates, or every faction-appropriate pet trainer with faction, level, and zone/coordinates. A teal **+N more v** link on multi-source rows opens the same window. Click a beast's name in that window to open a popup with its 3D model; drag inside the model to rotate it. Click a beast's location and coordinates to open the world map with a pin on its spawn point.
- **Gold = known.** A rank shown in gold is one *you the Hunter* have learned and can teach any eligible pet right now via Beast Training. The row also tells you when your pet already knows it.
- **Big banner on learning.** The moment you learn a new pet skill (by taming, from a pet trainer, or at Beast Training) a large "YOU LEARNED A NEW PET SKILL" banner shows the skill name and rank in huge letters. Toggle with `/bcp banner on|off`.
- **Hide options (checkboxes, remembered):** **Hide known** removes every rank you have already learned from the list; **Hide known below current** keeps only the highest rank you know per skill and hides the lower learned ranks (so "Bite Rank 1–3 of 8" collapse into just "Bite Rank 3 of 8" once you know 3), while ranks you don't know stay visible.
- **Searchable and filterable:** the search box matches skill name, rank (e.g. "rank 4"), pet family, and source beast names. Filter buttons: All ranks · Can teach now (learned + your pet's family/level) · Not learned yet · My pet's family. Plus a **Source** dropdown (All sources / Tame to learn / Pet trainer) and a **Family** dropdown (All families / My pet's family / any specific family). The header shows how many ranks are currently showing.
- **Tooltips** show the full detail per rank: your learned state, your pet's state, pet level, training-point cost, eligible families, and the beasts that teach it (trainer price where relevant). The details window shows attack speed and sortable source columns (click headers); Escape closes addon windows.
- **Header summary:** ranks you know (e.g. 23 of 152), your pet's family and level, and training points spent/total.
- **Automatic tracking, three ways:** your spell scan at login (finds ranks learned before install), the "You have learned..." chat line / learned-spell event live, and reading the Beast Training window. Saved per character; the learned set only grows.
- **Mark by hand** (optional button in the window) for any rank the game hasn't shown you — game-verified ranks can't be unmarked.
- **Movable minimap button** (wolf icon): left-click opens the checker, right-click opens it filtered to ranks you haven't learned yet. Hover shows your known/total count. Drag it (or double-click to reset) — its position is remembered.
- **Movable window**: drag the header/title bar anywhere; the position is remembered between sessions. Double-click the title (or `/bcp resetpos`) to recenter.

## How "known" works

Learning a pet rank gives *your Hunter* a spell of their own. The addon checks every rank's hunter spell with `C_SpellBook.IsSpellKnown` and records the rank as known. A tamed beast's own spellbook is deliberately **not** used for this: a beast arrives already knowing its abilities before you have learned them.

## Installation

1. Copy the `Bears-Check-Pets` folder into your `Interface/AddOns` directory.
2. Enable the addon in-game.

## Commands

| Command | Description |
|---|---|
| `/bcp`, `/bearscheckpets`, or `/checkpets` | Open/close the checker window |
| `/bcp missing` (also `/checkpets missing`) | Open filtered to ranks you have not learned yet |
| `/bcp scan` | Re-scan your spells for learned ranks |
| `/bcp banner on\|off` | Toggle the big YOU LEARNED banner |
| `/bcp hideknown on\|off` | Hide ranks you have already learned |
| `/bcp hidebelow on\|off` | Hide lower learned ranks (keeps your best rank) |
| `/bcp resetpos` | Reset window + minimap button positions |
| `/bcp debug` | Show the detection debug log |

## Notes

- Ranks your pet can learn depend on its family and level; the "Can teach now" filter accounts for both, plus your available training points are shown in the header.
- Trainer-taught ranks (resistances, Great Stamina, Natural Armor, Growl ranks) show the pet trainer price; taming-taught ranks show the lowest-level beast that teaches them, with more beast names in the tooltip.
- Pet skill data (abilities, families, source beasts, trainers) is derived from [TrueshotLodge](https://github.com/chazlander/TrueshotLodge) by chazlander under the MIT License — see `NOTICE.md`. Forever-only abilities and families are included.

## License

MIT License — see `LICENSE`. Third-party data notices: `NOTICE.md`.

## Support

If you enjoy this addon, you can support development with a donation:

[![Donate with PayPal](https://img.shields.io/badge/Donate-PayPal-blue?logo=paypal)](https://www.paypal.me/BearLeeAble)
