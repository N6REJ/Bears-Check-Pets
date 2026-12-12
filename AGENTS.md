# Project guidance

- Scope: this addon uses only the repository at `E:\wow\Bears-do-they-know-this` and this test install: `C:\Gaming\World of Warcraft\_forever_\Interface\AddOns\Bears-do-they-know-this`. Do not read, search, edit, or use files from other projects (packaging/CI files copied from Bears-Hot-Swap at creation time are already in this repo).
- Bears-do-they-know-this targets World of Warcraft: Forever only (interface 16001). Keep it Lua 5.1 compatible and dependency-free (no Ace3 bundled).
- Keep the folder name, TOC filename, addon name, and SavedVariables prefix (`BearsDoTheyKnowDB`) consistent.
- Register runtime files in `Bears-do-they-know-this.toc`.
- Pet data in `data/` is derived from TrueshotLodge (MIT, see `NOTICE.md`) — keep the attribution header when updating it.
- "Known" means the Hunter has learned the rank (can teach it via Beast Training), tracked per character in `DB.known`/`DB.marked`. Never treat a tamed beast's own spellbook as proof the hunter learned a rank.
- Update `README.md` and `CHANGELOG.md` when behavior changes.
- ALWAYS sync repo and test install after every edit: run `powershell -File .\sync-test.ps1` in the repo root, which mirrors `E:\wow\Bears-do-they-know-this` to `C:\Gaming\World of Warcraft\_forever_\Interface\AddOns\Bears-do-they-know-this` and verifies every file hash matches. Never leave them out of sync; report the sync result when finishing.
