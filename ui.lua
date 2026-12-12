-- ui.lua: checker window + the big YOU LEARNED banner for Bears Do They Know This?
-- One row per pet skill rank: gold when YOU have learned it (so you can teach it
-- to a pet), plain when you still need to learn it, with where to get it.

local _, BDTK = ...
local BDTKns = BDTK
_G.BDTK = BDTKns

local GOLD = "|cffffd700"
local TEAL = "|cff2fd5c5"
local GREY = "|cff9d9d9d"
local WHITE = "|cffffffff"

local function Boxed(parent, w, h)
    local f = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(w or 560, h or 340)
    if f.SetBackdrop then
        f:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        f:SetBackdropColor(0, 0, 0, 0.72)
        f:SetBackdropBorderColor(0.85, 0.65, 0.15, 0.9)
    end
    return f
end

local function SpellIcon(spellId)
    if spellId and C_Spell and C_Spell.GetSpellTexture then
        local ok, tex = pcall(C_Spell.GetSpellTexture, spellId)
        tex = ok and BDTKns.Plain(tex)
        if tex then return tex end
    end
    return "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function FormatMoney(copper)
    copper = tonumber(copper) or 0
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    if g > 0 then return string.format("%dg %ds", g, s) end
    if s > 0 then return string.format("%ds %dc", s, c) end
    return c .. "c"
end

local function SourceText(ability, rank)
    if rank.trainer_cost then
        return "Pet Trainer (" .. FormatMoney(rank.trainer_cost) .. ")"
    end
    if rank.npc_ids and #rank.npc_ids > 0 then
        local entries = {}
        for _, id in ipairs(rank.npc_ids) do
            local npc = BDTKns.NPCs and BDTKns.NPCs[id]
            if npc then
                local lvl = ""
                if npc.min and npc.max and npc.min ~= npc.max then
                    lvl = string.format(" (lv %d-%d)", npc.min, npc.max)
                elseif npc.min then
                    lvl = string.format(" (lv %d)", npc.min)
                end
                entries[#entries + 1] = { text = npc.name .. lvl, min = npc.min or 999, name = npc.name }
            end
        end
        table.sort(entries, function(a, b)
            if a.min ~= b.min then return a.min < b.min end
            return a.name < b.name
        end)
        if #entries == 0 then return "Unknown source" end
        local text = "Tame: " .. entries[1].text
        if #entries > 1 then text = text .. ", +" .. (#entries - 1) .. " more" end
        return text
    end
    if ability.trainer then return "Pet Trainer" end
    return "Unknown source"
end

local function SourceBeastNames(rank)
    local names = {}
    if rank.npc_ids then
        for _, id in ipairs(rank.npc_ids) do
            local npc = BDTKns.NPCs and BDTKns.NPCs[id]
            if npc then names[#names + 1] = npc.name end
        end
    end
    return names
end

-- ---------------------------------------------------------------- big banner
local banner, bannerName, bannerSub, bannerPhase, bannerTimer
local bannerQueue = {}

local function BannerNext()
    local item = table.remove(bannerQueue, 1)
    if not item then
        banner:Hide()
        bannerPhase = nil
        return
    end
    bannerName:SetText(item.name)
    bannerSub:SetText(item.sub)
    banner:SetAlpha(0)
    banner:Show()
    bannerPhase, bannerTimer = "in", 0
end

local function BuildBanner()
    if banner then return end
    banner = Boxed(UIParent, 700, 190)
    banner:SetPoint("CENTER", UIParent, "CENTER", 0, 140)
    banner:SetFrameStrata("HIGH")
    banner:SetFrameLevel(50)
    banner:EnableMouse(true)
    banner:SetScript("OnMouseDown", function() bannerPhase = "out" end)

    local top = banner:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    top:SetPoint("TOP", banner, "TOP", 0, -18)
    top:SetTextColor(1, 0.84, 0.25)
    top:SetText("YOU LEARNED A NEW PET SKILL")

    bannerName = banner:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    bannerName:SetFont("Fonts\\FRIZQT__.TTF", 44, "OUTLINE")
    bannerName:SetPoint("TOP", banner, "TOP", 0, -58)
    bannerName:SetTextColor(1, 0.95, 0.75)

    bannerSub = banner:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    bannerSub:SetPoint("TOP", banner, "TOP", 0, -122)
    bannerSub:SetTextColor(0.85, 0.85, 0.85)

    banner:SetScript("OnUpdate", function(self, elapsed)
        if not bannerPhase then return end
        bannerTimer = bannerTimer + elapsed
        if bannerPhase == "in" then
            local a = math.min(1, bannerTimer / 0.35)
            self:SetAlpha(a)
            if a >= 1 then bannerPhase, bannerTimer = "hold", 0 end
        elseif bannerPhase == "hold" then
            if bannerTimer >= 4 then bannerPhase, bannerTimer = "out", 0 end
        elseif bannerPhase == "out" then
            local a = math.max(0, 1 - bannerTimer / 0.5)
            self:SetAlpha(a)
            if a <= 0 then BannerNext() end
        end
    end)
    banner:Hide()
end

function BDTKns.ShowLearnBanner(ability, rank, rankNo)
    BuildBanner()
    local sub = ability.name
    if rankNo then sub = ability.name .. " — Rank " .. rankNo .. " of " .. #ability.ranks end
    sub = sub .. "   •   You can now teach this to your pet"
    bannerQueue[#bannerQueue + 1] = { name = ability.name:upper(), sub = sub }
    if not bannerPhase then BannerNext() end
end

-- ---------------------------------------------------------------- main window
local frame, summary, scrollChild, searchBox, markButton
local rows = {}
local filterButtons = {}
local activeFilter = "all"
local sourceFilter = "all" -- "all" | "tame" | "trainer"
local familyFilter = nil    -- nil = all families, "mypet", or a family name
local markMode = false

local ROW_H = 28

local function BuildRows()
    local function MakeRow(parent)
        local row = Boxed(parent, 604, ROW_H - 2)
        row:SetBackdropBorderColor(0.35, 0.35, 0.35, 0.6)
        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(22, 22)
        icon:SetPoint("LEFT", row, "LEFT", 4, 0)
        local name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        name:SetPoint("LEFT", icon, "RIGHT", 8, 0)
        name:SetWidth(270)
        name:SetJustifyH("LEFT")
        local status = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        status:SetPoint("RIGHT", row, "RIGHT", -8, 0)
        status:SetWidth(270)
        status:SetJustifyH("RIGHT")
        local hit = CreateFrame("Button", nil, row)
        hit:SetAllPoints(row)
        hit:SetScript("OnClick", function()
            if not markMode or not row.data then return end
            local spellId = row.data.spell_id
            if BDTKns.IsVerified(spellId) then return end
            BDTKns.SetMarked(spellId, not BDTKns.IsKnown(spellId))
            BDTKns.RefreshUI()
        end)
        hit:SetScript("OnEnter", function(self)
            local d = row.data
            if not d then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(d.ability.name .. " — Rank " .. d.rankNo .. " of " .. #d.ability.ranks, 1, 0.84, 0.25)
            GameTooltip:AddLine(d.known and "You have learned this — teachable via Beast Training."
                or "You have not learned this yet.", 1, 1, 1, true)
            GameTooltip:AddLine("Your pet: " .. (d.petKnows and "knows it" or "does not know it"), 0.8, 0.8, 0.8)
            local r = d.rank
            GameTooltip:AddLine("Pet must be level " .. (r.pet_level or 1) .. "+  •  " ..
                (r.training_cost or 0) .. " training points", 0.8, 0.8, 0.8)
            if d.source then GameTooltip:AddLine(d.source, 0.6, 0.9, 0.6, true) end
            local names = d.beastNames
            if names and #names > 0 then
                local shown = {}
                for i = 1, math.min(6, #names) do shown[#shown + 1] = names[i] end
                GameTooltip:AddLine("Beasts: " .. table.concat(shown, ", ") ..
                    (#names > 6 and (" (+" .. (#names - 6) .. " more)") or ""), 0.7, 0.7, 0.7, true)
            end
            local fams = d.ability.learned_by
            if fams and #fams > 0 then
                GameTooltip:AddLine("Pet families: " .. table.concat(fams, ", "), 0.7, 0.7, 0.7, true)
            elseif d.ability.trainer then
                GameTooltip:AddLine("All pet families (pet trainer).", 0.7, 0.7, 0.7, true)
            end
            if markMode and not d.verified then
                GameTooltip:AddLine("Click to mark known/not known by hand.", 1, 0.85, 0.4)
            end
            GameTooltip:Show()
        end)
        hit:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return { frame = row, icon = icon, name = name, status = status }
    end
    return MakeRow
end

local makeRow
local function GetRow(i)
    if not rows[i] then
        rows[i] = makeRow(scrollChild)
    end
    return rows[i]
end

local function BuildDisplayList()
    local list = {}
    local petFamily = BDTKns.PetFamily()
    local petLevel = BDTKns.PetLevel()
    local petKnows = BDTKns.PetKnownRanks()
    local query = searchBox and searchBox:GetText():lower() or ""
    if query == "" then query = nil end

    local abilities = {}
    for _, ability in pairs(BDTKns.AllAbilities()) do
        if not ability.attack_speed then abilities[#abilities + 1] = ability end
    end
    table.sort(abilities, function(a, b) return a.name < b.name end)

    for _, ability in ipairs(abilities) do
        for i, rank in ipairs(ability.ranks) do
            local rankNo = rank.rank or i
            local spellId = rank.spell_id
            local known = spellId and BDTKns.IsKnown(spellId) or false
            local verified = spellId and BDTKns.IsVerified(spellId) or false
            local famOk = BDTKns.FamilyCanLearn(ability, petFamily)
            local lvlOk = (petLevel == nil) or ((rank.pet_level or 1) <= petLevel)
            local canTeachNow = known and famOk and lvlOk
            local pass = true
            if activeFilter == "teach" then pass = canTeachNow
            elseif activeFilter == "missing" then pass = not known
            elseif activeFilter == "family" then pass = famOk
            end
            -- Source filter: tame-to-learn vs pet-trainer ranks.
            if pass and sourceFilter ~= "all" then
                local fromTrainer = ability.trainer == true or rank.trainer_cost ~= nil
                if sourceFilter == "trainer" and not fromTrainer then pass = false end
                if sourceFilter == "tame" and fromTrainer then pass = false end
            end
            -- Family picker: nil = all, "mypet", or a specific family name.
            if pass and familyFilter ~= nil then
                local want = familyFilter == "mypet" and petFamily or familyFilter
                if want and not BDTKns.FamilyCanLearn(ability, want) then pass = false end
            end
            if pass and query then
                -- Match ability name, "name rank N", families, and source beasts,
                -- so queries like "bite", "rank 4", "wolf" or a beast name all hit.
                local hay = ability.name:lower() .. " rank " .. rankNo .. " " ..
                    ability.name:lower() .. rankNo .. " " ..
                    table.concat(ability.learned_by or {}, " "):lower()
                if ability.trainer then hay = hay .. " trainer" end
                if not hay:find(query, 1, true) then
                    pass = false
                    for _, n in ipairs(SourceBeastNames(rank)) do
                        if n:lower():find(query, 1, true) then pass = true; break end
                    end
                end
            end
            if pass then
                list[#list + 1] = {
                    ability = ability, rank = rank, rankNo = rankNo, spell_id = spellId,
                    known = known, verified = verified, famOk = famOk,
                    petKnows = petKnows[spellId] == true,
                    canTeachNow = canTeachNow,
                    source = SourceText(ability, rank),
                    beastNames = SourceBeastNames(rank),
                }
            end
        end
    end
    return list
end

local function Refresh()
    if not frame or not frame:IsShown() then return end
    local list = BuildDisplayList()

    local petFamily = BDTKns.PetFamily()
    local petLevel = BDTKns.PetLevel()
    local total, spent = BDTKns.PetTrainingPoints()
    local petText = "no pet"
    if petFamily then
        petText = petFamily .. (petLevel and (" (Lv " .. petLevel .. ")") or "")
    elseif UnitExists("pet") then
        petText = "pet (family not recognized)"
    end
    local pointsText = ""
    if total then pointsText = string.format("  •  Training points: %d spent / %d total", spent or 0, total) end

    if BDTKns.IsHunter() then
        summary:SetText(string.format("You know %s%d|r of %d pet skill ranks  •  Pet: %s%s  •  Showing: %d",
            TEAL, BDTKns.KnownCount(), BDTKns.TotalRanks(), petText, pointsText, #list))
    else
        local _, token = UnitClass("player")
        summary:SetText("Hunter pet skills — you are a " .. tostring(BDTKns.Plain(token) or "?") ..
            ". Ranks below are what a Hunter can learn.")
    end

    local y = -2
    for i, d in ipairs(list) do
        local row = GetRow(i)
        row.data = d
        row.frame:ClearAllPoints()
        row.frame:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, y)
        row.frame:Show()
        row.icon:SetTexture(SpellIcon(d.spell_id or (d.rank and d.rank.learn_id)))
        local label = d.ability.name .. " — Rank " .. d.rankNo .. " of " .. #d.ability.ranks
        if d.petKnows then label = label .. " " .. TEAL .. "(pet knows it)" end
        row.name:SetText((d.known and GOLD or WHITE) .. label .. "|r")

        if d.known then
            local text = d.canTeachNow and "KNOWN — teach to your pet now" or "KNOWN — you can teach it"
            row.status:SetText(GOLD .. text .. "|r")
            row.status:SetTextColor(1, 0.84, 0.25)
        else
            row.status:SetText(GREY .. d.source .. "|r")
            row.status:SetTextColor(0.65, 0.65, 0.65)
        end
        y = y - ROW_H
    end
    for i = #list + 1, #rows do
        rows[i].frame:Hide()
        rows[i].data = nil
    end
    scrollChild:SetHeight(math.max(1, -y))
end
BDTKns.RefreshUI = Refresh

local function SetFilter(key)
    activeFilter = key
    for k, btn in pairs(filterButtons) do
        if btn.SetButtonState then btn:SetButtonState(k == key and "Pushed" or "Normal") end
        btn:SetText((k == key and GOLD or "") .. btn.label .. (k == key and "|r" or ""))
    end
    Refresh()
end

local function SaveWindowPos()
    local db = BDTKns.DB
    if not db or not frame then return end
    local p, relTo, rp, x, y = frame:GetPoint()
    if not p then return end
    if relTo ~= nil and relTo ~= UIParent then
        -- Re-anchor to UIParent so the saved position always restores cleanly.
        local left = frame:GetLeft() or 0
        local top = frame:GetTop() or 0
        local uiTop = UIParent:GetTop() or 0
        db.windowPos = { "TOPLEFT", "TOPLEFT", left, top - uiTop }
        return
    end
    db.windowPos = { p, rp or p, x or 0, y or 0 }
end

local function ResetWindowPos()
    if not frame then return end
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    local db = BDTKns.DB
    if db then db.windowPos = nil end
end
BDTKns.ResetWindowPos = ResetWindowPos

local function BuildUI()
    if frame then return end
    frame = Boxed(UIParent, 640, 480)
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    local function dragStart(self) frame:StartMoving() end
    local function dragStop(self)
        frame:StopMovingOrSizing()
        SaveWindowPos()
    end
    frame:SetScript("OnDragStart", dragStart)
    frame:SetScript("OnDragStop", dragStop)
    frame:SetFrameStrata("MEDIUM")

    local title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -10)
    title:SetText("Bears Do They Know This?")
    title:SetTextColor(1, 0.84, 0.25)
    title:EnableMouse(true)
    title:RegisterForDrag("LeftButton")
    title:SetScript("OnDragStart", dragStart)
    title:SetScript("OnDragStop", dragStop)
    title:SetScript("OnDoubleClick", ResetWindowPos)

    -- Invisible drag handle across the header: child widgets (scroll frame,
    -- buttons) cover most of the frame, so dragging the frame itself rarely
    -- fires. Created before the close button so the close button stays on top.
    local dragStrip = CreateFrame("Button", nil, frame)
    dragStrip:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    dragStrip:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -36, 0)
    dragStrip:SetHeight(38)
    dragStrip:RegisterForDrag("LeftButton")
    dragStrip:SetScript("OnDragStart", dragStart)
    dragStrip:SetScript("OnDragStop", dragStop)
    dragStrip:SetScript("OnDoubleClick", ResetWindowPos)

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)

    local sub = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    sub:SetText("Gold = you have learned it and can teach it to your pet.")
    sub:SetTextColor(0.8, 0.8, 0.8)

    summary = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    summary:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -2)

    local defs = {
        { key = "all", label = "All ranks" },
        { key = "teach", label = "Can teach now" },
        { key = "missing", label = "Not learned yet" },
        { key = "family", label = "My pet's family" },
    }
    local x = 12
    for _, def in ipairs(defs) do
        local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
        b:SetSize(118, 22)
        b:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -72)
        b.label = def.label
        b:SetText(def.label)
        b:SetScript("OnClick", function() SetFilter(def.key) end)
        filterButtons[def.key] = b
        x = x + 124
    end

    searchBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    searchBox:SetSize(120, 20)
    searchBox:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -40, -72)
    searchBox:SetAutoFocus(false)
    searchBox:SetScript("OnTextChanged", function() Refresh() end)
    local searchLabel = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    searchLabel:SetPoint("RIGHT", searchBox, "LEFT", -4, 0)
    searchLabel:SetText("Search:")

    markButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    markButton:SetSize(150, 20)
    markButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -40, -98)
    markButton:SetText("Mark-known clicks: Off")
    markButton:SetScript("OnClick", function()
        markMode = not markMode
        markButton:SetText("Mark-known clicks: " .. (markMode and "On" or "Off"))
    end)

    local note = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    note:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -98)
    note:SetText("Train at a pet trainer / Beast Training to teach a golden rank to your pet.")
    note:SetTextColor(0.65, 0.65, 0.65)

    -- Source + family picker buttons (click to cycle).
    local sourceButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    sourceButton:SetSize(170, 20)
    sourceButton:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -122)
    local function UpdateSourceButton()
        local label = sourceFilter == "tame" and "Tame to learn"
            or sourceFilter == "trainer" and "Pet trainer" or "All sources"
        sourceButton:SetText("Source: " .. label)
    end
    sourceButton:SetScript("OnClick", function()
        if sourceFilter == "all" then sourceFilter = "tame"
        elseif sourceFilter == "tame" then sourceFilter = "trainer"
        else sourceFilter = "all" end
        UpdateSourceButton()
        Refresh()
    end)
    UpdateSourceButton()

    local familyButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    familyButton:SetSize(230, 20)
    familyButton:SetPoint("LEFT", sourceButton, "RIGHT", 8, 0)
    local familyNames = { nil } -- nil = all families, then "mypet", then A-Z below
    do
        familyNames[#familyNames + 1] = "mypet"
        local fams = {}
        for name in pairs(BDTKns.TameableFamilies or {}) do fams[#fams + 1] = name end
        table.sort(fams)
        for _, name in ipairs(fams) do familyNames[#familyNames + 1] = name end
    end
    local familyIndex = 1
    local function UpdateFamilyButton()
        local label = "All families"
        if familyFilter == "mypet" then label = "My pet's family"
        elseif familyFilter then label = familyFilter end
        familyButton:SetText("Family: " .. label)
    end
    familyButton:SetScript("OnClick", function()
        familyIndex = familyIndex + 1
        if familyIndex > #familyNames then familyIndex = 1 end
        familyFilter = familyNames[familyIndex]
        UpdateFamilyButton()
        Refresh()
    end)
    UpdateFamilyButton()

    local sf = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -150)
    sf:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -26, 10)
    scrollChild = CreateFrame("Frame", nil, sf)
    scrollChild:SetSize(604, 10)
    sf:SetScrollChild(scrollChild)

    local pos = BDTKns.DB and BDTKns.DB.windowPos
    if pos then
        frame:ClearAllPoints()
        frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    end
    frame:Hide()
end

function BDTKns.ToggleUI(filter)
    BDTKns.InitDB()
    BuildUI()
    if not makeRow then makeRow = BuildRows() end
    if filter then activeFilter = filter end
    if frame:IsShown() and not filter then
        frame:Hide()
    else
        frame:Show()
        SetFilter(activeFilter)
    end
end
