-- UI: set/item browser (left), dressed model (middle), pieces and their sources (right).
local _, ns = ...
local S = ns.Sources

local UI = {}
ns.UI = UI

local LIST_ROWS, LIST_ROW_H = 18, 22
local LIST_TOP = -136
local SLOT_ROWS, SLOT_ROW_H = 10, 24
local OPTION_ROWS = 6

-- Filtered, sorted list entries: { set = <C_TransmogSets set> } or
-- { item = <S.GetCategoryAppearances entry>, info = <source info> }.
local entries = {}
local counts = {}        -- setID -> { have, total }
local offset = 0
local selectedSetID, selectedSourceID, selectedVisualID

local READY = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t"
local NOT_READY = "|TInterface\\RaidFrame\\ReadyCheck-NotReady:14|t"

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

local options = CreateFrame("DropdownButton", nil, f, "WowStyle1DropdownTemplate")
options:SetWidth(110)
options:SetPoint("RIGHT", collections, "LEFT", -6, 0)
options:OverrideText(OPTIONS or "Options")
options:SetupMenu(function(_, root)
    local function Option(text, tooltip, key, onChange)
        local checkbox = root:CreateCheckbox(text,
            function() return TMRP_DB ~= nil and TMRP_DB[key] == true end,
            function()
                TMRP_DB[key] = not TMRP_DB[key]
                onChange()
            end)
        checkbox:SetTooltip(function(tip)
            GameTooltip_SetTitle(tip, text)
            GameTooltip_AddNormalLine(tip, tooltip)
        end)
    end
    Option("Blizzard arrow and map pin",
        "Show routes with the game's own map pin and on-screen arrow, next to TomTom if it is installed. Without TomTom they are always used.",
        "blizzardNav", function() ns.Route:Refresh() end)
    Option("Bundled AllTheThings locations",
        "Use the vendor, quest giver and zone locations that come with this addon, so AllTheThings does not have to be installed.",
        "bundledData", function() UI:UpdateOptions() end)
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
search:SetScript("OnTextChanged", function() offset = 0; UI:BuildList() end)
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
        UI:BuildList()
    end)
    return cb
end
Check("All classes", "allClasses", 8)
Check("Hide completed", "hideCompleted", 110)

-- Dropdowns: expansion, view (sets or one collection category: armor slot / weapon type),
-- armor type (sets and armor pieces), sort.
local dropdowns = {}
local function Dropdown(width, x, y, build)
    local dd = CreateFrame("DropdownButton", nil, left, "WowStyle1DropdownTemplate")
    dropdowns[#dropdowns + 1] = dd
    dd:SetWidth(width)
    dd:SetPoint("TOPLEFT", x, y)
    dd:SetupMenu(build)
    return dd
end

local function Radio(root, text, key, value)
    root:CreateRadio(text,
        -- The menu is generated at load time, before saved variables exist.
        function() return TMRP_DB ~= nil and TMRP_DB[key] == value end,
        function()
            TMRP_DB[key] = value
            offset = 0
            UI:BuildList()
        end)
end

Dropdown(140, 8, -58, function(_, root)
    Radio(root, "All expansions", "expansion", nil)
    local id = 0
    while _G["EXPANSION_NAME" .. id] do id = id + 1 end
    for expansionID = id - 1, 0, -1 do
        Radio(root, S.ExpansionName(expansionID), "expansion", expansionID)
    end
end)

Dropdown(140, 152, -58, function(_, root)
    Radio(root, "Sets", "category", nil)
    local armor, weapons = S.Categories()
    root:CreateDivider()
    root:CreateTitle("Items")
    for _, category in ipairs(armor) do
        Radio(root, category.name, "category", category.id)
    end
    root:CreateDivider()
    root:CreateTitle("Weapons")
    for _, category in ipairs(weapons) do
        Radio(root, category.name, "category", category.id)
    end
end)

Dropdown(140, 8, -84, function(_, root)
    Radio(root, "All armor types", "armor", nil)
    for armor = 1, 4 do
        Radio(root, S.ArmorTypeName(armor), "armor", armor)
    end
end)

Dropdown(140, 152, -84, function(_, root)
    Radio(root, "Expansion: newest first", "sort", nil)
    Radio(root, "Expansion: oldest first", "sort", "expOld")
    Radio(root, "Name", "sort", "name")
    Radio(root, "Fewest missing first", "sort", "missing")
    Radio(root, "Source (raid, dungeon, quest...)", "sort", "source")
end)

Dropdown(140, 8, -110, function(_, root)
    Radio(root, "All sources", "source", nil)
    Radio(root, "PvE (not PvP)", "source", "pve")
    root:CreateDivider()
    for _, key in ipairs(S.SOURCE_KEYS) do
        Radio(root, S.SourceLabel(key), "source", key)
    end
end)

local resultCount = Label(left, "GameFontDisableSmall")
resultCount:SetPoint("TOPRIGHT", -10, -38)
resultCount:SetJustifyH("RIGHT")

local scrollBar = CreateFrame("Slider", nil, left, "BackdropTemplate")
scrollBar:SetPoint("TOPRIGHT", -6, LIST_TOP)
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
        UI:UpdateListRows()
    end
end)

local listRows = {}
for i = 1, LIST_ROWS do
    local row = CreateFrame("Button", nil, left)
    row:SetHeight(LIST_ROW_H)
    row:SetPoint("TOPLEFT", 8, LIST_TOP - (i - 1) * LIST_ROW_H)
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
    row:SetScript("OnClick", function(self)
        if self.entry.set then
            UI:SelectSet(self.entry.set.setID)
        else
            UI:SelectItem(self.entry.item)
        end
    end)
    listRows[i] = row
end

left:EnableMouseWheel(true)
left:SetScript("OnMouseWheel", function(_, delta)
    scrollBar:SetValue(offset - delta * (IsShiftKeyDown() and LIST_ROWS or 3))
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

local function Matches(query, ...)
    if query == "" then return true end
    for i = 1, select("#", ...) do
        local text = select(i, ...)
        if text and text:lower():find(query, 1, true) then return true end
    end
    return false
end

local function SetCount(setID)
    local c = counts[setID]
    if not c then
        c = { S.CountSet(setID) }
        counts[setID] = c
    end
    return c[1], c[2]
end

-- Pieces without an armor type (cloaks, shirts, tabards, cosmetic sets) fit every filter.
local function ArmorMatches(armorType)
    return TMRP_DB.armor == nil or armorType == 0 or armorType == TMRP_DB.armor
end

local function AddSets(query)
    local faction = UnitFactionGroup("player")
    for _, set in ipairs(C_TransmogSets.GetAllSets() or {}) do
        local visible = (TMRP_DB.allClasses or (set.validForCharacter and (not set.requiredFaction or set.requiredFaction == faction)))
            and not (TMRP_DB.hideCompleted and set.collected)
            and not (set.hiddenUntilCollected and not set.collected)
            and (TMRP_DB.expansion == nil or set.expansionID == TMRP_DB.expansion)
            and ArmorMatches(S.SetArmorType(set.setID))
            and S.SourceMatches(S.SetSourceKeys(set), TMRP_DB.source)
            and Matches(query, set.name, set.label, set.description)
        if visible then
            local have, total = SetCount(set.setID)
            entries[#entries + 1] = {
                set = set, name = set.name, order = set.uiOrder or 0,
                expansionID = set.expansionID or 0, missing = total - have,
                sourceRank = S.SourceRank(S.SetSourceKeys(set)),
            }
        end
    end
end

-- Every appearance of one collection category, as listed by the Blizzard wardrobe
-- (it leaves out appearances that cannot be obtained).
local function AddItems(categoryID, query)
    for _, app in ipairs(S.GetCategoryAppearances(categoryID)) do
        local info = C_TransmogCollection.GetSourceInfo(app.sourceID)
        if info and (TMRP_DB.allClasses or app.usable) and not (TMRP_DB.hideCompleted and app.collected)
            and ArmorMatches(S.ItemArmorType(info.itemID))
            and S.SourceMatches(S.AppearanceSourceKeys(app.visualID), TMRP_DB.source) then
            -- Unknown until the item data arrives; GET_ITEM_INFO_RECEIVED rebuilds the list.
            local expansionID = S.ItemExpansion(info.itemID)
            if (TMRP_DB.expansion == nil or expansionID == TMRP_DB.expansion) and Matches(query, info.name) then
                entries[#entries + 1] = {
                    item = app, info = info, name = S.ItemName(info), order = app.visualID,
                    expansionID = expansionID or -1, missing = app.collected and 0 or 1,
                    sourceRank = S.SourceRank(S.AppearanceSourceKeys(app.visualID)),
                }
            end
        end
    end
end

-- Completed entries go last in "fewest missing" order: you are after the near-complete ones.
local function MissingKey(entry)
    return entry.missing == 0 and math.huge or entry.missing
end

local function Compare(a, b)
    local mode = TMRP_DB.sort
    if mode == "source" and a.sourceRank ~= b.sourceRank then
        return a.sourceRank < b.sourceRank
    elseif mode == "missing" and MissingKey(a) ~= MissingKey(b) then
        return MissingKey(a) < MissingKey(b)
    elseif (mode == nil or mode == "expOld") and a.expansionID ~= b.expansionID then
        if mode == "expOld" then return a.expansionID < b.expansionID end
        return a.expansionID > b.expansionID
    end
    if a.name ~= b.name then return a.name < b.name end
    return a.order < b.order
end

function UI:BuildList()
    local query = strtrim(search:GetText() or ""):lower()
    wipe(entries)
    if TMRP_DB.category then
        AddItems(TMRP_DB.category, query)
    else
        AddSets(query)
    end
    table.sort(entries, Compare)
    resultCount:SetText(string.format("%d %s", #entries, TMRP_DB.category and "items" or "sets"))

    local maxOffset = math.max(0, #entries - LIST_ROWS)
    offset = math.min(offset, maxOffset)
    scrollBar:SetMinMaxValues(0, maxOffset)
    scrollBar:SetValue(offset)
    self:UpdateListRows()
end

function UI:InvalidateCounts()
    wipe(counts)
    S.InvalidateCollection()
end

function UI:UpdateListRows()
    for i, row in ipairs(listRows) do
        local entry = entries[offset + i]
        row.entry = entry
        if entry and entry.set then
            local set = entry.set
            local have, total = SetCount(set.setID)
            local name = set.name
            if set.description and set.description ~= "" then
                name = name .. " |cff999999(" .. set.description .. ")|r"
            end
            row.name:SetText(name)
            row.count:SetText(string.format("%s%d/%d|r", have == total and "|cff20ff20" or "|cffffd100", have, total))
            row.selected:SetShown(set.setID == selectedSetID)
            row:Show()
        elseif entry then
            row.name:SetText(QualityHex(entry.info.quality) .. entry.name .. "|r")
            row.count:SetText(entry.item.collected and READY or NOT_READY)
            row.selected:SetShown(entry.item.visualID == selectedVisualID)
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
        local info = C_TransmogCollection.GetSourceInfo(selectedSourceID)
        setTitle:SetText(info and S.SlotName(info.categoryID) or "")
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
    local hint
    if selectedSetID then
        local set = C_TransmogSets.GetSetInfo(selectedSetID)
        hint = set and { instance = set.label, difficulty = set.description }
    end
    local options = selectedSourceID and S.GetOptions(selectedSourceID, hint) or {}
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

local function ShowSelection()
    UI:UpdateListRows()
    UI:UpdateSlots()
    UI:UpdateOptions()
    DressSet()
end

function UI:SelectSet(setID)
    selectedSetID, selectedSourceID, selectedVisualID = setID, nil, nil
    -- Preselect the first missing piece: that is usually what you came for.
    for _, item in ipairs(S.GetSetItems(setID)) do
        if not item.collected then selectedSourceID = item.sourceID break end
    end
    ShowSelection()
end

function UI:SelectItem(appearance)
    selectedSetID, selectedSourceID, selectedVisualID = nil, appearance.sourceID, appearance.visualID
    ShowSelection()
end

function UI:ShowSource(sourceID)
    selectedSetID, selectedSourceID, selectedVisualID = nil, sourceID, nil
    if not f:IsShown() then f:Show() end
    ShowSelection()
end

function UI:Refresh()
    self:BuildList()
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
    for _, dd in ipairs(dropdowns) do dd:GenerateMenu() end
    UI:Refresh()
    DressSet()
end)
