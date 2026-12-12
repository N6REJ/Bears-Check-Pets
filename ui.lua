-- ui.lua: checker window + the big YOU LEARNED banner for Bears Check Pets
-- One row per pet skill rank: gold when YOU have learned it (so you can teach it
-- to a pet), plain when you still need to learn it, with where to get it.

local _, BCP = ...
local BCPns = BCP
_G.BCP = BCPns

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
        tex = ok and BCPns.Plain(tex)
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

local function SourceEntries(rank)
    local entries = {}
    if rank.npc_ids then
        for _, id in ipairs(rank.npc_ids) do
            local npc = BCPns.NPCs and BCPns.NPCs[id]
            if npc then
                local level
                if npc.min and npc.max and npc.min ~= npc.max then
                    level = string.format("lv %d-%d", npc.min, npc.max)
                elseif npc.min then
                    level = string.format("lv %d", npc.min)
                end
                entries[#entries + 1] = {
                    name = npc.name,
                    level = level,
                    text = npc.name .. (level and (" (" .. level .. ")") or ""),
                    min = npc.min or 999,
                }
            end
        end
    end
    table.sort(entries, function(a, b)
        if a.min ~= b.min then return a.min < b.min end
        return a.name < b.name
    end)
    return entries
end

-- Returns: display text, number of extra beasts, all beast entries.
local function SourceText(ability, rank)
    if rank.trainer_cost then
        return "Pet Trainer (" .. FormatMoney(rank.trainer_cost) .. ")"
    end
    local entries = SourceEntries(rank)
    if #entries > 0 then
        return "Tame: " .. entries[1].text, #entries - 1, entries
    end
    if rank.npc_ids and #rank.npc_ids > 0 then
        return "Unknown source"
    end
    if ability.trainer then return "Pet Trainer" end
    return "Unknown source"
end

local function SourceBeastNames(rank)
    local names = {}
    if rank.npc_ids then
        for _, id in ipairs(rank.npc_ids) do
            local npc = BCPns.NPCs and BCPns.NPCs[id]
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

function BCPns.ShowLearnBanner(ability, rank, rankNo)
    BuildBanner()
    local sub = ability.name
    if rankNo then sub = ability.name .. " — Rank " .. rankNo .. " of " .. #ability.ranks end
    sub = sub .. "   •   You can now teach this to your pet"
    bannerQueue[#bannerQueue + 1] = { name = ability.name:upper(), sub = sub }
    if not bannerPhase then BannerNext() end
end

-- ---------------------------------------------------------------- main window
local frame, summary, scrollChild, searchBox, markButton
local hideKnownCB, hideKnownBelowCB
local rows = {}
local rowData = {} -- [row frame] = display entry (frames may not accept fields)
local filterButtons = {}
local filterLabels = {}
local activeFilter = "all"
local sourceFilter = "all" -- "all" | "tame" | "trainer"
local familyFilter = nil    -- nil = all families, "mypet", or a family name
local markMode = false

local ROW_W, ROW_H = 844, 34
local NAME_W, STATUS_W = 360, 420
local FONT, FONT_SIZE = "Fonts\\FRIZQT__.TTF", 15

-- Widgets differ per client: Buttons have GetFontString, EditBoxes only SetFont.
-- This tries GetFontString first, then falls back to SetFont, all pcall-guarded.
local function SetFontSafe(obj, size, flags)
    if not obj then return end
    flags = flags or ""
    if obj.GetFontString then
        local ok, fs = pcall(obj.GetFontString, obj)
        if ok and fs and fs.SetFont then
            local done = pcall(fs.SetFont, fs, FONT, size, flags)
            if done then return end
        end
    end
    if obj.SetFont then pcall(obj.SetFont, obj, FONT, size, flags) end
end

-- ---------------------------------------------------------------- dropdowns
-- Small self-contained dropdown (a button plus a popup list). Built by hand so
-- it does not depend on UIDropDownMenuTemplate, which differs per client.
local openDropdowns = {}
local dropdownCatcher

local Refresh -- forward declaration: dropdowns call it, defined below.

local function CloseAllDropdowns()
    for menu in pairs(openDropdowns) do menu:Hide() end
    if dropdownCatcher then dropdownCatcher:Hide() end
end
BCPns.CloseDropdowns = CloseAllDropdowns

local function EnsureCatcher()
    if not dropdownCatcher then
        dropdownCatcher = CreateFrame("Button", nil, UIParent)
        dropdownCatcher:SetAllPoints(UIParent)
        dropdownCatcher:SetFrameStrata("FULLSCREEN")
        dropdownCatcher:SetScript("OnClick", CloseAllDropdowns)
    end
    return dropdownCatcher
end

local function MakeDropdown(parent, width, anchorX, anchorY, prefix, items, getValue, setValue)
    -- Long lists split into columns so the popup never runs off-screen.
    local columns = math.max(1, math.ceil(#items / 10))
    local perCol = math.ceil(#items / columns)
    local menuW = width * columns + 16 + (columns - 1) * 8
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(width, 26)
    btn:SetPoint("TOPLEFT", parent, "TOPLEFT", anchorX, anchorY)
    SetFontSafe(btn, 14)
    local arrow = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    arrow:SetFont(FONT, 12, "")
    arrow:SetPoint("RIGHT", btn, "RIGHT", -8, 0)
    arrow:SetText("v")

    local current = nil
    for _, item in ipairs(items) do
        if item.value == getValue() then current = item end
    end
    btn:SetText(prefix .. (current and current.label or items[1].label))

    local menu, rows, rowText = nil, {}, {}
    local function BuildMenu()
        if not menu then
            menu = Boxed(UIParent, menuW, 40)
            menu:SetFrameStrata("FULLSCREEN_DIALOG")
            menu:SetScript("OnHide", function(self) openDropdowns[self] = nil end)
        end
        openDropdowns[menu] = true
        local height = perCol * 28 + 8
        menu:SetHeight(height)
        menu:ClearAllPoints()
        -- Open downward unless the list would run off the bottom of the screen,
        -- in which case flip above the button.
        local bottom = btn.GetBottom and btn:GetBottom()
        if type(bottom) == "number" and (bottom - height) < 8 then
            menu:SetPoint("BOTTOMLEFT", btn, "TOPLEFT", 0, 2)
        else
            menu:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", 0, -2)
        end

        for i, item in ipairs(items) do
            local row = rows[i]
            if not row then
                row = CreateFrame("Button", nil, menu)
                row:SetSize(width, 26)
                local hl = row:CreateTexture(nil, "HIGHLIGHT")
                hl:SetAllPoints(row)
                hl:SetColorTexture(1, 1, 1, 0.15)
                local t = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
                t:SetFont(FONT, 14, "")
                t:SetPoint("LEFT", row, "LEFT", 6, 0)
                rowText[row] = t
                rows[i] = row
            end
            row:ClearAllPoints()
            local col = math.floor((i - 1) / perCol)
            local rowNo = (i - 1) % perCol
            row:SetPoint("TOPLEFT", menu, "TOPLEFT", 8 + col * (width + 8), -4 - rowNo * 28)
            local selected = getValue() == item.value
            rowText[row]:SetText((selected and GOLD or WHITE) .. item.label .. "|r")
            row:SetScript("OnClick", function()
                setValue(item.value)
                btn:SetText(prefix .. item.label)
                CloseAllDropdowns()
                Refresh()
            end)
            row:Show()
        end
        for i = #items + 1, #rows do rows[i]:Hide() end
        menu:Show()
    end

    btn:SetScript("OnClick", function()
        local wasOpen = menu and menu:IsShown()
        local catcher = EnsureCatcher()
        CloseAllDropdowns()
        if not wasOpen then
            BuildMenu()
            catcher:Show()
            menu:Show()
        end
    end)

    return btn
end

-- Popup listing every beast that teaches a rank (opened from "+N more").
local mobMenu, mobTitle, mobRows, mobTexts

local function ShowMobList(anchor, title, mobs)
    CloseAllDropdowns()
    local catcher = EnsureCatcher()

    local rowW, rowsPerCol = 330, 12
    local columns = math.max(1, math.ceil(#mobs / rowsPerCol))
    local perCol = math.ceil(#mobs / columns)
    local menuW = rowW * columns + 16 + (columns - 1) * 8
    local menuH = 30 + perCol * 28 + 6

    if not mobMenu then
        mobMenu = Boxed(UIParent, menuW, menuH)
        mobMenu:SetFrameStrata("FULLSCREEN_DIALOG")
        mobMenu:SetScript("OnHide", function(self) openDropdowns[self] = nil end)
        mobTitle = mobMenu:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        mobTitle:SetFont(FONT, 14, "OUTLINE")
        mobTitle:SetPoint("TOPLEFT", mobMenu, "TOPLEFT", 8, -6)
        mobTitle:SetTextColor(1, 0.84, 0.25)
        mobRows, mobTexts = {}, {}
    end
    openDropdowns[mobMenu] = true
    mobMenu:SetSize(menuW, menuH)
    mobTitle:SetText(title)
    mobMenu:ClearAllPoints()
    local bottom = anchor.GetBottom and anchor:GetBottom()
    if type(bottom) == "number" and (bottom - menuH) < 8 then
        mobMenu:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", 0, 2)
    else
        mobMenu:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -2)
    end

    for i, mob in ipairs(mobs) do
        local row = mobRows[i]
        if not row then
            row = CreateFrame("Button", nil, mobMenu)
            row:SetSize(rowW, 26)
            local hl = row:CreateTexture(nil, "HIGHLIGHT")
            hl:SetAllPoints(row)
            hl:SetColorTexture(1, 1, 1, 0.12)
            local t = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            t:SetFont(FONT, 14, "")
            t:SetPoint("LEFT", row, "LEFT", 6, 0)
            mobTexts[row] = t
            mobRows[i] = row
            row:SetScript("OnClick", function() CloseAllDropdowns() end)
        end
        mobTexts[row]:SetText(mob.name .. (mob.level and ("  (" .. mob.level .. ")") or ""))
        local col = math.floor((i - 1) / perCol)
        local rowNo = (i - 1) % perCol
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", mobMenu, "TOPLEFT", 8 + col * (rowW + 8), -30 - rowNo * 28)
        row:Show()
    end
    for i = #mobs + 1, #mobRows do mobRows[i]:Hide() end
    catcher:Show()
    mobMenu:Show()
end
BCPns.ShowMobList = ShowMobList

local function BuildRows()
    local function MakeRow(parent)
        local row = Boxed(parent, ROW_W, ROW_H - 2)
        row:SetBackdropBorderColor(0.35, 0.35, 0.35, 0.6)
        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(24, 24)
        icon:SetPoint("LEFT", row, "LEFT", 5, 0)
        local name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        name:SetFont(FONT, FONT_SIZE, "")
        name:SetPoint("LEFT", icon, "RIGHT", 10, 0)
        name:SetWidth(NAME_W)
        name:SetJustifyH("LEFT")
        local status = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        status:SetFont(FONT, FONT_SIZE, "")
        status:SetPoint("RIGHT", row, "RIGHT", -10, 0)
        status:SetWidth(STATUS_W)
        status:SetJustifyH("RIGHT")
        local hit = CreateFrame("Button", nil, row)
        hit:SetAllPoints(row)
        hit:SetScript("OnClick", function()
            local d = rowData[row]
            if not markMode or not d then return end
            local spellId = d.spell_id
            if BCPns.IsVerified(spellId) then return end
            BCPns.SetMarked(spellId, not BCPns.IsKnown(spellId))
            BCPns.RefreshUI()
        end)
        hit:SetScript("OnEnter", function(self)
            local d = rowData[row]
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

        -- "+N more": clickable link that lists every source beast.
        local more = CreateFrame("Button", nil, row)
        more:SetSize(104, ROW_H - 8)
        more:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        local moreText = more:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        moreText:SetFont(FONT, FONT_SIZE, "")
        moreText:SetPoint("RIGHT", more, "RIGHT", -2, 0)
        moreText:SetTextColor(0.3, 0.9, 0.85)
        more:SetScript("OnEnter", function(self)
            moreText:SetTextColor(1, 0.84, 0.25)
            local d = rowData[row]
            if d and d.mobs and #d.mobs > 0 then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(d.ability.name .. " — Rank " .. d.rankNo .. " of " .. #d.ability.ranks,
                    1, 0.84, 0.25)
                GameTooltip:AddLine("Click to list all " .. #d.mobs .. " beasts that teach this rank.",
                    1, 1, 1, true)
                GameTooltip:Show()
            end
        end)
        more:SetScript("OnLeave", function()
            moreText:SetTextColor(0.3, 0.9, 0.85)
            GameTooltip:Hide()
        end)
        more:SetScript("OnClick", function()
            local d = rowData[row]
            if d and d.mobs and #d.mobs > 0 then
                ShowMobList(more, d.ability.name .. " — Rank " .. d.rankNo .. " of " .. #d.ability.ranks, d.mobs)
            end
        end)
        more:Hide()

        return { frame = row, icon = icon, name = name, status = status, more = more, moreText = moreText }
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
    local petFamily = BCPns.PetFamily()
    local petLevel = BCPns.PetLevel()
    local petKnows = BCPns.PetKnownRanks()
    local query = searchBox and searchBox:GetText():lower() or ""
    if query == "" then query = nil end

    local abilities = {}
    for _, ability in pairs(BCPns.AllAbilities()) do
        if not ability.attack_speed then abilities[#abilities + 1] = ability end
    end
    table.sort(abilities, function(a, b) return a.name < b.name end)

    -- Highest learned rank per ability, for "Hide known below current".
    local highestKnown = {}
    for _, ability in ipairs(abilities) do
        local best = 0
        for i, rank in ipairs(ability.ranks) do
            local rn = rank.rank or i
            if rank.spell_id and rn > best and BCPns.IsKnown(rank.spell_id) then best = rn end
        end
        highestKnown[ability] = best
    end
    local db = BCPns.DB or {}

    for _, ability in ipairs(abilities) do
        for i, rank in ipairs(ability.ranks) do
            local rankNo = rank.rank or i
            local spellId = rank.spell_id
            local known = spellId and BCPns.IsKnown(spellId) or false
            local verified = spellId and BCPns.IsVerified(spellId) or false
            local famOk = BCPns.FamilyCanLearn(ability, petFamily)
            local lvlOk = (petLevel == nil) or ((rank.pet_level or 1) <= petLevel)
            local canTeachNow = known and famOk and lvlOk
            local pass = true
            if activeFilter == "teach" then pass = canTeachNow
            elseif activeFilter == "missing" then pass = not known
            elseif activeFilter == "family" then pass = famOk
            end
            -- Hide-known options (persistent checkboxes).
            if pass and known then
                if db.hideKnown then
                    pass = false
                elseif db.hideKnownBelow and rankNo < (highestKnown[ability] or 0) then
                    -- Keep the best rank you know; drop the lower learned ranks.
                    pass = false
                end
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
                if want and not BCPns.FamilyCanLearn(ability, want) then pass = false end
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
                local source, extra, mobs = SourceText(ability, rank)
                list[#list + 1] = {
                    ability = ability, rank = rank, rankNo = rankNo, spell_id = spellId,
                    known = known, verified = verified, famOk = famOk,
                    petKnows = petKnows[spellId] == true,
                    canTeachNow = canTeachNow,
                    source = source,
                    extra = extra,
                    mobs = mobs,
                    beastNames = SourceBeastNames(rank),
                }
            end
        end
    end
    return list
end

function Refresh()
    if not frame or not frame:IsShown() then return end
    local list = BuildDisplayList()

    local petFamily = BCPns.PetFamily()
    local petLevel = BCPns.PetLevel()
    local total, spent = BCPns.PetTrainingPoints()
    local petText = "no pet"
    if petFamily then
        petText = petFamily .. (petLevel and (" (Lv " .. petLevel .. ")") or "")
    elseif UnitExists("pet") then
        petText = "pet (family not recognized)"
    end
    local pointsText = ""
    if total then pointsText = string.format("  •  Training points: %d spent / %d total", spent or 0, total) end

    if BCPns.IsHunter() then
        summary:SetText(string.format("You know %s%d|r of %d pet skill ranks  •  Pet: %s%s  •  Showing: %d",
            TEAL, BCPns.KnownCount(), BCPns.TotalRanks(), petText, pointsText, #list))
    else
        local _, token = UnitClass("player")
        summary:SetText("Hunter pet skills — you are a " .. tostring(BCPns.Plain(token) or "?") ..
            ". Ranks below are what a Hunter can learn.")
    end

    local y = -2
    for i, d in ipairs(list) do
        local row = GetRow(i)
        rowData[row.frame] = d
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
            row.more:Hide()
            row.status:ClearAllPoints()
            row.status:SetPoint("RIGHT", row.frame, "RIGHT", -10, 0)
            row.status:SetWidth(STATUS_W)
        else
            row.status:SetText(GREY .. d.source .. "|r")
            row.status:SetTextColor(0.65, 0.65, 0.65)
            if d.extra and d.extra > 0 and d.mobs and #d.mobs > 0 then
                row.moreText:SetText("+" .. d.extra .. " more v")
                local w = 104
                local ok, sw = pcall(row.moreText.GetStringWidth, row.moreText)
                if ok and type(sw) == "number" then w = math.max(80, sw + 14) end
                row.more:SetWidth(w)
                row.more:Show()
                row.status:ClearAllPoints()
                row.status:SetPoint("RIGHT", row.more, "LEFT", -6, 0)
                row.status:SetWidth(math.max(120, STATUS_W - w - 6))
            else
                row.more:Hide()
                row.status:ClearAllPoints()
                row.status:SetPoint("RIGHT", row.frame, "RIGHT", -10, 0)
                row.status:SetWidth(STATUS_W)
            end
        end
        y = y - ROW_H
    end
    for i = #list + 1, #rows do
        rows[i].frame:Hide()
        rowData[rows[i].frame] = nil
    end
    scrollChild:SetHeight(math.max(1, -y))
end
BCPns.RefreshUI = Refresh

local function SetFilter(key)
    activeFilter = key
    for k, btn in pairs(filterButtons) do
        if btn.SetButtonState then btn:SetButtonState(k == key and "Pushed" or "Normal") end
        btn:SetText((k == key and GOLD or "") .. (filterLabels[k] or "") .. (k == key and "|r" or ""))
    end
    Refresh()
end

local function SaveWindowPos()
    local db = BCPns.DB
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
    local db = BCPns.DB
    if db then db.windowPos = nil end
end
BCPns.ResetWindowPos = ResetWindowPos

local function BuildUI()
    if frame then return end
    frame = Boxed(UIParent, 900, 710)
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
    frame:SetScript("OnHide", function() CloseAllDropdowns() end)

    local title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetFont("Fonts\\FRIZQT__.TTF", 22, "OUTLINE")
    title:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -12)
    title:SetText("Bears Check Pets")
    title:SetTextColor(1, 0.84, 0.25)
    -- FontStrings have no RegisterForDrag on this client; the drag strip
    -- below covers the title area and handles dragging/double-click reset.

    -- Invisible drag handle across the header: child widgets (scroll frame,
    -- buttons) cover most of the frame, so dragging the frame itself rarely
    -- fires. Created before the close button so the close button stays on top.
    local dragStrip = CreateFrame("Button", nil, frame)
    dragStrip:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    dragStrip:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -40, 0)
    dragStrip:SetHeight(50)
    dragStrip:RegisterForDrag("LeftButton")
    dragStrip:SetScript("OnDragStart", dragStart)
    dragStrip:SetScript("OnDragStop", dragStop)
    dragStrip:SetScript("OnDoubleClick", ResetWindowPos)

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -6)

    local sub = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    sub:SetFont(FONT, 15, "")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    sub:SetText("Gold = you have learned it and can teach it to your pet.")
    sub:SetTextColor(0.8, 0.8, 0.8)

    summary = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    summary:SetFont(FONT, 15, "")
    summary:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -4)

    local defs = {
        { key = "all", label = "All ranks" },
        { key = "teach", label = "Can teach now" },
        { key = "missing", label = "Not learned yet" },
        { key = "family", label = "My pet's family" },
    }
    local x = 14
    for _, def in ipairs(defs) do
        local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
        b:SetSize(142, 28)
        b:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -88)
        filterLabels[def.key] = def.label
        b:SetText(def.label)
        SetFontSafe(b, 14)
        b:SetScript("OnClick", function() SetFilter(def.key) end)
        filterButtons[def.key] = b
        x = x + 150
    end

    searchBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    searchBox:SetSize(180, 24)
    searchBox:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -44, -90)
    searchBox:SetAutoFocus(false)
    SetFontSafe(searchBox, 14)
    searchBox:SetScript("OnTextChanged", function() Refresh() end)
    local searchLabel = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    searchLabel:SetFont(FONT, 14, "")
    searchLabel:SetPoint("RIGHT", searchBox, "LEFT", -6, 0)
    searchLabel:SetText("Search:")

    markButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    markButton:SetSize(190, 26)
    markButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -44, -124)
    markButton:SetText("Mark-known clicks: Off")
    SetFontSafe(markButton, 14)
    markButton:SetScript("OnClick", function()
        markMode = not markMode
        markButton:SetText("Mark-known clicks: " .. (markMode and "On" or "Off"))
    end)

    local note = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    note:SetFont(FONT, 13, "")
    note:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -128)
    note:SetText("Train at a pet trainer / Beast Training to teach a golden rank to your pet.")
    note:SetTextColor(0.65, 0.65, 0.65)

    -- Source + family dropdowns.
    MakeDropdown(frame, 210, 14, -158, "Source: ", {
        { value = "all", label = "All sources" },
        { value = "tame", label = "Tame to learn" },
        { value = "trainer", label = "Pet trainer" },
    }, function() return sourceFilter end, function(v) sourceFilter = v end)

    local familyItems = {
        { value = "", label = "All families" },
        { value = "mypet", label = "My pet's family" },
    }
    do
        local fams = {}
        for name in pairs(BCPns.TameableFamilies or {}) do fams[#fams + 1] = name end
        table.sort(fams)
        for _, name in ipairs(fams) do
            familyItems[#familyItems + 1] = { value = name, label = name }
        end
    end
    MakeDropdown(frame, 280, 234, -158, "Family: ", familyItems,
        function() return familyFilter or "" end,
        function(v) familyFilter = (v ~= "" and v) or nil end)

    -- Persistent checkboxes: hide learned ranks, and hide lower learned ranks.
    local function MakeCheck(x, label, tip, get, set)
        local cb = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
        cb:SetSize(26, 26)
        cb:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -186)
        local text = cb.Text
        if not text then
            text = cb:CreateFontString(nil, "ARTWORK", "GameFontNormal")
            text:SetPoint("LEFT", cb, "RIGHT", 2, 0)
        end
        text:SetFont(FONT, 14, "")
        text:SetText(label)
        cb:SetChecked(get() and true or false)
        cb:SetScript("OnClick", function(self)
            set(self:GetChecked() and true or false)
            Refresh()
        end)
        cb:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(label, 1, 0.84, 0.25)
            GameTooltip:AddLine(tip, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return cb
    end

    local function HideKnownGet() return (BCPns.DB or {}).hideKnown end
    local function HideKnownSet(v) BCPns.DB.hideKnown = v end
    local function HideBelowGet() return (BCPns.DB or {}).hideKnownBelow end
    local function HideBelowSet(v) BCPns.DB.hideKnownBelow = v end

    hideKnownCB = MakeCheck(14, "Hide known",
        "Do not list ranks you have already learned.", HideKnownGet, HideKnownSet)
    hideKnownBelowCB = MakeCheck(170, "Hide known below current",
        "When you know more than one rank of a skill, hide the lower learned ranks and keep only the highest you know.",
        HideBelowGet, HideBelowSet)
    BCPns.RefreshChecks = function()
        if hideKnownCB then hideKnownCB:SetChecked(HideKnownGet() and true or false) end
        if hideKnownBelowCB then hideKnownBelowCB:SetChecked(HideBelowGet() and true or false) end
    end

    local sf = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -224)
    sf:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -30, 12)
    scrollChild = CreateFrame("Frame", nil, sf)
    scrollChild:SetSize(ROW_W, 10)
    sf:SetScrollChild(scrollChild)

    local pos = BCPns.DB and BCPns.DB.windowPos
    if pos then
        frame:ClearAllPoints()
        frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    end
    frame:Hide()
end

function BCPns.ToggleUI(filter)
    BCPns.InitDB()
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
