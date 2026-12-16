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

local function Boxed(parent, w, h, name)
    local f = CreateFrame("Frame", name, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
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

local function AddSpecialFrame(name)
    if type(UISpecialFrames) ~= "table" then return end
    for _, v in ipairs(UISpecialFrames) do
        if v == name then return end
    end
    table.insert(UISpecialFrames, name)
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
                local atk = BCPns.AttackSpeeds and BCPns.AttackSpeeds[id]
                entries[#entries + 1] = {
                    id = id,
                    name = npc.name,
                    family = npc.family,
                    elite = npc.elite,
                    map = npc.map,
                    zone = npc.zone,
                    coord = npc.coord,
                    level = level,
                    atkSpeed = atk,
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
    banner:SetFrameStrata("FULLSCREEN_DIALOG")
    banner:SetFrameLevel(200)
    if banner.SetBackdropColor then banner:SetBackdropColor(0, 0, 0, 0.96) end
    if banner.SetBackdropBorderColor then banner:SetBackdropBorderColor(0.95, 0.75, 0.2, 1) end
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

-- ---------------------------------------------------------------- beast details
-- Separate window opened from a row's "+N more" link: rank info plus every
-- source beast with family, level range and elite tag.
local detailFrame, detailTitle, detailStatus, detailMeta, detailPet, detailSource
local detailRankHeading, detailRankBlock, detailRankRows
local detailHeader, detailHName, detailHFamily, detailHLevel, detailHSpeed, detailHWhere
local detailScroll, detailChild, detailRows
local detailEntries, detailIsTrainer
local detailSortKey, detailSortAsc = "level", true
local RenderDetailRows, MakeDetailRow
local MapName, ZoneName, CoordText, WhereText

local function DetailSortVal(e, key)
    if key == "name" then return (e.name or ""):lower() end
    if key == "family" then
        return ((e.family or e.faction) or ""):lower()
    end
    if key == "level" then
        local n = tonumber(e.min) or tonumber((tostring(e.level or "")):match("(%-?%d+)")) or 999
        return n
    end
    if key == "speed" then
        return e.atkSpeed or 999999
    end
    if key == "where" then
        local w = e.where
        if not w or w == "" then
            local z = e.zone and tostring(e.zone) or ""
            local m = e.map and tostring(e.map) or ""
            local c = (type(e.coord) == "table" and (tostring(e.coord[1] or "") .. "," .. tostring(e.coord[2] or ""))) or ""
            w = z .. " " .. m .. " " .. c
        end
        return w:lower()
    end
    return ""
end

local function SortDetailEntries()
    if not detailEntries then return end
    table.sort(detailEntries, function(a, b)
        local av, bv = DetailSortVal(a, detailSortKey), DetailSortVal(b, detailSortKey)
        if av == bv then
            local an = (a.name or ""):lower()
            local bn = (b.name or ""):lower()
            if detailSortAsc then return an < bn end
            return an > bn
        end
        if detailSortAsc then return av < bv end
        return av > bv
    end)
end

RenderDetailRows = function()
    if not detailEntries then return end
    local isTrainer = detailIsTrainer
    local entries = detailEntries

    local function Mark(h, key, label)
        if not h or not h.text then return end
        local suffix = ""
        if detailSortKey == key then
            suffix = detailSortAsc and " ^" or " v"
        end
        h.text:SetText(label .. suffix)
    end
    Mark(detailHName, "name", isTrainer and "Pet Trainer" or "Beast")
    Mark(detailHFamily, "family", isTrainer and "Faction" or "Family")
    Mark(detailHLevel, "level", "Level")
    Mark(detailHSpeed, "speed", isTrainer and "" or "Atk speed")
    Mark(detailHWhere, "where", isTrainer and "Zone (coords)" or "Location (coords)")

    SortDetailEntries()

    for i, e in ipairs(entries) do
        local row = detailRows[i]
        if not row then
            row = MakeDetailRow(detailChild)
            detailRows[i] = row
        end
        row.frame:ClearAllPoints()
        row.frame:SetPoint("TOPLEFT", detailChild, "TOPLEFT", 0, -2 - (i - 1) * 32)
        row.frame:Show()
        local name = e.name or "?"
        if e.elite then name = name .. "  " .. GOLD .. "(Elite)|r" end
        row.name:SetText(name)
        if isTrainer then
            row.family:SetText(e.faction or "")
            row.level:SetText(e.level and ("Lv " .. tostring(e.level)) or "?")
            row.speed:SetText("")
            row.where:SetText(e.where or "")
        else
            row.family:SetText(e.family or "")
            local lvl = "?"
            if e.min and e.max and e.min ~= e.max then
                lvl = e.min .. "-" .. e.max
            elseif e.min then
                lvl = tostring(e.min)
            end
            row.level:SetText("Lv " .. lvl)
            local spd = e.atkSpeed and string.format("%.2f", e.atkSpeed / 1000) or "?"
            row.speed:SetText(spd)
            row.where:SetText(WhereText(e.map, e.zone, e.coord))
        end
        row.frame.entry = {
            id = e.id,
            name = e.name,
            family = row.family:GetText(),
            where = row.where:GetText(),
            map = e.map,
            coord = e.coord,
            pins = e.coord and e.coord[3],
        }
    end
    for i = #entries + 1, #detailRows do
        detailRows[i].frame:Hide()
    end
    detailChild:SetHeight(math.max(1, #entries * 32 + 4))
end

MakeDetailRow = function(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(880, 32)
    local name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    name:SetFont(FONT, 17, "")
    name:SetPoint("LEFT", row, "LEFT", 6, 0)
    name:SetWidth(300)
    name:SetJustifyH("LEFT")
    local family = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    family:SetFont(FONT, 17, "")
    family:SetPoint("LEFT", row, "LEFT", 316, 0)
    family:SetWidth(160)
    family:SetJustifyH("LEFT")
    family:SetTextColor(0.7, 0.7, 0.7)
    local level = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    level:SetFont(FONT, 17, "")
    level:SetPoint("LEFT", row, "LEFT", 486, 0)
    level:SetWidth(90)
    level:SetJustifyH("LEFT")
    level:SetTextColor(0.7, 0.7, 0.7)
    local speed = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    speed:SetFont(FONT, 17, "")
    speed:SetPoint("LEFT", row, "LEFT", 586, 0)
    speed:SetWidth(70)
    speed:SetJustifyH("LEFT")
    speed:SetTextColor(0.9, 0.85, 0.65)
    local where = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    where:SetFont(FONT, 17, "")
    where:SetPoint("LEFT", row, "LEFT", 666, 0)
    where:SetWidth(240)
    where:SetJustifyH("LEFT")
    where:SetTextColor(0.72, 0.82, 0.72)
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
        local e = self.entry
        if not e then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(e.name or "?", 1, 0.84, 0.25)
        if e.family and e.family ~= "" then
            GameTooltip:AddLine(e.family, 0.8, 0.8, 0.8)
        end
        if e.where and e.where ~= "" then
            GameTooltip:AddLine(e.where, 0.75, 0.85, 0.75, true)
        end
        if e.pins and e.pins > 1 then
            GameTooltip:AddLine("One of " .. e.pins .. " recorded spawn points", 0.62, 0.62, 0.62)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    name:SetTextColor(0.3, 0.9, 0.85)
    local nameHit = CreateFrame("Button", nil, row)
    nameHit:SetPoint("LEFT", row, "LEFT", 6, 0)
    nameHit:SetSize(300, 32)
    nameHit:SetScript("OnEnter", function()
        name:SetTextColor(1, 0.84, 0.25)
        local onEnter = row:GetScript("OnEnter")
        if onEnter then onEnter(row) end
    end)
    nameHit:SetScript("OnLeave", function()
        name:SetTextColor(0.3, 0.9, 0.85)
        GameTooltip:Hide()
    end)
    nameHit:SetScript("OnClick", function()
        local e = row.entry
        if e and e.id then BCPns.ShowMobModel(e.id, e.name) end
    end)
    where:SetTextColor(0.3, 0.9, 0.85)
    local whereHit = CreateFrame("Button", nil, row)
    whereHit:SetPoint("LEFT", row, "LEFT", 666, 0)
    whereHit:SetSize(240, 32)
    whereHit:SetScript("OnEnter", function()
        where:SetTextColor(1, 0.84, 0.25)
        local onEnter = row:GetScript("OnEnter")
        if onEnter then onEnter(row) end
    end)
    whereHit:SetScript("OnLeave", function()
        where:SetTextColor(0.3, 0.9, 0.85)
        GameTooltip:Hide()
    end)
    whereHit:SetScript("OnClick", function()
        local e = row.entry
        if e and e.map and e.coord then
            BCPns.ShowMapAt(e.map, e.coord[1], e.coord[2], e.name)
        end
    end)
    return { frame = row, name = name, family = family, level = level, speed = speed, where = where }
end

local function MakeRankRow(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(880, 20)
    local function Col(x, width)
        local fs = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        fs:SetFont(FONT, 15, "")
        fs:SetPoint("LEFT", row, "LEFT", x, 0)
        fs:SetWidth(width)
        fs:SetJustifyH("LEFT")
        return fs
    end
    return {
        frame = row,
        mark = Col(6, 20),
        rank = Col(30, 120),
        level = Col(160, 120),
        cost = Col(290, 160),
        you = Col(460, 150),
        pet = Col(620, 240),
    }
end

local function BuildDetailFrame()
    if detailFrame then return end
    detailFrame = Boxed(UIParent, 940, 700, "BearsCheckPetsDetailFrame")
    AddSpecialFrame("BearsCheckPetsDetailFrame")
    if detailFrame.SetBackdropColor then detailFrame:SetBackdropColor(0, 0, 0, 0.99) end
    detailFrame:SetPoint("CENTER")
    detailFrame:SetFrameStrata("DIALOG")
    detailFrame:SetClampedToScreen(true)
    detailFrame:SetMovable(true)
    detailFrame:EnableMouse(true)
    detailFrame:RegisterForDrag("LeftButton")
    detailFrame:SetScript("OnDragStart", function() detailFrame:StartMoving() end)
    detailFrame:SetScript("OnDragStop", function() detailFrame:StopMovingOrSizing() end)

    local dragStrip = CreateFrame("Button", nil, detailFrame)
    dragStrip:SetPoint("TOPLEFT", detailFrame, "TOPLEFT", 0, 0)
    dragStrip:SetPoint("TOPRIGHT", detailFrame, "TOPRIGHT", -40, 0)
    dragStrip:SetHeight(60)
    dragStrip:RegisterForDrag("LeftButton")
    dragStrip:SetScript("OnDragStart", function() detailFrame:StartMoving() end)
    dragStrip:SetScript("OnDragStop", function() detailFrame:StopMovingOrSizing() end)

    local close = CreateFrame("Button", nil, detailFrame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", detailFrame, "TOPRIGHT", -6, -6)

    detailTitle = detailFrame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    detailTitle:SetFont(FONT, 24, "OUTLINE")
    detailTitle:SetPoint("TOPLEFT", detailFrame, "TOPLEFT", 18, -14)
    detailTitle:SetTextColor(1, 0.84, 0.25)

    detailStatus = detailFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    detailStatus:SetFont(FONT, 18, "")
    detailStatus:SetPoint("TOPLEFT", detailTitle, "BOTTOMLEFT", 0, -12)
    detailStatus:SetWidth(900)
    detailStatus:SetJustifyH("LEFT")

    detailMeta = detailFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    detailMeta:SetFont(FONT, 16, "")
    detailMeta:SetPoint("TOPLEFT", detailStatus, "BOTTOMLEFT", 0, -8)
    detailMeta:SetWidth(900)
    detailMeta:SetJustifyH("LEFT")
    detailMeta:SetTextColor(0.75, 0.75, 0.75)

    detailPet = detailFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    detailPet:SetFont(FONT, 16, "")
    detailPet:SetPoint("TOPLEFT", detailMeta, "BOTTOMLEFT", 0, -8)
    detailPet:SetWidth(900)
    detailPet:SetJustifyH("LEFT")

    detailSource = detailFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    detailSource:SetFont(FONT, 16, "")
    detailSource:SetPoint("TOPLEFT", detailPet, "BOTTOMLEFT", 0, -12)
    detailSource:SetWidth(900)
    detailSource:SetJustifyH("LEFT")
    detailSource:SetTextColor(0.8, 0.9, 0.8)

    detailRankHeading = detailFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    detailRankHeading:SetFont(FONT, 15, "OUTLINE")
    detailRankHeading:SetPoint("TOPLEFT", detailSource, "BOTTOMLEFT", 0, -14)
    detailRankHeading:SetTextColor(1, 0.84, 0.25)

    detailRankBlock = CreateFrame("Frame", nil, detailFrame)
    detailRankBlock:SetPoint("TOPLEFT", detailRankHeading, "BOTTOMLEFT", 6, -6)
    detailRankBlock:SetSize(880, 22)
    local function RankHeader(text, x, width)
        local fs = detailRankBlock:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        fs:SetFont(FONT, 14, "OUTLINE")
        fs:SetPoint("TOPLEFT", detailRankBlock, "TOPLEFT", x, -2)
        fs:SetWidth(width)
        fs:SetJustifyH("LEFT")
        fs:SetTextColor(1, 0.84, 0.25)
        fs:SetText(text)
    end
    RankHeader("Rank", 30, 120)
    RankHeader("Pet Lvl", 160, 120)
    RankHeader("Train Cost", 290, 160)
    RankHeader("You know", 460, 150)
    RankHeader("Pet knows", 620, 240)
    detailRankRows = {}

    local header = CreateFrame("Frame", nil, detailFrame)
    detailHeader = header
    header:SetPoint("TOPLEFT", detailRankBlock, "BOTTOMLEFT", 6, -8)
    header:SetSize(880, 22)
    local function Header(x, width, key)
        local btn = CreateFrame("Button", nil, header)
        btn:SetPoint("LEFT", header, "LEFT", x, 0)
        btn:SetSize(width, 22)
        local fs = btn:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        fs:SetFont(FONT, 15, "OUTLINE")
        fs:SetAllPoints(btn)
        fs:SetJustifyH("LEFT")
        fs:SetTextColor(1, 0.84, 0.25)
        btn.text = fs
        if key then
            btn:SetScript("OnClick", function()
                if detailSortKey == key then
                    detailSortAsc = not detailSortAsc
                else
                    detailSortKey = key
                    detailSortAsc = (key == "name" or key == "family" or key == "where")
                end
                RenderDetailRows()
            end)
            btn:SetScript("OnEnter", function() fs:SetTextColor(0.3, 0.9, 0.85) end)
            btn:SetScript("OnLeave", function() fs:SetTextColor(1, 0.84, 0.25) end)
        end
        return btn
    end
    detailHName = Header(6, 300, "name")
    detailHFamily = Header(316, 160, "family")
    detailHLevel = Header(486, 90, "level")
    detailHSpeed = Header(586, 70, "speed")
    detailHWhere = Header(666, 240, "where")

    detailScroll = CreateFrame("ScrollFrame", nil, detailFrame, "UIPanelScrollFrameTemplate")
    detailScroll:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -2)
    detailScroll:SetPoint("BOTTOMRIGHT", detailFrame, "BOTTOMRIGHT", -30, 16)
    detailChild = CreateFrame("Frame", nil, detailScroll)
    detailChild:SetSize(880, 10)
    detailScroll:SetScrollChild(detailChild)
    detailRows = {}

    detailFrame:Hide()
end

-- Zone and map names come from the client so they follow the player's
-- language; the stored ids are stable across locales.
MapName = function(mapId)
    if mapId and C_Map and C_Map.GetMapInfo then
        local ok, info = pcall(C_Map.GetMapInfo, mapId)
        if ok and type(info) == "table" then
            local name = BCPns.Plain(info.name)
            if type(name) == "string" and name ~= "" then return name end
        end
    end
end

ZoneName = function(zoneId)
    if zoneId and C_Map and C_Map.GetAreaInfo then
        local ok, name = pcall(C_Map.GetAreaInfo, zoneId)
        if ok then
            name = BCPns.Plain(name)
            if type(name) == "string" and name ~= "" then return name end
        end
    end
end

CoordText = function(coord)
    if type(coord) ~= "table" then return end
    local x, y = coord[1], coord[2]
    if type(x) == "number" and type(y) == "number" then
        return string.format("%.1f, %.1f", x, y)
    end
end

-- "Elwynn Forest (38.0, 69.4)"; place alone or coords alone when data is short.
-- The map name wins over the zone id because the decoded pins belong to the
-- map they were recorded on (a beast can be listed in several zones).
WhereText = function(mapId, zoneId, coord, fallback)
    local place = MapName(mapId) or ZoneName(zoneId) or fallback
    local spot = CoordText(coord)
    if place and place ~= "" and spot then return place .. " (" .. spot .. ")" end
    return (place ~= "" and place) or spot or ""
end

-- Pet trainers that can teach a trainer-taught rank, filtered to the player's
-- faction (plus neutral trainers), sorted by zone.
local function TrainerEntries()
    local list = {}
    local faction
    if UnitFactionGroup then
        local ok, f = pcall(UnitFactionGroup, "player")
        if ok then
            f = BCPns.Plain(f)
            if type(f) == "string" then faction = f:lower() end
        end
    end
    for _, t in pairs(BCPns.TameableTrainers or {}) do
        local side = type(t.side) == "string" and t.side:lower() or nil
        if not faction or not side or side == "both" or side == faction then
            local c = t.coords and t.coords[1]
            local coord = c and { c.x, c.y } or nil
            local zone = ZoneName(t.zone_id) or t.zone
            list[#list + 1] = {
                name = t.name or "?",
                faction = side and side:sub(1, 1):upper() .. side:sub(2) or "—",
                level = t.level_range,
                zone = zone or "",
                map = t.ui_map_id,
                coord = coord,
                where = WhereText(t.ui_map_id, t.zone_id, coord, t.zone),
                sortZone = zone or "",
            }
        end
    end
    table.sort(list, function(a, b)
        if a.sortZone ~= b.sortZone then return a.sortZone < b.sortZone end
        return a.name < b.name
    end)
    return list
end

-- One line: your pet's family/level/free training points plus a verdict for
-- this specific rank.
local function PetReadinessLine(d)
    local fam = BCPns.PetFamily and BCPns.PetFamily()
    local lvl = BCPns.PetLevel and BCPns.PetLevel()
    if not fam and not lvl then
        return GREY .. "No active pet — summon one to see if it can learn this rank.|r"
    end
    local total, spent = BCPns.PetTrainingPoints and BCPns.PetTrainingPoints()
    local free = (total and spent) and (total - spent) or nil
    local info = "Your pet: " .. (fam or "unknown family") .. ", level " .. (lvl and tostring(lvl) or "?")
    if free then info = info .. "  •  " .. free .. " training points free" end
    local color, verdict
    if not BCPns.FamilyCanLearn(d.ability, fam) then
        color, verdict = GREY, "this family cannot learn " .. d.ability.name .. "."
    elseif lvl and lvl < (d.rank.pet_level or 1) then
        color, verdict = GREY, "needs pet level " .. (d.rank.pet_level or 1) .. " for this rank."
    elseif d.petKnows then
        color, verdict = TEAL, "already knows this rank."
    elseif not d.known then
        color, verdict = GREY, "you must learn this rank first."
    elseif d.canTeachNow then
        color, verdict = GOLD, "ready to teach this rank now."
    elseif free and free < (d.rank.training_cost or 0) then
        color, verdict = GREY, "not enough free training points (needs " .. (d.rank.training_cost or 0) .. ")."
    else
        color, verdict = WHITE, "eligible to learn this rank."
    end
    return WHITE .. info .. " — |r" .. color .. verdict .. "|r"
end

local function ShowMobList(d)
    if not d or not d.ability then return end
    if GameTooltip.SetScale then GameTooltip:SetScale(1) end
    GameTooltip:Hide()
    BuildDetailFrame()

    local ability = d.ability
    local rankNo = d.rankNo or 1
    local total = #ability.ranks
    local isTrainer = d.rank.trainer_cost ~= nil or ability.trainer == true
    local entries = isTrainer and TrainerEntries() or (d.mobs or {})
    detailTitle:SetText(ability.name .. " — Rank " .. rankNo .. " of " .. total)

    if d.known then
        local text = d.canTeachNow and "You have learned this rank — teach it to your pet now."
            or "You have learned this rank — you can teach it to an eligible pet."
        detailStatus:SetText(GOLD .. text .. "|r")
    else
        local text = "You have not learned this rank yet."
        if d.petKnows then text = text .. " Your pet already knows it." end
        detailStatus:SetText(GREY .. text .. "|r")
    end

    local meta = "Requires pet level " .. (d.rank.pet_level or 1) .. "+  •  " ..
        (d.rank.training_cost or 0) .. " training points"
    if #entries > 0 then
        local noun = isTrainer and "trainer" or "source beast"
        meta = meta .. "  •  " .. #entries .. " " .. noun .. (#entries == 1 and "" or "s")
    end
    detailMeta:SetText(meta)
    detailPet:SetText(PetReadinessLine(d))

    -- Full rank progression for this ability, current rank highlighted.
    local petKnown = BCPns.PetKnownRanks and BCPns.PetKnownRanks() or {}
    local learned = 0
    for _, r in ipairs(ability.ranks) do
        if BCPns.IsKnown(r.spell_id) then learned = learned + 1 end
    end
    detailRankHeading:SetText("Rank progression — you have learned " .. learned .. " of " .. total .. " ranks.")
    for i, r in ipairs(ability.ranks) do
        local row = detailRankRows[i]
        if not row then
            row = MakeRankRow(detailRankBlock)
            detailRankRows[i] = row
        end
        row.frame:ClearAllPoints()
        row.frame:SetPoint("TOPLEFT", detailRankBlock, "TOPLEFT", 0, -22 - (i - 1) * 20)
        row.frame:Show()
        local shownNo = r.rank or i
        local current = shownNo == rankNo
        row.mark:SetText(current and (GOLD .. ">|r") or "")
        row.rank:SetText((current and GOLD or WHITE) .. "Rank " .. shownNo .. "|r")
        row.level:SetText(GREY .. "Lvl " .. (r.pet_level or 1) .. "|r")
        row.cost:SetText(GREY .. (r.training_cost or 0) .. " pts|r")
        row.you:SetText(BCPns.IsKnown(r.spell_id) and (GOLD .. "Yes|r") or (GREY .. "—|r"))
        row.pet:SetText(petKnown[r.spell_id] and (TEAL .. "Yes|r") or (GREY .. "—|r"))
    end
    for i = total + 1, #detailRankRows do detailRankRows[i].frame:Hide() end
    detailRankBlock:SetHeight(22 + total * 20)

    if isTrainer then
        local price = d.rank.trainer_cost
        detailSource:SetText("Source: Pet Trainer" .. (price and (" (" .. FormatMoney(price) .. ")") or "") ..
            ". Any of these trainers can teach it:")
        detailHName:SetText("Pet Trainer")
        detailHFamily:SetText("Faction")
        detailHLevel:SetText("Level")
        detailHSpeed:SetText("")
        detailHWhere:SetText("Zone (coords)")
    else
        detailSource:SetText(#entries > 1 and "Beasts that teach this rank:" or "Beast that teaches this rank:")
        detailHName:SetText("Beast")
        detailHFamily:SetText("Family")
        detailHLevel:SetText("Level")
        detailHSpeed:SetText("Atk speed")
        detailHWhere:SetText("Location (coords)")
    end

    detailEntries = entries
    detailIsTrainer = isTrainer
    -- default sort: level asc for beasts, name asc for trainers
    detailSortKey = isTrainer and "name" or "level"
    detailSortAsc = true

    if #entries > 0 then
        detailHeader:Show()
        detailScroll:Show()
    else
        detailHeader:Hide()
        detailScroll:Hide()
    end

    RenderDetailRows()
    detailFrame:Show()
end
BCPns.ShowMobList = ShowMobList
BCPns.HideDetails = function()
    if detailFrame then detailFrame:Hide() end
end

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
            if not d then return end
            if markMode and not d.verified then
                local spellId = d.spell_id
                BCPns.SetMarked(spellId, not BCPns.IsKnown(spellId))
                BCPns.RefreshUI()
            else
                -- Any row opens the large details window, including trainer
                -- ranks and single-source tame ranks.
                ShowMobList(d)
            end
        end)
        hit:SetScript("OnEnter", function(self)
            local d = rowData[row]
            if not d then return end
            -- The default GameTooltip text is too small next to this window;
            -- scale it up while our row tooltip is shown.
            if GameTooltip.SetScale then GameTooltip:SetScale(1.4) end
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
            else
                GameTooltip:AddLine("Click for full details.", 0.3, 0.9, 0.85)
            end
            GameTooltip:Show()
        end)
        hit:SetScript("OnLeave", function()
            if GameTooltip.SetScale then GameTooltip:SetScale(1) end
            GameTooltip:Hide()
        end)

        -- "+N more": clickable link that lists every source beast. Raise it
        -- above the full-row hit button, which otherwise swallows the click.
        local more = CreateFrame("Button", nil, row)
        more:SetSize(104, ROW_H - 8)
        more:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        do
            local lvl = row.GetFrameLevel and row:GetFrameLevel()
            if type(lvl) == "number" then more:SetFrameLevel(lvl + 5) end
        end
        local moreText = more:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        moreText:SetFont(FONT, FONT_SIZE, "")
        moreText:SetPoint("RIGHT", more, "RIGHT", -2, 0)
        moreText:SetTextColor(0.3, 0.9, 0.85)
        more:SetScript("OnEnter", function(self)
            moreText:SetTextColor(1, 0.84, 0.25)
            local d = rowData[row]
            if d and d.mobs and #d.mobs > 0 then
                if GameTooltip.SetScale then GameTooltip:SetScale(1.4) end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(d.ability.name .. " — Rank " .. d.rankNo .. " of " .. #d.ability.ranks,
                    1, 0.84, 0.25)
                GameTooltip:AddLine("Click for details on all " .. #d.mobs .. " beasts that teach this rank.",
                    1, 1, 1, true)
                GameTooltip:Show()
            end
        end)
        more:SetScript("OnLeave", function()
            moreText:SetTextColor(0.3, 0.9, 0.85)
            if GameTooltip.SetScale then GameTooltip:SetScale(1) end
            GameTooltip:Hide()
        end)
        more:SetScript("OnClick", function()
            local d = rowData[row]
            if d and d.mobs and #d.mobs > 0 then
                ShowMobList(d)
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
            if pass and db.hideKnown and known then
                pass = false
            end
            -- "Hide known below current": keep the highest rank you know and hide
            -- lower ranks (whether learned or not) for that same ability.
            if pass and db.hideKnownBelow then
                local best = highestKnown[ability] or 0
                if best > 0 and rankNo < best then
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
                -- Match ability name, "name rank N", families, source beasts,
                -- and locations/zones (e.g. "teldrassil", "dun morogh").
                local hay = ability.name:lower() .. " rank " .. rankNo .. " " ..
                    ability.name:lower() .. rankNo .. " " ..
                    table.concat(ability.learned_by or {}, " "):lower()
                if ability.trainer then hay = hay .. " trainer" end
                if not hay:find(query, 1, true) then
                    pass = false
                    for _, id in ipairs(rank.tame_npc or {}) do
                        local npc = BCPns.NPCs and BCPns.NPCs[id]
                        if npc then
                            local n = BCPns.Plain(npc.name)
                            if type(n) == "string" and n:lower():find(query, 1, true) then
                                pass = true
                                break
                            end
                            local z = ZoneName(npc.zone) or (type(npc.zone) == "string" and npc.zone) or ""
                            local where = WhereText(npc.map, npc.zone, npc.coord)
                            local loc = (tostring(z) .. " " .. tostring(where)):lower()
                            if loc:find(query, 1, true) then
                                pass = true
                                break
                            end
                        end
                    end
                    if not pass and (ability.trainer == true or rank.trainer_cost ~= nil) then
                        for _, t in pairs(BCPns.Trainers or {}) do
                            local z = ZoneName(t.zone_id) or t.zone or ""
                            local c = t.coords and t.coords[1]
                            local coord = c and { c.x, c.y } or nil
                            local where = WhereText(t.ui_map_id, t.zone_id, coord, t.zone)
                            local loc = (tostring(z) .. " " .. tostring(where) .. " " .. tostring(t.name or "")):lower()
                            if loc:find(query, 1, true) then
                                pass = true
                                break
                            end
                        end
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
    frame = Boxed(UIParent, 900, 710, "BearsCheckPetsFrame")
    AddSpecialFrame("BearsCheckPetsFrame")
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
    frame:SetScript("OnHide", function()
        CloseAllDropdowns()
        if BCPns.HideDetails then BCPns.HideDetails() end
    end)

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
        "When you know a rank of a skill, hide lower ranks and keep the highest rank you know.",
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
