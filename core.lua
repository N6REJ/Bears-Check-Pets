-- core.lua: Bears Check Pets
-- Tracks which Hunter pet skill ranks YOU (the hunter) have learned -- the ranks
-- listed in your Beast Training window, which you can teach to any eligible pet --
-- and compares them against every available rank in data/Abilities.lua.
--
-- Detection (union of three sources, saved per character):
--   1. Spell scan: learning a rank gives the hunter their own spell (learn_id);
--      C_SpellBook.IsSpellKnown(learn_id) finds ranks learned before install.
--   2. Live learning: LEARNED_SPELL_IN_TAB + the "You have learned..." chat line.
--   3. Beast Training window via the trainer API (TRAINER_SHOW / TRAINER_UPDATE).
-- The set only ever grows: a hunter cannot unlearn a rank.
--
-- Note: a tamed beast's own spellbook is NOT a guide to what you have learned --
-- a beast arrives knowing its abilities before you have learned them.
-- Built for WoW: Forever (interface 16001). Lua 5.1 compatible.

BearsCheckPetsDB = BearsCheckPetsDB or {}

local _, BCP = ...
_G.BCP = BCP
BCP.ADDON = "BearsCheckPets"

local PREFIX = "|cff33ff99Bears Check Pets:|r "

local function InitDB()
    BearsCheckPetsDB = BearsCheckPetsDB or {}
    local db = BearsCheckPetsDB
    db.known = db.known or {}   -- [pet spell_id] = true, verified by the game
    db.marked = db.marked or {} -- [pet spell_id] = true, marked by hand
    if db.minimapAngle == nil then db.minimapAngle = 45 end
    if db.showBanner == nil then db.showBanner = true end
    BCP.DB = db
    return db
end
BCP.InitDB = InitDB

-- Forever inherits Midnight's secret values: never do logic/comparisons on a
-- secret. Plain() drops the value to nil when it is secret.
local function Plain(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end
BCP.Plain = Plain

local function Debug(msg)
    BCP.DebugLog = BCP.DebugLog or {}
    table.insert(BCP.DebugLog, date("%H:%M:%S") .. " " .. tostring(msg))
    if #BCP.DebugLog > 200 then table.remove(BCP.DebugLog, 1) end
end
BCP.Debug = Debug

-- Forever only. The TOC excludes standard (retail) and classic clients; this is a
-- belt-and-braces runtime check so the addon never half-runs on another client.
local function IsForever()
    local ok, version = pcall(function() return select(4, GetBuildInfo()) end)
    version = ok and tonumber(version) or nil
    if version and version >= 16000 and version < 20000 then return true end
    if WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT then return true end
    return false
end
BCP.IsForever = IsForever

local function IsHunter()
    local _, token = UnitClass("player")
    return Plain(token) == "HUNTER"
end
BCP.IsHunter = IsHunter

-- ---------------------------------------------------------------- data indexes
local bySpellId, byLearnId, byNameKey
local function BuildIndexes()
    if bySpellId then return end
    bySpellId, byLearnId, byNameKey = {}, {}, {}
    for key, ability in pairs(BCP.TameableAbilities or {}) do
        if not ability.attack_speed then
            byNameKey[key] = ability
            -- also index by lowercase English name for the chat-line fallback
            byNameKey[ability.name:lower()] = ability
            for i, rank in ipairs(ability.ranks) do
                local rankNo = rank.rank or i
                if rank.spell_id then
                    bySpellId[rank.spell_id] = { ability = ability, rank = rank, rankNo = rankNo }
                end
                if rank.learn_id and rank.spell_id then
                    byLearnId[rank.learn_id] = rank.spell_id
                end
            end
        end
    end
end

-- Any spell id (a pet rank's own id, or the hunter spell that teaches it) -> pet spell_id.
function BCP.RankSpellOf(spellId)
    if not spellId then return nil end
    BuildIndexes()
    if bySpellId[spellId] then return spellId end
    return byLearnId[spellId]
end

function BCP.AbilityOfSpell(spellId)
    BuildIndexes()
    local entry = spellId and bySpellId[spellId]
    return entry and entry.ability or nil, entry and entry.rank or nil, entry and entry.rankNo or nil
end

function BCP.AbilityNamed(name)
    if not name then return nil end
    BuildIndexes()
    return byNameKey[tostring(name):lower()]
end

function BCP.AllAbilities()
    BuildIndexes()
    return BCP.TameableAbilities or {}
end

function BCP.TotalRanks()
    BuildIndexes()
    local n = 0
    for _, ability in pairs(BCP.TameableAbilities or {}) do
        if not ability.attack_speed then n = n + #ability.ranks end
    end
    return n
end

-- ---------------------------------------------------------------- known state
-- Returns true when this call newly recorded the rank. When `banner` is true the
-- big learned banner is shown (live learning only; the login scan stays silent).
local function MarkKnown(spellId, banner)
    local db = InitDB()
    spellId = BCP.RankSpellOf(tonumber(spellId))
    if not spellId or db.known[spellId] then return false end
    db.known[spellId] = true
    db.marked[spellId] = nil
    Debug("learned rank spell " .. spellId)
    if banner and db.showBanner and BCP.ShowLearnBanner then
        local ability, rank, rankNo = BCP.AbilityOfSpell(spellId)
        if ability then BCP.ShowLearnBanner(ability, rank, rankNo) end
    end
    return true
end

function BCP.MarkKnown(spellId, banner)
    return MarkKnown(spellId, banner)
end

function BCP.IsVerified(spellId)
    local db = BCP.DB
    spellId = BCP.RankSpellOf(tonumber(spellId))
    return spellId ~= nil and db ~= nil and db.known[spellId] == true
end

function BCP.IsKnown(spellId)
    local db = BCP.DB
    spellId = BCP.RankSpellOf(tonumber(spellId))
    if not spellId or not db then return false end
    return db.known[spellId] == true or db.marked[spellId] == true
end

-- Manual mark (UI click). A game-verified rank cannot be unmarked.
function BCP.SetMarked(spellId, known)
    local db = InitDB()
    spellId = BCP.RankSpellOf(tonumber(spellId))
    if not spellId then return false end
    if db.known[spellId] then return known end
    if known then db.marked[spellId] = true else db.marked[spellId] = nil end
    return true
end

function BCP.KnownCount()
    local db = BCP.DB
    if not db then return 0 end
    local n = 0
    for id in pairs(db.known) do if BCP.AbilityOfSpell(id) then n = n + 1 end end
    for id in pairs(db.marked) do if BCP.AbilityOfSpell(id) and not db.known[id] then n = n + 1 end end
    return n
end

-- ---------------------------------------------------------------- detection 1: spell scan
local function KnowsSpell(id)
    if not id then return false end
    if type(IsPlayerSpell) == "function" then
        local ok, v = pcall(IsPlayerSpell, id)
        if ok and Plain(v) == true then return true end
    end
    local isKnown = C_SpellBook and C_SpellBook.IsSpellKnown
    if isKnown then
        local ok, v = pcall(isKnown, id)
        if ok and Plain(v) == true then return true end
    end
    return false
end

local scanDone = false
local function ScanKnownSpells(bannerNew)
    if not IsHunter() then return 0 end
    InitDB()
    BuildIndexes()
    local found = 0
    for learnId, petSpellId in pairs(byLearnId) do
        if KnowsSpell(learnId) and MarkKnown(petSpellId, bannerNew) then
            found = found + 1
        end
    end
    if found > 0 then Debug("spell scan found " .. found .. " ranks") end
    return found
end
BCP.ScanKnownSpells = ScanKnownSpells

-- ---------------------------------------------------------------- detection 2: Beast Training window
local function trainerCall(name, ...)
    local fn = _G[name]
    if type(fn) ~= "function" and C_Trainer then fn = C_Trainer[name] end
    if type(fn) ~= "function" then return nil end
    return fn(...)
end

local STATUSES = { available = true, unavailable = true, used = true, header = true }

local function serviceSpellId(index)
    local link = trainerCall("GetTrainerServiceItemLink", index)
    if type(link) == "string" then
        local id = link:match("spell:(%d+)")
        if id then return tonumber(id) end
    end
    if C_TooltipInfo and C_TooltipInfo.GetTrainerService then
        local ok, data = pcall(C_TooltipInfo.GetTrainerService, index)
        if ok and type(data) == "table" and type(data.id) == "number" then
            return data.id
        end
    end
    return nil
end

local function isBeastTrainingWindow()
    if UnitExists("npc") then
        local fam = Plain(UnitCreatureFamily and UnitCreatureFamily("npc"))
        if fam then return true end
        local isBeast = Plain(UnitIsBeast and UnitIsBeast("npc"))
        return isBeast == true
    end
    return true -- Beast Training opens with no npc at all
end

local function RecordTrainerWindow()
    if not IsHunter() then return end
    InitDB()
    BuildIndexes()
    local n = trainerCall("GetNumTrainerServices")
    if type(Plain(n)) ~= "number" then return end
    local allLearned = isBeastTrainingWindow()
    local count, learned = 0, 0
    for i = 1, n do
        local name, rank, category = trainerCall("GetTrainerServiceInfo", i)
        if type(name) == "table" then
            local t = name
            name = t.serviceName or t.name
            rank = t.serviceSubText or t.subText or t.rank
            category = t.serviceType or t.category
        end
        if STATUSES[rank] then category = category or rank; rank = nil end
        if type(category) == "string" and category ~= "header" and name then
            local spellId = BCP.RankSpellOf(serviceSpellId(i))
            if spellId then
                count = count + 1
                if allLearned or category == "used" then
                    if MarkKnown(spellId, true) then learned = learned + 1 end
                end
            end
        end
    end
    Debug("trainer window: " .. count .. " pet ranks, " .. learned .. " newly learned")
    if learned > 0 and BCP.RefreshUI then BCP.RefreshUI() end
end

-- ---------------------------------------------------------------- detection 3: chat line + learned event
local learnPatterns = {}
do
    local texts = { ERR_LEARN_ABILITY_S, ERR_LEARN_SPELL_S,
        "You have learned a new ability: %s.", "You have learned a new spell: %s." }
    for i = 1, #texts do
        local text = texts[i]
        if type(text) == "string" and text:find("%%s") then
            local pattern = "^" .. text:gsub("%%s", "\0"):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("%z", "(.+)") .. "$"
            learnPatterns[#learnPatterns + 1] = pattern
        end
    end
end

local function LearnedFromText(what)
    local id = tonumber(tostring(what):match("spell:(%d+)"))
    if id and MarkKnown(id, true) then
        if BCP.RefreshUI then BCP.RefreshUI() end
        return true
    end
    -- Fallback for a link with no usable id: name (+ rank in parens).
    local plain = tostring(what)
        :gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        :gsub("|H.-|h", ""):gsub("|h", "")
        :gsub("^%[", ""):gsub("%]$", "")
    local name, rankText = plain:match("^(.-)%s*%((.-)%)$")
    name = name or plain
    local ability = BCP.AbilityNamed(name)
    if not ability then
        Debug("learned-line for unknown ability: " .. plain)
        return false
    end
    if not rankText and id and C_Spell and C_Spell.GetSpellSubtext then
        local ok, sub = pcall(C_Spell.GetSpellSubtext, id)
        if ok and type(sub) == "string" and sub ~= "" then rankText = sub end
    end
    local rankNo = tonumber(tostring(rankText or ""):match("%d+"))
    if not rankNo and #ability.ranks > 1 then
        Debug("learned-line without rank, open Beast Training: " .. plain)
        return false
    end
    rankNo = rankNo or 1
    for i, rank in ipairs(ability.ranks) do
        if (rank.rank or i) == rankNo then
            local isNew = MarkKnown(rank.spell_id, true)
            if isNew and BCP.RefreshUI then BCP.RefreshUI() end
            return isNew
        end
    end
    return false
end
BCP.LearnedFromText = LearnedFromText

-- ---------------------------------------------------------------- pet info
function BCP.PetFamily()
    local fam = Plain(UnitCreatureFamily and UnitCreatureFamily("pet"))
    if type(fam) == "string" and BCP.TameableFamilies and BCP.TameableFamilies[fam] then
        return fam
    end
    return nil -- no pet, or a localized family name we cannot match to the data
end

function BCP.PetLevel()
    if not UnitExists("pet") then return nil end
    local lvl = Plain(UnitLevel("pet"))
    return type(lvl) == "number" and lvl or nil
end

-- Returns total, spent training points for the active pet (nil when unavailable).
function BCP.PetTrainingPoints()
    if not (C_PetInfo and C_PetInfo.GetPetTrainingPoints) then return nil, nil end
    local ok, total, spent = pcall(C_PetInfo.GetPetTrainingPoints)
    if not ok then return nil, nil end
    total, spent = Plain(total), Plain(spent)
    if type(total) ~= "number" or type(spent) ~= "number" then return nil, nil end
    return total, spent
end

-- Spell ids the ACTIVE pet itself knows (its own spellbook). Resolve each to a
-- pet rank spell_id when possible. This is about the pet, not about you.
function BCP.PetKnownRanks()
    local set = {}
    if not UnitExists("pet") then return set end
    local getInfo = C_SpellBook and C_SpellBook.GetSpellBookItemInfo
    if not getInfo then return set end
    for i = 1, 120 do
        local ok, info = pcall(getInfo, i, "pet")
        if not ok or info == nil then break end
        if type(info) == "table" then
            local id = Plain(info.spellID or info.id)
            local rankSpell = BCP.RankSpellOf(tonumber(id))
            if rankSpell then set[rankSpell] = true end
        end
    end
    return set
end

-- Does this pet family have this rank in the data? (nil families = unknown pet.)
function BCP.FamilyCanLearn(ability, petFamily)
    if not petFamily then return true end
    if not ability.learned_by or #ability.learned_by == 0 then return true end
    for _, fam in ipairs(ability.learned_by) do
        if fam == petFamily then return true end
    end
    return false
end

-- ---------------------------------------------------------------- events + slash
local evt = CreateFrame("Frame")
-- pcall every registration: an unknown event for this client (e.g.
-- LEARNED_SPELL_IN_TAB does not exist on Forever) raises an error that would
-- abort the rest of this file. The handler branches on event names, so events
-- that never fire are simply skipped.
for _, event in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "SPELLS_CHANGED",
    "LEARNED_SPELL_IN_TAB", "CHAT_MSG_SYSTEM", "TRAINER_SHOW", "TRAINER_UPDATE", "UNIT_PET",
}) do
    pcall(evt.RegisterEvent, evt, event)
end
evt:SetScript("OnEvent", function(self, event, arg1)
    -- Forever only: the TOC already excludes standard/classic clients, but if
    -- the addon is force-loaded elsewhere, do nothing except say so once.
    if not IsForever() then
        if event == "PLAYER_LOGIN" then
            print(PREFIX .. "this addon is built for World of Warcraft: Forever only; it is inactive here.")
        end
        return
    end

    local ok, err = pcall(function()
        if event == "PLAYER_LOGIN" then
            InitDB()
        elseif event == "PLAYER_ENTERING_WORLD" then
            if IsHunter() then
                local isFirst = not scanDone
                scanDone = true
                local found = ScanKnownSpells(not isFirst)
                if isFirst then
                    print(PREFIX .. "you know " .. BCP.KnownCount() .. " of " ..
                        BCP.TotalRanks() .. " pet skill ranks. " ..
                        "|cff2fd5c5/bcp|r opens the checker.")
                end
                if found > 0 and BCP.RefreshUI then BCP.RefreshUI() end
            end
        elseif event == "SPELLS_CHANGED" or event == "PLAYER_LEVEL_UP" then
            if IsHunter() and scanDone then
                if ScanKnownSpells(true) > 0 and BCP.RefreshUI then BCP.RefreshUI() end
            end
        elseif event == "LEARNED_SPELL_IN_TAB" then
            if IsHunter() and tonumber(Plain(arg1)) then
                if MarkKnown(tonumber(Plain(arg1)), true) and BCP.RefreshUI then BCP.RefreshUI() end
            end
        elseif event == "CHAT_MSG_SYSTEM" then
            if IsHunter() and type(arg1) == "string" then
                local text = Plain(arg1)
                if type(text) == "string" then
                    for _, pattern in ipairs(learnPatterns) do
                        local what = text:match(pattern)
                        if what then LearnedFromText(what); break end
                    end
                end
            end
        elseif event == "TRAINER_SHOW" or event == "TRAINER_UPDATE" then
            RecordTrainerWindow()
        elseif event == "UNIT_PET" then
            if BCP.RefreshUI then BCP.RefreshUI() end
        end
    end)
    if not ok then Debug("event " .. tostring(event) .. " error: " .. tostring(err)) end
end)

SLASH_BCP1 = "/bcp"
SLASH_BCP2 = "/bearscheckpets"
SLASH_BCP3 = "/checkpets"
SlashCmdList["BCP"] = function(msg)
    if not IsForever() then
        print(PREFIX .. "this addon only works on World of Warcraft: Forever.")
        return
    end
    InitDB()
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "" or msg == "ui" or msg == "window" or msg == "show" then
        if BCP.ToggleUI then BCP.ToggleUI() end
    elseif msg == "scan" then
        local found = ScanKnownSpells(false)
        print(PREFIX .. "scan complete: " .. BCP.KnownCount() .. " of " ..
            BCP.TotalRanks() .. " ranks known (" .. found .. " newly found).")
        if BCP.RefreshUI then BCP.RefreshUI() end
    elseif msg == "banner on" then
        BearsCheckPetsDB.showBanner = true
        print(PREFIX .. "learned banner on.")
    elseif msg == "banner off" then
        BearsCheckPetsDB.showBanner = false
        print(PREFIX .. "learned banner off.")
    elseif msg == "hideknown on" or msg == "hideknown off" then
        BearsCheckPetsDB.hideKnown = msg:match(" on$") ~= nil
        if BCP.RefreshChecks then BCP.RefreshChecks() end
        if BCP.RefreshUI then BCP.RefreshUI() end
        print(PREFIX .. "hide known: " .. (BearsCheckPetsDB.hideKnown and "on" or "off"))
    elseif msg == "hidebelow on" or msg == "hidebelow off" then
        BearsCheckPetsDB.hideKnownBelow = msg:match(" on$") ~= nil
        if BCP.RefreshChecks then BCP.RefreshChecks() end
        if BCP.RefreshUI then BCP.RefreshUI() end
        print(PREFIX .. "hide known below current: " .. (BearsCheckPetsDB.hideKnownBelow and "on" or "off"))
    elseif msg == "resetpos" then
        if BCP.ResetWindowPos then BCP.ResetWindowPos() end
        if BCP.ResetMinimapButton then BCP.ResetMinimapButton() end
        print(PREFIX .. "window and minimap button positions reset.")
    elseif msg == "missing" then
        if BCP.ToggleUI then BCP.ToggleUI("missing") end
    elseif msg == "debug" then
        print(PREFIX .. "debug log (last lines):")
        for _, line in ipairs(BCP.DebugLog or {}) do print("  " .. line) end
    else
        print(PREFIX .. "commands:")
        print("  /bcp            open the checker window")
        print("  /bcp missing    open, filtered to ranks you have not learned yet")
        print("  /bcp scan       re-scan your spells for learned ranks")
        print("  /bcp banner on|off  toggle the big YOU LEARNED banner")
        print("  /bcp hideknown on|off   hide ranks you have already learned")
        print("  /bcp hidebelow on|off   hide lower learned ranks (keeps your best rank)")
        print("  /bcp resetpos       reset window + minimap button positions")
        print("  /bcp debug      show the detection debug log")
    end
end
