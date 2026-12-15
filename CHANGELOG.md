# Changelog

## Unreleased
- Fixed map pins by registering the pin template and its mouse handlers; clicking a location now brings the map forward without the details window covering it.
- Clicking a beast's location and coordinates in the details window opens the built-in world map on that spot with a teal pin (pins are placed through the world map's own pin system, like HandyNotes, so they stay put when the map changes; a **Zoom out** button steps up to the parent map and moves the pin to match; hover the pin for the coordinates; click it to get a box with the coords selected, ready for Ctrl+C). Uses the game's own map, no other addon required.
- Clicking a beast's name in the details window opens a popup with its 3D model (rendered from the NPC ID, no image files). Drag inside the model to rotate it; the popup is dark, titled with the beast name, and has a Close button.
- Source column: when several beasts teach a rank, ", +N more" is now a clickable teal **+N more v** link that opens a separate details window; status column widened to fit.
- Details window expanded: your pet's readiness for the rank (family, level, free training points, verdict), the full rank progression of the ability with which ranks you and your pet know, source beasts with family/level/elite, or pet trainer locations (zone + coordinates) for trainer-taught ranks. Clicking any row opens it, and the hover tooltip is scaled up for readability.
- Details window is now nearly opaque (97% black) and wider (940×700), with a fourth **Location** column: source beasts show their zone/map and a representative spawn coordinate decoded from TrueshotLodge's map pins (hover a row to see how many pins it represents), and pet trainers show faction, level, and zone/coordinates.
- Fixed dropdowns/menus not closing on an outside click after being reopened.
- Family filter is now a dropdown (All families / My pet's family / any family), replacing the click-to-cycle button; long dropdowns flip upward when they would run off-screen.
- Renamed to **Bears Check Pets**: repo/addon folder and TOC are `Bears-Check-Pets`, window/tooltip title is "Bears Check Pets", SavedVariables is `BearsCheckPetsDB`, and commands are now `/bcp`, `/bearscheckpets`, `/checkpets`. GitHub repo renamed to `N6REJ/Bears-Check-Pets`.
- Forever only, explicitly: TOC declares `AllowLoadGameType: camelot, forever` and `ExcludeLoadGameType: standard, classic`; a runtime `IsForever()` guard makes the addon inert on other clients (single notice at login, slash commands refuse).
- Source filter is now a real dropdown (All sources / Tame to learn / Pet trainer).
- Fixed second window-build error on Forever: `EditBox` has no `GetFontString`; font changes now go through a guarded helper that uses `GetFontString` when present and falls back to `SetFont`.
- Added persistent checkboxes **Hide known** and **Hide known below current** (keeps only the highest learned rank per skill), with `/bcp hideknown on|off` and `/bcp hidebelow on|off`; window grown to 900x710 to fit the new row.
- Larger window (900x660) and larger text throughout: 22pt title, 15pt header/summary, 15pt rows on 34px rows (was 28px), 24px icons, bigger buttons/search/filters.
- Fixed window-open error on Forever: FontStrings have no `RegisterForDrag` (the invisible header drag strip handles dragging instead); row/filter data moved off frame userdata into side tables.
- Fixed load error on Forever: `LEARNED_SPELL_IN_TAB` is not a known event there (it aborted the rest of core.lua, including slash commands). All event registrations are now pcall-wrapped.
- Added `/checkpets` as an alias for `/bcp`.
- Searchable/filterable skill list: search matches skill name, rank text, pet family, and source beasts; added Source and Family dropdowns, plus a "Showing N" count in the header.
- Movable window (drag the header/title bar; double-click title to recenter) and movable minimap button, both with remembered positions; `/bcp resetpos` resets both.
- Initial release: checker window comparing every available Hunter pet skill rank against the ranks you have learned (gold = learned, teachable via Beast Training), with All / Can teach now / Not learned yet / My pet's family filters, search, and per-rank tooltips (source beasts, trainer price, pet level, training points).
- Big center-screen "YOU LEARNED A NEW PET SKILL" banner (huge letters) whenever you learn a rank live, queued one at a time; `/bcp banner on|off` toggles it.
- Learned-rank detection: hunter spell scan (`C_SpellBook.IsSpellKnown`), learned-spell event + "You have learned..." chat line, and Beast Training window reads; per-character SavedVariables.
- Pet ability/family/source-beast/trainer data derived from TrueshotLodge (MIT, see NOTICE.md), including Forever-only abilities and families.
- Packaging/CI scaffold based on Bears-Hot-Swap (`.pkgmeta`, `.github`), including the CurseForge stats workflow for project 1868971.
