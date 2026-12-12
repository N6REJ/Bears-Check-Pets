# Changelog

## Unreleased
- Added `/checkpets` as an alias for `/bdtk`.
- Searchable/filterable skill list: search matches skill name, rank text, pet family, and source beasts; added Source picker (tame-to-learn vs pet-trainer ranks) and Family picker (all / my pet / specific family), plus a "Showing N" count in the header.
- Movable window (drag the header/title bar; double-click title to recenter) and movable minimap button, both with remembered positions; `/bdtk resetpos` resets both.
- Initial release: checker window comparing every available Hunter pet skill rank against the ranks you have learned (gold = learned, teachable via Beast Training), with All / Can teach now / Not learned yet / My pet's family filters, search, and per-rank tooltips (source beasts, trainer price, pet level, training points).
- Big center-screen "YOU LEARNED A NEW PET SKILL" banner (huge letters) whenever you learn a rank live, queued one at a time; `/bdtk banner on|off` toggles it.
- Learned-rank detection: hunter spell scan (`C_SpellBook.IsSpellKnown`), learned-spell event + "You have learned..." chat line, and Beast Training window reads; per-character SavedVariables.
- Pet ability/family/source-beast/trainer data derived from TrueshotLodge (MIT, see NOTICE.md), including Forever-only abilities and families.
- Packaging/CI scaffold based on Bears-Hot-Swap (`.pkgmeta`, `.github`), including the CurseForge stats workflow for project 1868971.
