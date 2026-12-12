-- minimap.lua: movable minimap button for Bears Check Pets

local _, BCP = ...
local ICON = "Interface\\Icons\\Ability_Hunter_Pet_Wolf"

local btn
local angle = 45

local function UpdatePosition()
    if not btn then return end
    local rad = math.rad(angle)
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * 80, math.sin(rad) * 80)
end

local function CreateButton()
    if btn then return btn end
    btn = CreateFrame("Button", "BCP_MinimapButton", Minimap)
    btn:SetSize(32, 32)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")

    local icon = btn:CreateTexture(nil, "BACKGROUND")
    icon:SetAllPoints(btn)
    icon:SetTexture(ICON)
    btn.icon = icon

    local highlight = btn:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints(btn)
    highlight:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    highlight:SetBlendMode("ADD")

    btn:SetScript("OnClick", function(self, button)
        if button == "LeftButton" then
            if BCP.ToggleUI then BCP.ToggleUI() end
        elseif button == "RightButton" then
            if BCP.ToggleUI then BCP.ToggleUI("missing") end
        end
    end)

    btn:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function(s)
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            cx, cy = cx / scale, cy / scale
            angle = math.deg(math.atan2(cy - my, cx - mx))
            UpdatePosition()
        end)
    end)

    btn:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        if BearsCheckPetsDB then BearsCheckPetsDB.minimapAngle = angle end
    end)


    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("Bears Check Pets")
        local known = BCP.KnownCount and BCP.KnownCount() or 0
        local total = BCP.TotalRanks and BCP.TotalRanks() or 0
        GameTooltip:AddLine(string.format("Known pet ranks: %d / %d", known, total), 1, 0.84, 0.25)
        GameTooltip:AddLine("Left-click: Open checker", 1, 1, 1)
        GameTooltip:AddLine("Right-click: Open (not learned yet)", 1, 1, 1)
        GameTooltip:AddLine("Drag: Move button", 1, 1, 1)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    return btn
end

function BCP.ResetMinimapButton()
    angle = 45
    if BearsCheckPetsDB then BearsCheckPetsDB.minimapAngle = angle end
    UpdatePosition()
end

local evt = CreateFrame("Frame")
evt:RegisterEvent("PLAYER_LOGIN")
evt:SetScript("OnEvent", function()
    BCP.InitDB()
    if BearsCheckPetsDB and BearsCheckPetsDB.minimapAngle then
        angle = BearsCheckPetsDB.minimapAngle
    end
    CreateButton()
    UpdatePosition()
end)
