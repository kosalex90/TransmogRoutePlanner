-- UI: set browser (left), dressed model (middle), set pieces and their sources (right).
local _, ns = ...
local S = ns.Sources

local UI = {}
ns.UI = UI

local SET_ROWS, SET_ROW_H = 21, 22
local SLOT_ROWS, SLOT_ROW_H = 10, 24
local OPTION_ROWS = 6

local sets = {}          -- filtered, sorted list of set tables from C_TransmogSets
local counts = {}        -- setID -> { have, total }
local offset = 0
local selectedSetID, selectedSourceID

local function Backdrop(frame, alpha)
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    frame:SetBackdropColor(0.04, 0.04, 0.06, alpha)
    frame:SetBackdropBorderColor(0.4, 0.4, 0.45, 1)
end

local function Label(parent, template, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    if text then fs:SetText(text) end
    return fs
end

local function QualityHex(quality)
    local c = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    return c and c.hex or "|cffffffff"
end

local function ItemLink(sourceID, itemID)
    local ok, a, _, _, _, _, link = pcall(C_TransmogCollection.GetAppearanceSourceInfo, sourceID)
    if ok and type(a) == "table" then link = a.itemLink end
    if ok and link then return link end
    return select(2, C_Item.GetItemInfo(itemID))
end

-- Main frame -----------------------------------------------------------------

local f = CreateFrame("Frame", "TMRP_MainFrame", UIParent, "BackdropTemplate")
f:SetSize(1000, 600)
f:SetPoint("CENTER")
f:SetFrameStrata("HIGH")
f:SetToplevel(true)
f:SetMovable(true)
f:SetClampedToScreen(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", f.StopMovingOrSizing)
Backdrop(f, 0.96)
f:Hide()
tinsert(UISpecialFrames, "TMRP_MainFrame")

local title = Label(f, "GameFontNormalLarge", ns.name)
title:SetPoint("TOPLEFT", 14, -12)

local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -2, -2)

local collections = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
collections:SetSize(110, 22)
collections:SetPoint("TOPRIGHT", -36, -9)
collections:SetText(COLLECTIONS or "Collections")
collections:SetScript("OnClick", function()
    if not pcall(ToggleCollectionsJournal, 5) then ToggleCollectionsJournal() end
end)

-- Left: set list -------------------------------------------------------------

local left = CreateFrame("Frame", nil, f, "BackdropTemplate")
left:SetPoint("TOPLEFT", 10, -40)
left:SetPoint("BOTTOMLEFT", 10, 10)
left:SetWidth(310)
Backdrop(left, 0.6)

local search = CreateFrame("EditBox", nil, left, "InputBoxTemplate")
search:SetSize(280, 20)
search:SetPoint("TOPLEFT", 14, -8)
search:SetAutoFocus(false)
search:SetScript("OnTextChanged", function() offset = 0; UI:BuildSetList() end)
search:SetScript("OnEscapePressed", search.ClearFocus)
local searchHint = Label(search, "GameFontDisableSmall", SEARCH or "Search")
searchHint:SetPoint("LEFT", 4, 0)
search:HookScript("OnTextChanged", function(self) searchHint:SetShown(self:GetText() == "") end)

local function Check(label, key, x)
    local cb = CreateFrame("CheckButton", nil, left, "UICheckButtonTemplate")
    cb:SetSize(22, 22)
    cb:SetPoint("TOPLEFT", x, -32)
    local text = Label(cb, "GameFontHighlightSmall", label)
    text:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    cb:SetScript("OnShow", function(self) self:SetChecked(TMRP_DB[key]) end)
    cb:SetScript("OnClick", function(self)
        TMRP_DB[key] = self:GetChecked()
        offset = 0
        UI:BuildSetList()
    end)
    return cb
end
Check("All classes", "allClasses", 8)
Check("Hide completed", "hideCompleted", 110)

local scrollBar = CreateFrame("Slider", nil, left, "BackdropTemplate")
scrollBar:SetPoint("TOPRIGHT", -6, -60)
scrollBar:SetPoint("BOTTOMRIGHT", -6, 8)
scrollBar:SetWidth(12)
scrollBar:SetOrientation("VERTICAL")
scrollBar:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
scrollBar:GetThumbTexture():SetSize(18, 24)
scrollBar:SetValueStep(1)
scrollBar:SetObeyStepOnDrag(true)
scrollBar:SetScript("OnValueChanged", function(_, value)
    value = math.floor(value + 0.5)
    if value ~= offset then
        offset = value
        UI:UpdateSetRows()
    end
end)

local setRows = {}
for i = 1, SET_ROWS do
    local row = CreateFrame("Button", nil, left)
    row:SetHeight(SET_ROW_H)
    row:SetPoint("TOPLEFT", 8, -60 - (i - 1) * SET_ROW_H)
    row:SetPoint("RIGHT", scrollBar, "LEFT", -4, 0)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.selected = row:CreateTexture(nil, "BACKGROUND")
    row.selected:SetAllPoints()
    row.selected:SetColorTexture(0.3, 0.5, 1, 0.25)
    row.count = Label(row, "GameFontHighlightSmall")
    row.count:SetPoint("RIGHT", -2, 0)
    row.count:SetJustifyH("RIGHT")
    row.name = Label(row, "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", 2, 0)
    row.name:SetPoint("RIGHT", row.count, "LEFT", -4, 0)
    row.name:SetWordWrap(false)
    row:SetScript("OnClick", function(self) UI:SelectSet(self.setID) end)
    setRows[i] = row
end

left:EnableMouseWheel(true)
left:SetScript("OnMouseWheel", function(_, delta)
    scrollBar:SetValue(offset - delta * (IsShiftKeyDown() and SET_ROWS or 3))
end)

-- Middle: model --------------------------------------------------------------

local modelBox = CreateFrame("Frame", nil, f, "BackdropTemplate")
modelBox:SetPoint("TOPLEFT", left, "TOPRIGHT", 8, 0)
modelBox:SetPoint("BOTTOMLEFT", left, "BOTTOMRIGHT", 8, 0)
modelBox:SetWidth(300)
Backdrop(modelBox, 0.6)

local model = CreateFrame("DressUpModel", nil, modelBox)
model:SetPoint("TOPLEFT", 6, -6)
model:SetPoint("BOTTOMRIGHT", -6, 34)
model:EnableMouse(true)
model:SetScript("OnMouseDown", function(self) self.dragX = GetCursorPosition() end)
model:SetScript("OnMouseUp", function(self) self.dragX = nil end)
model:SetScript("OnUpdate", function(self)
    if not self.dragX then return end
    local x = GetCursorPosition()
    self:SetFacing(self:GetFacing() + (x - self.dragX) / 80)
    self.dragX = x
end)

local function TryOn(sourceID)
    if not pcall(model.TryOn, model, sourceID) and ItemUtil and ItemUtil.CreateItemTransmogInfo then
        pcall(model.SetItemTransmogInfo, model, ItemUtil.CreateItemTransmogInfo(sourceID))
    end
end

local function DressSet()
    model:SetUnit("player")
    if not (selectedSetID or selectedSourceID) then return end
    model:Undress()
    if selectedSetID then
        for _, item in ipairs(S.GetSetItems(selectedSetID)) do TryOn(item.sourceID) end
    elseif selectedSourceID then
        TryOn(selectedSourceID)
    end
end

local resetButton = CreateFrame("Button", nil, modelBox, "UIPanelButtonTemplate")
resetButton:SetSize(90, 22)
resetButton:SetPoint("BOTTOMLEFT", 8, 8)
resetButton:SetText(RESET or "Reset")
resetButton:SetScript("OnClick", DressSet)

local undressButton = CreateFrame("Button", nil, modelBox, "UIPanelButtonTemplate")
undressButton:SetSize(90, 22)
undressButton:SetPoint("LEFT", resetButton, "RIGHT", 4, 0)
undressButton:SetText("Undress")
undressButton:SetScript("OnClick", function() model:Undress() end)

local modelHint = Label(modelBox, "GameFontDisableSmall", "Drag to rotate")
modelHint:SetPoint("BOTTOMRIGHT", -8, 14)

-- Right: set pieces + sources -------------------------------------------------

local right = CreateFrame("Frame", nil, f, "BackdropTemplate")
right:SetPoint("TOPLEFT", modelBox, "TOPRIGHT", 8, 0)
right:SetPoint("BOTTOMRIGHT", -10, 10)
Backdrop(right, 0.6)

local setTitle = Label(right, "GameFontNormal")
setTitle:SetPoint("TOPLEFT", 10, -10)
setTitle:SetPoint("RIGHT", -10, 0)
setTitle:SetWordWrap(false)
local setInfo = Label(right, "GameFontHighlightSmall")
setInfo:SetPoint("TOPLEFT", setTitle, "BOTTOMLEFT", 0, -3)
setInfo:SetPoint("RIGHT", -10, 0)

local slotHint = Label(right, "GameFontDisableSmall", "Click: where to get it   Ctrl-click: try on   Shift-click: link")
slotHint:SetPoint("TOPLEFT", setInfo, "BOTTOMLEFT", 0, -4)

local slotRows = {}
for i = 1, SLOT_ROWS do
    local row = CreateFrame("Button", nil, right)
    row:SetHeight(SLOT_ROW_H)
    row:SetPoint("TOPLEFT", 8, -58 - (i - 1) * SLOT_ROW_H)
    row:SetPoint("RIGHT", -8, 0)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.selected = row:CreateTexture(nil, "BACKGROUND")
    row.selected:SetAllPoints()
    row.selected:SetColorTexture(0.3, 0.5, 1, 0.25)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(SLOT_ROW_H - 4, SLOT_ROW_H - 4)
    row.icon:SetPoint("LEFT", 2, 0)
    row.status = row:CreateTexture(nil, "OVERLAY")
    row.status:SetSize(14, 14)
    row.status:SetPoint("RIGHT", -2, 0)
    row.text = Label(row, "GameFontHighlightSmall")
    row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    row.text:SetPoint("RIGHT", row.status, "LEFT", -4, 0)
    row.text:SetWordWrap(false)
    row:SetScript("OnClick", function(self)
        local link = ItemLink(self.sourceID, self.itemID)
        if IsModifiedClick("DRESSUP") then
            TryOn(self.sourceID)
        elseif IsModifiedClick("CHATLINK") and link then
            HandleModifiedItemClick(link)
        else
            selectedSourceID = self.sourceID
            UI:UpdateSlots()
            UI:UpdateOptions()
        end
    end)
    row:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        local link = ItemLink(self.sourceID, self.itemID)
        if link then GameTooltip:SetHyperlink(link) else GameTooltip:SetItemByID(self.itemID) end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    slotRows[i] = row
end

local detail = CreateFrame("Frame", nil, right, "BackdropTemplate")
detail:SetPoint("TOPLEFT", 6, -62 - SLOT_ROWS * SLOT_ROW_H)
detail:SetPoint("BOTTOMRIGHT", -6, 6)
Backdrop(detail, 0.5)

local detailTitle = Label(detail, "GameFontNormal", "Select a piece to see where it comes from")
detailTitle:SetPoint("TOPLEFT", 8, -8)
detailTitle:SetPoint("RIGHT", -8, 0)
detailTitle:SetWordWrap(false)

local wowhead = CreateFrame("EditBox", nil, detail, "InputBoxTemplate")
wowhead:SetHeight(18)
wowhead:SetPoint("BOTTOMLEFT", 70, 6)
wowhead:SetPoint("BOTTOMRIGHT", -10, 6)
wowhead:SetAutoFocus(false)
wowhead:SetScript("OnEditFocusGained", wowhead.HighlightText)
wowhead:SetScript("OnEscapePressed", wowhead.ClearFocus)
wowhead:SetScript("OnTextChanged", function(self, user)
    if user then self:SetText(self.url or "") ; self:HighlightText() end
end)
local wowheadLabel = Label(detail, "GameFontDisableSmall", "Wowhead:")
wowheadLabel:SetPoint("RIGHT", wowhead, "LEFT", -8, 0)
wowhead:Hide()

local optionRows = {}
for i = 1, OPTION_ROWS do
    local row = CreateFrame("Frame", nil, detail)
    row:SetHeight(26)
    row:SetPoint("TOPLEFT", 8, -28 - (i - 1) * 27)
    row:SetPoint("RIGHT", -8, 0)
    row.button = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    row.button:SetSize(60, 20)
    row.button:SetPoint("RIGHT")
    row.button:SetText("Route")
    row.button:SetScript("OnClick", function(self)
        ns.Route:Start(self:GetParent().target)
    end)
    row.text = Label(row, "GameFontHighlightSmall")
    row.text:SetPoint("LEFT")
    row.text:SetPoint("RIGHT", row.button, "LEFT", -6, 0)
    row.text:SetHeight(26)
    row.text:SetJustifyV("MIDDLE")
    row.text:SetWordWrap(true)
    optionRows[i] = row
end

-- Data / refresh -------------------------------------------------------------

local function Matches(set, query)
    if query == "" then return true end
    return set.name:lower():find(query, 1, true)
        or (set.label and set.label:lower():find(query, 1, true))
        or (set.description and set.description:lower():find(query, 1, true))
end

function UI:BuildSetList()
    local query = strtrim(search:GetText() or ""):lower()
    local faction = UnitFactionGroup("player")
    wipe(sets)
    for _, set in ipairs(C_TransmogSets.GetAllSets() or {}) do
        local visible = (TMRP_DB.allClasses or (set.validForCharacter and (not set.requiredFaction or set.requiredFaction == faction)))
            and not (TMRP_DB.hideCompleted and set.collected)
            and not (set.hiddenUntilCollected and not set.collected)
        if visible and Matches(set, query) then sets[#sets + 1] = set end
    end
    table.sort(sets, function(a, b)
        if (a.expansionID or 0) ~= (b.expansionID or 0) then return (a.expansionID or 0) > (b.expansionID or 0) end
        if a.name ~= b.name then return a.name < b.name end
        return (a.uiOrder or 0) < (b.uiOrder or 0)
    end)
    local maxOffset = math.max(0, #sets - SET_ROWS)
    offset = math.min(offset, maxOffset)
    scrollBar:SetMinMaxValues(0, maxOffset)
    scrollBar:SetValue(offset)
    self:UpdateSetRows()
end

function UI:InvalidateCounts()
    wipe(counts)
end

function UI:UpdateSetRows()
    for i, row in ipairs(setRows) do
        local set = sets[offset + i]
        if set then
            local c = counts[set.setID]
            if not c then
                c = { S.CountSet(set.setID) }
                counts[set.setID] = c
            end
            local have, total = c[1], c[2]
            local name = set.name
            if set.description and set.description ~= "" then
                name = name .. " |cff999999(" .. set.description .. ")|r"
            end
            row.setID = set.setID
            row.name:SetText(name)
            row.count:SetText(string.format("%s%d/%d|r", have == total and "|cff20ff20" or "|cffffd100", have, total))
            row.selected:SetShown(set.setID == selectedSetID)
            row:Show()
        else
            row:Hide()
        end
    end
end

function UI:UpdateSlots()
    local items = selectedSetID and S.GetSetItems(selectedSetID) or {}
    if not selectedSetID and selectedSourceID then
        local info = C_TransmogCollection.GetSourceInfo(selectedSourceID)
        if info then items = { { sourceID = selectedSourceID, collected = info.isCollected, info = info } } end
    end

    if selectedSetID then
        local info = C_TransmogSets.GetSetInfo(selectedSetID)
        local have, total = S.CountSet(selectedSetID)
        setTitle:SetText(info and info.name or "")
        local extra = info and ((info.description or "") .. ((info.label and info.label ~= "") and ("  " .. info.label) or "")) or ""
        setInfo:SetText(string.format("Collected %d/%d   %s", have, total, extra))
    elseif selectedSourceID then
        setTitle:SetText("Single item")
        setInfo:SetText("")
    else
        setTitle:SetText("Pick a set on the left")
        setInfo:SetText("")
    end

    for i, row in ipairs(slotRows) do
        local item = items[i]
        if item then
            local info = item.info
            row.sourceID, row.itemID = item.sourceID, info.itemID
            row.icon:SetTexture(C_TransmogCollection.GetSourceIcon(item.sourceID) or C_Item.GetItemIconByID(info.itemID))
            row.text:SetText(string.format("|cffaaaaaa%s:|r %s%s|r", S.SlotName(info.categoryID), QualityHex(info.quality), S.ItemName(info)))
            row.status:SetTexture(item.collected and "Interface\\RaidFrame\\ReadyCheck-Ready" or "Interface\\RaidFrame\\ReadyCheck-NotReady")
            row.icon:SetDesaturated(not item.collected)
            row.selected:SetShown(item.sourceID == selectedSourceID)
            row:Show()
        else
            row:Hide()
        end
    end
end

function UI:UpdateOptions()
    local options = selectedSourceID and S.GetOptions(selectedSourceID) or {}
    if selectedSourceID then
        local info = C_TransmogCollection.GetSourceInfo(selectedSourceID)
        detailTitle:SetText(info and (QualityHex(info.quality) .. S.ItemName(info) .. "|r") or "")
        wowhead.url = info and ("https://www.wowhead.com/item=" .. info.itemID) or ""
        wowhead:SetText(wowhead.url)
        wowhead:SetCursorPosition(0)
        wowhead:Show()
    else
        detailTitle:SetText("Select a piece to see where it comes from")
        wowhead:Hide()
    end
    for i, row in ipairs(optionRows) do
        local option = options[i]
        if option then
            row.target = option.target
            row.text:SetText(option.text)
            row.button:SetEnabled(option.target ~= nil)
            row:Show()
        else
            row:Hide()
        end
    end
end

function UI:SelectSet(setID)
    selectedSetID, selectedSourceID = setID, nil
    -- Preselect the first missing piece: that is usually what you came for.
    for _, item in ipairs(S.GetSetItems(setID)) do
        if not item.collected then selectedSourceID = item.sourceID break end
    end
    self:UpdateSetRows()
    self:UpdateSlots()
    self:UpdateOptions()
    DressSet()
end

function UI:ShowSource(sourceID)
    selectedSetID, selectedSourceID = nil, sourceID
    if not f:IsShown() then f:Show() end
    self:UpdateSetRows()
    self:UpdateSlots()
    self:UpdateOptions()
    DressSet()
end

function UI:Refresh()
    self:BuildSetList()
    self:UpdateSlots()
    self:UpdateOptions()
end

function UI:IsShown()
    return f:IsShown()
end

function UI:Toggle()
    f:SetShown(not f:IsShown())
end

f:SetScript("OnShow", function()
    UI:Refresh()
    DressSet()
end)
