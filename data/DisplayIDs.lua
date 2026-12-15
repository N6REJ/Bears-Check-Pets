-- Model display IDs for beasts whose NPC ID does not load a model on Forever.
-- Keyed by NPC id -> display id.
-- Sourced from cmangos classic-db creature_template (Classic 1.12.1) for beasts
-- that had no model file in the client dump; display IDs match Forever's
-- CreatureDisplayInfo (verified: Forest Spider 30 -> 382).
local _, Addon = ...
Addon.DisplayIDs = {
  [118] = 11415,   -- Prowler
  [462] = 507,     -- Vultros
  [1140] = 11316,  -- Razormaw Matriarch
  [1922] = 380,    -- Gray Forest Wolf
  [4127] = 2710,   -- Hecklefang Hyena
  [4263] = 957,    -- Deepmoss Hatchling
  [5834] = 2702,   -- Azzere the Skyblade
  [8277] = 4458,   -- Rekk'tilac
  [12037] = 706,   -- Ursol'lok
  [12431] = 11413, -- Gorefang
  [14228] = 2714,  -- Giggler
  [14266] = 1103,  -- Shanda the Spinner
  [14268] = 14313, -- Lord Condar

  -- Forever NPCs (display IDs verified against ForeverBeasts / Wowhead).
  [248299] = 706,    -- Elmpaw
  [253282] = 139491, -- Shriekling Fledgling
  [254589] = 136523, -- Vulgara the Insatiable
  [255851] = 3027,   -- Mature Paletusk
  [255901] = 5557,   -- Sand Crawler
  [256807] = 999,    -- Shore Crawler
  [259269] = 2305,   -- High Plains Buzzard
  [263615] = 143766, -- Krek the Noxious
  [263935] = 9567,   -- Old Rusthowl
  [266851] = 1104,   -- Ukorsbane
  [266862] = 144906, -- Juvenile Paletusk
  [272389] = 114497, -- Marsh Owl
  [276111] = 9949,   -- Ghostfang
}
