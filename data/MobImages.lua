-- Static fallback images for beasts whose 3D model does not load on WoW: Forever.
-- Keyed by NPC id. Images were supplied by the user from Wowhead screenshots
-- and CreatureDisplayInfo captures, then converted to TGA.
local _, Addon = ...

local BASE = "Interface\\AddOns\\Bears-Check-Pets\\media\\mobs\\"

Addon.MobImages = {
  -- Wowhead screenshots.
  [254589] = { texture = BASE .. "vulgara-the-insatiable.tga", width = 300, height = 216 }, -- Vulgara the Insatiable, screenshot 1303781
  [253282] = { texture = BASE .. "shriekling-fledgling.tga", width = 241, height = 300 }, -- Shriekling Fledgling, screenshot 1305035
  [255851] = { texture = BASE .. "mature-paletusk.tga", width = 912, height = 573 }, -- Mature Paletusk, screenshot 1310657
  [256807] = { texture = BASE .. "shore-crawler.tga", width = 300, height = 284 }, -- Shore Crawler, screenshot 1310844
  [266851] = { texture = BASE .. "ukorsbane.tga", width = 1204, height = 1103 }, -- Ukorsbane, screenshot 1303228
  [272389] = { texture = BASE .. "marsh-owl.tga", width = 1188, height = 801 }, -- Marsh Owl, screenshot 1310483
  [276111] = { texture = BASE .. "ghostfang.tga", width = 488, height = 443 }, -- Ghostfang, screenshot 1303895

  -- CreatureDisplayInfo captures (same model can be shared by several NPCs).
  [830] = { texture = BASE .. "sand-crawler.tga", width = 300, height = 300 }, -- Sand Crawler, display 342
  [255901] = { texture = BASE .. "sand-crawler.tga", width = 300, height = 300 }, -- Sand Crawler (Forever)
  [8277] = { texture = BASE .. "rekktilac.tga", width = 300, height = 300 }, -- Rekk'tilac, display 4458
  [12037] = { texture = BASE .. "ursollok.tga", width = 300, height = 300 }, -- Ursol'lok, display 706
  [248299] = { texture = BASE .. "ursollok.tga", width = 300, height = 300 }, -- Elmpaw, display 706
  [259269] = { texture = BASE .. "high-plains-buzzard.tga", width = 300, height = 300 }, -- High Plains Buzzard, display 2305
  [263615] = { texture = BASE .. "krek-the-noxious.tga", width = 300, height = 300 }, -- Krek the Noxious, display 143766
  [263935] = { texture = BASE .. "old-rusthowl.tga", width = 300, height = 300 }, -- Old Rusthowl, display 9567
  [266862] = { texture = BASE .. "juvenile-paletusk.tga", width = 300, height = 300 }, -- Juvenile Paletusk, display 144906
}
