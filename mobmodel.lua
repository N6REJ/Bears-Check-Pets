-- Beast popup: a 3D model rotated by dragging, with a static image fallback for
-- Forever beasts whose model file does not load.
local _, BCP = ...

local popup
local probe
local currentNpc
local probeTime = 0
local stableTime = 0
local lastFile
local FALLBACK_AFTER = 6 -- seconds to wait for a model file before showing an image

local function CursorOverModel()
    local m = popup.model
    if not m:IsVisible() then return false end
    local left, bottom, width, height = m:GetLeft(), m:GetBottom(), m:GetWidth(), m:GetHeight()
    if not left then return false end
    local scale = m:GetEffectiveScale()
    local x, y = GetCursorPosition()
    x, y = x / scale, y / scale
    return x >= left and x <= left + width and y >= bottom and y <= bottom + height
end

local function SetModelFacing(model, rad)
    if model.SetFacing then
        model:SetFacing(rad)
    elseif model.SetRotation then
        model:SetRotation(rad)
    end
end

local function FitImage()
    local info = currentNpc and BCP.MobImages and BCP.MobImages[currentNpc]
    if not info or not info.width or not info.height then return end
    local maxW, maxH = 358, 392 -- same area the PlayerModel occupies
    local scale = math.min(maxW / info.width, maxH / info.height)
    popup.image:SetSize(info.width * scale, info.height * scale)
    popup.image:SetPoint("CENTER", popup, "CENTER", 0, 0)
end

local function ShowImageFallback()
    probe = nil
    local info = currentNpc and BCP.MobImages and BCP.MobImages[currentNpc]
    popup.model:Hide()
    if not info or not info.texture then
        popup.image:Hide()
        popup.status:SetText("No model or image available for this beast")
        return
    end
    popup.image:SetTexture(info.texture)
    popup.image:SetTexCoord(0, 1, 0, 1)
    FitImage()
    popup.image:Show()
    popup.status:SetText("Model unavailable - showing image")
end

local function ModelFileId()
    if not popup.model.GetModelFileID then return nil end
    local ok, v = pcall(popup.model.GetModelFileID, popup.model)
    if not ok or not v or v == 0 then return nil end
    return v
end

local function BuildPopup()
    popup = CreateFrame("Frame", "BCPMobModelFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    if type(UISpecialFrames) == "table" then
        local seen = false
        for _, v in ipairs(UISpecialFrames) do if v == "BCPMobModelFrame" then seen = true break end end
        if not seen then table.insert(UISpecialFrames, "BCPMobModelFrame") end
    end
    popup:SetSize(390, 480)
    if popup.SetBackdrop then
        popup:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        popup:SetBackdropColor(0, 0, 0, 0.95)
        popup:SetBackdropBorderColor(0.85, 0.65, 0.15, 0.9)
    end
    popup:SetPoint("CENTER")
    popup:SetFrameStrata("FULLSCREEN_DIALOG")
    popup:SetToplevel(true)
    popup:SetMovable(true)
    popup:EnableMouse(true)
    popup:RegisterForDrag("LeftButton")
    popup:SetScript("OnDragStart", popup.StartMoving)
    popup:SetScript("OnDragStop", popup.StopMovingOrSizing)

    popup.title = popup:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    popup.title:SetPoint("TOP", 0, -14)
    popup.title:SetTextColor(1, 0.84, 0.25)

    popup.image = popup:CreateTexture(nil, "ARTWORK")
    popup.image:SetPoint("CENTER", popup, "CENTER", 0, 0)
    popup.image:Hide()

    popup.model = CreateFrame("PlayerModel", nil, popup)
    popup.model:SetPoint("TOPLEFT", 16, -44)
    popup.model:SetPoint("BOTTOMRIGHT", -16, 44)
    popup.model:EnableMouse(true)
    popup.facing = 0

    local wasDown = false
    popup:SetScript("OnUpdate", function()
        local down = IsMouseButtonDown("LeftButton")
        if down and not wasDown and CursorOverModel() then
            popup.dragX = GetCursorPosition()
            popup.dragFacing = popup.facing
        end
        wasDown = down
        if popup.dragX and down then
            local x = GetCursorPosition()
            popup.facing = popup.dragFacing + (x - popup.dragX) / 100
            SetModelFacing(popup.model, popup.facing)
        elseif not down then
            popup.dragX = nil
        end
    end)

    popup.status = popup:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    popup.status:SetPoint("BOTTOM", 0, 42)
    popup.status:SetTextColor(1, 0.84, 0.25)

    local close = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
    close:SetSize(80, 22)
    close:SetPoint("BOTTOM", 0, 12)
    close:SetText("Close")
    close:SetScript("OnClick", function() popup:Hide() end)
end

function BCP.ShowMobModel(npcId, name)
    if not popup then BuildPopup() end
    currentNpc = npcId
    popup.title:SetText(name or ("NPC " .. tostring(npcId)))
    popup.image:Hide()
    popup.model:Show()
    popup.model:ClearModel()
    probe = nil

    if not popup.model.SetCreature then
        ShowImageFallback()
        popup:Show()
        popup:Raise()
        return
    end

    local displayId = BCP.DisplayIDs and BCP.DisplayIDs[npcId]
    local ok
    if displayId and popup.model.SetDisplayInfo then
        ok = pcall(popup.model.SetDisplayInfo, popup.model, displayId)
    else
        ok = pcall(popup.model.SetCreature, popup.model, npcId)
    end
    if not ok then
        ShowImageFallback()
        popup:Show()
        popup:Raise()
        return
    end

    popup.model:SetPosition(0, 0, 0)
    popup:Show()
    popup:Raise()
    popup.status:SetText("Loading model...")
    probe = popup.model
    probeTime = 0
    stableTime = 0
    lastFile = ModelFileId()
end

if not BCP.modelProbe then
    BCP.modelProbe = CreateFrame("Frame")
    BCP.modelProbe:SetScript("OnUpdate", function(self, elapsed)
        if not probe then return end
        if not popup or not popup:IsShown() then
            probe = nil
            return
        end
        probeTime = probeTime + elapsed
        local file = ModelFileId()
        if file ~= lastFile then
            lastFile = file
            stableTime = 0
        else
            stableTime = stableTime + elapsed
        end
        if lastFile and stableTime > 0.8 then
            popup.model:Show()
            popup.image:Hide()
            popup.status:SetText("")
            probe = nil
        elseif probeTime > FALLBACK_AFTER then
            ShowImageFallback()
        end
    end)
end
