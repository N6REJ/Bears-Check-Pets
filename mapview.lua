-- Opens the built-in world map on a beast's spawn point with a pin.
-- The pin stays owned by the world map canvas so normal pan/zoom callbacks
-- keep working; it is only raised into the tooltip strata to stay visible.
local _, BCP = ...

local PIN_TEMPLATE = "BearsCheckPetsMapPinTemplate"

local target
local provider
local lastPin
local SetMap
local ConvertPos
local copyFrame
local zoomButton
local driver
local hideHooked
local originalWorldMapStrata
local waited = 0

-- WoW addons cannot write to the clipboard, so the text is pre-selected in a
-- box for the player to press Ctrl+C.
local function ShowCopyBox(text)
    if not copyFrame then
        copyFrame = CreateFrame("Frame", "BCPCopyCoordsFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
        copyFrame:SetSize(260, 70)
        copyFrame:SetPoint("CENTER")
        copyFrame:SetFrameStrata("FULLSCREEN_DIALOG")
        copyFrame:SetToplevel(true)
        if copyFrame.SetBackdrop then
            copyFrame:SetBackdrop({
                bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
                edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                tile = true, tileSize = 16, edgeSize = 16,
                insets = { left = 3, right = 3, top = 3, bottom = 3 },
            })
            copyFrame:SetBackdropColor(0, 0, 0, 0.95)
            copyFrame:SetBackdropBorderColor(0.85, 0.65, 0.15, 0.9)
        end
        local label = copyFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        label:SetPoint("TOP", 0, -10)
        label:SetText("Press Ctrl+C to copy, then Esc")
        local box = CreateFrame("EditBox", nil, copyFrame, "InputBoxTemplate")
        box:SetSize(200, 20)
        box:SetPoint("BOTTOM", 0, 14)
        box:SetAutoFocus(false)
        box:SetScript("OnEscapePressed", function() copyFrame:Hide() end)
        box:SetScript("OnEnterPressed", function() copyFrame:Hide() end)
        copyFrame.box = box
    end
    copyFrame.box:SetText(text)
    copyFrame:Show()
    copyFrame:Raise()
    copyFrame.box:SetFocus()
    copyFrame.box:HighlightText()
end

BearsCheckPetsMapPinMixin = CreateFromMixins(MapCanvasPinMixin)

function BearsCheckPetsMapPinMixin:OnLoad()
    if MapCanvasPinMixin.OnLoad then MapCanvasPinMixin.OnLoad(self) end
    self:UseFrameLevelType("PIN_FRAME_LEVEL_TOPMOST")
    self:SetHitRectInsets(-4, -4, -4, -4) -- keep the small diamond easy to click
    if self.SetMouseClickEnabled then self:SetMouseClickEnabled(true) end
    if self.SetMouseMotionEnabled then self:SetMouseMotionEnabled(true) end
end

-- Blizzard's scale callback calls straight into the pin's owning map. Ignore
-- the callback only when the pool has already cleared that ownership.
function BearsCheckPetsMapPinMixin:OnCanvasScaleChanged()
    local map = self:GetMap()
    local onCanvasScaleChanged = MapCanvasPinMixin.OnCanvasScaleChanged
    if map and map.GetGlobalPinScale and onCanvasScaleChanged then
        onCanvasScaleChanged(self)
    end
end

function BearsCheckPetsMapPinMixin:OnAcquired(t)
    self.target = t
    self:SetFrameStrata("TOOLTIP")
    self:SetPosition(t.x / 100, t.y / 100)
end

function BearsCheckPetsMapPinMixin:OnReleased()
    self.target = nil
    if MapCanvasPinMixin.OnReleased then MapCanvasPinMixin.OnReleased(self) end
end

function BearsCheckPetsMapPinMixin:OnMouseEnter()
    local t = self.target
    if not t then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(t.name or "Spawn point", 1, 0.84, 0.25)
    GameTooltip:AddLine(string.format("%.1f, %.1f", t.dx, t.dy), 0.8, 0.8, 0.8)
    GameTooltip:AddLine("Click to copy coords", 0.3, 0.9, 0.85)
    GameTooltip:Show()
end

function BearsCheckPetsMapPinMixin:OnMouseLeave()
    GameTooltip:Hide()
end

function BearsCheckPetsMapPinMixin:OnClick(button)
    local t = self.target
    if t and button == "LeftButton" then
        ShowCopyBox(string.format("%.1f, %.1f", t.dx, t.dy))
    end
end

local function HookMapHide()
    if hideHooked or not WorldMapFrame then return end
    WorldMapFrame:HookScript("OnHide", function()
        target = nil
        lastPin = nil
        if zoomButton then zoomButton:Hide() end
        if copyFrame then copyFrame:Hide() end
        if originalWorldMapStrata and WorldMapFrame.SetFrameStrata then
            WorldMapFrame:SetFrameStrata(originalWorldMapStrata)
            originalWorldMapStrata = nil
        end
    end)
    hideHooked = true
end

local function SetupProvider()
    if provider then return true end
    if not (WorldMapFrame and WorldMapFrame.AddDataProvider
        and MapCanvasDataProviderMixin and MapCanvasPinMixin) then
        return false
    end
    if WorldMapFrame.SetPinTemplateType then
        WorldMapFrame:SetPinTemplateType(PIN_TEMPLATE, "Button")
    end
    provider = CreateFromMixins(MapCanvasDataProviderMixin)
    function provider:RemoveAllData()
        local map = self:GetMap()
        if map then map:RemoveAllPinsByTemplate(PIN_TEMPLATE) end
        lastPin = nil
    end
    function provider:RefreshAllData()
        self:RemoveAllData()
        local map = self:GetMap()
        if not map or not target then return end
        local actual = map:GetMapID()
        -- Never drive the map from the provider. The user can open or browse
        -- the world map freely; a stale target must not pull it back.
        if actual ~= target.shownMap then return end
        lastPin = map:AcquirePin(PIN_TEMPLATE, target)
    end
    function provider:OnMapChanged()
        local map = self:GetMap()
        if not map then return end
        if not target then
            self:RemoveAllData()
            return
        end
        local actual = map:GetMapID()
        if actual == target.shownMap then
            self:RefreshAllData()
            return
        end
        -- Keep the pin aligned on related maps; retain the target while the
        -- canvas is still changing maps or the current map cannot show it.
        local x, y = ConvertPos(target.mapId, target.dx, target.dy, actual)
        if x then
            target.shownMap = actual
            target.x, target.y = x, y
            self:RefreshAllData()
        else
            self:RemoveAllData()
        end
    end
    WorldMapFrame:AddDataProvider(provider)
    HookMapHide()
    return true
end

-- Converts a position between maps through world coordinates. Returns nil when
-- the client lacks the map APIs or the point is not on the target map.
ConvertPos = function(fromMap, x, y, toMap)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and C_Map.GetMapPosFromWorldPos and CreateVector2D) then
        return nil
    end
    local ok, continent, world = pcall(C_Map.GetWorldPosFromMapPos, fromMap, CreateVector2D(x / 100, y / 100))
    if not ok or not world then return nil end
    local ok2, _, pos = pcall(C_Map.GetMapPosFromWorldPos, continent, world, toMap)
    if not ok2 or not pos then return nil end
    return pos.x * 100, pos.y * 100
end

local function ParentOf(mapId)
    if not (C_Map and C_Map.GetMapInfo) then return nil end
    local ok, info = pcall(C_Map.GetMapInfo, mapId)
    if ok and type(info) == "table" and info.parentMapID and info.parentMapID > 0 then
        return info.parentMapID
    end
end

SetMap = function(mapId)
    local ok, err
    if WorldMapFrame.SetMapID then
        ok, err = pcall(WorldMapFrame.SetMapID, WorldMapFrame, mapId)
    elseif SetMapByID then
        ok, err = pcall(SetMapByID, mapId)
    else
        ok, err = false, "no map API on this client"
    end
    if not ok then
        print("|cffffd200Bears Check Pets:|r could not open map " .. tostring(mapId) .. ": " .. tostring(err))
    end
    return ok
end

-- The map finishes changing maps a moment after SetMapID, so the pin is
-- refreshed once it has settled.
driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function(self, elapsed)
    waited = waited + elapsed
    if not target then
        self:Hide()
        return
    end
    if waited < 0.1 then return end
    local ok, actual = pcall(WorldMapFrame.GetMapID, WorldMapFrame)
    if ok and actual and actual ~= target.shownMap then
        local x, y = ConvertPos(target.mapId, target.dx, target.dy, actual)
        if x then
            target.shownMap = actual
            target.x, target.y = x, y
        end
    end
    if provider then provider:RefreshAllData() end
    self:Hide()
end)

local function RequestRefresh()
    waited = 0
    driver:Show()
end

local function ZoomOut()
    if not target then return end
    local parent = ParentOf(target.shownMap)
    if not parent then
        print("|cffffd200Bears Check Pets:|r this is already the top-level map.")
        return
    end
    local px, py = ConvertPos(target.mapId, target.dx, target.dy, parent)
    target.shownMap = parent
    if px then
        target.x, target.y = px, py
    end
    SetMap(parent)
    RequestRefresh()
end

local function BuildZoomButton()
    zoomButton = CreateFrame("Button", nil, WorldMapFrame, "UIPanelButtonTemplate")
    zoomButton:SetSize(120, 24)
    zoomButton:SetPoint("BOTTOMLEFT", WorldMapFrame, "BOTTOMLEFT", 20, 20)
    zoomButton:SetText("Zoom out")
    zoomButton:SetFrameStrata("FULLSCREEN_DIALOG")
    zoomButton:SetScript("OnClick", ZoomOut)
    zoomButton:Hide()
end

function BCP.ShowMapAt(mapId, x, y, name)
    if not WorldMapFrame then
        print("|cffffd200Bears Check Pets:|r the world map is not available.")
        return
    end
    if type(x) ~= "number" or type(y) ~= "number" or not mapId then
        target = nil
        if zoomButton then zoomButton:Hide() end
        return
    end
    -- The details window can remain topmost in DIALOG strata. Close it before
    -- opening and raising the world map so it cannot cover the requested spawn.
    if BCP.HideDetails then BCP.HideDetails() end
    if not zoomButton then BuildZoomButton() end
    if WorldMapFrame.GetFrameStrata and WorldMapFrame.SetFrameStrata then
        originalWorldMapStrata = originalWorldMapStrata or WorldMapFrame:GetFrameStrata()
        WorldMapFrame:SetFrameStrata("FULLSCREEN_DIALOG")
    end
    if WorldMapFrame.SetToplevel then WorldMapFrame:SetToplevel(true) end
    if WorldMapFrame.SetFrameLevel then WorldMapFrame:SetFrameLevel(100) end
    target = { mapId = mapId, shownMap = mapId, x = x, y = y, dx = x, dy = y, name = name }
    ShowUIPanel(WorldMapFrame)
    if WorldMapFrame.Raise then WorldMapFrame:Raise() end
    SetMap(mapId)
    if not SetupProvider() then
        print("|cffffd200Bears Check Pets:|r this client does not support map pins.")
        zoomButton:Hide()
        return
    end
    RequestRefresh()
    zoomButton:Show()
end
