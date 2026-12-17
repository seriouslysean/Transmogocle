-- GPL-3.0 with additional terms under section 7: README.md, "License".

-- Marks on bag items: a check, a dimmed check or a red X in the item's top-right corner (docs/design.md, "Marks").
local _, ns = ...

-- Blizzard's own pair (Blizzard_CharacterCreate/Camelot/Blizzard_CharacterCreate.lua).
local ATLAS = { have = "common-icon-checkmark", other_item = "common-icon-checkmark", learnable = "common-icon-redx" }
-- The dimmed check differs from the check by brightness, so it reads without color.
local ALPHA = { have = 1, other_item = 0.5, learnable = 1 }
-- Above the item button's own textures, cooldown and count.
local OVERLAY_LEVELS = 5

-- Our own frames, anchored over Blizzard's item buttons. A mark made with a Blizzard parent sets off smart
-- navigation's refresh from addon code, which the game refuses (docs/design.md, "Frames").
local holder = CreateFrame("Frame", nil, UIParent)

-- Per Blizzard item button, kept here and never as a field on their frame.
local marks = setmetatable({}, { __mode = "k" })
local hooked = setmetatable({}, { __mode = "k" })

local function Enabled()
	return ns.db and ns.db.enabled
end

local function Hide(itemButton)
	local mark = marks[itemButton]
	if mark then
		mark:Hide()
	end
end

local function Mark(itemButton)
	local mark = marks[itemButton]
	if not mark then
		mark = CreateFrame("Frame", nil, holder)
		mark.Icon = mark:CreateTexture(nil, "OVERLAY")
		mark.Icon:SetAllPoints()
		marks[itemButton] = mark
	end
	return mark
end

local function MarkButton(itemButton)
	local state = Enabled() and itemButton:IsVisible()
		and ns.StateFor(C_Container.GetContainerItemLink(itemButton:GetBagID(), itemButton:GetID()))
	if not state then
		Hide(itemButton)
		return
	end
	local mark = Mark(itemButton)
	-- The junk coin's size and offset, mirrored to the top-right (Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml).
	mark:SetSize(itemButton.JunkIcon:GetSize())
	mark:ClearAllPoints()
	mark:SetPoint("TOPRIGHT", itemButton, "TOPRIGHT", -1, 0)
	-- Bag frames are raised when clicked, so the layer is read each time.
	mark:SetFrameStrata(itemButton:GetFrameStrata())
	mark:SetFrameLevel(itemButton:GetFrameLevel() + OVERLAY_LEVELS)
	mark.Icon:SetAtlas(ATLAS[state])
	mark:SetAlpha(ALPHA[state])
	mark:Show()
end

local function MarkFrame(frame)
	for _, itemButton in frame:EnumerateValidItems() do
		MarkButton(itemButton)
	end
end

-- Every open bag's items again, and no mark left on a button that is gone.
local function RefreshAll()
	--@debug@
	local started = debugprofilestop()
	--@end-debug@
	for itemButton in pairs(marks) do
		if not (Enabled() and itemButton:IsVisible()) then
			Hide(itemButton)
		end
	end
	for _, frame in ContainerFrameUtil_EnumerateContainerFrames() do
		if frame:IsShown() then
			MarkFrame(frame)
		end
	end
	--@debug@
	ns.toolkit:Time(ns.module, "marks", started)
	--@end-debug@
end
ns.RefreshMarks = RefreshAll

-- A burst of collection or item-data events redraws once.
local Refresh = ns.toolkit:Coalesce(ns.module, RefreshAll, nil, "marks events")

local function ItemsUpdated(frame)
	--@debug@
	local started = debugprofilestop()
	--@end-debug@
	MarkFrame(frame)
	--@debug@
	ns.toolkit:Time(ns.module, "bag update", started)
	--@end-debug@
end

-- Each container frame copies its mixin's methods when it is made, so the hook goes on every frame
-- (docs/game.md, "Bags"). A frame's first open can run before its hook, so an open also redraws.
local function BagOpened()
	for _, frame in ContainerFrameUtil_EnumerateContainerFrames() do
		if not hooked[frame] then
			hooked[frame] = true
			hooksecurefunc(frame, "UpdateItems", ItemsUpdated)
		end
	end
	Refresh()
end

local function CollectionChanged()
	ns.ForgetStates()
	Refresh()
end

function ns.InitMarks()
	EventRegistry:RegisterCallback("ContainerFrame.OpenBag", BagOpened, ns)
	EventRegistry:RegisterCallback("ContainerFrame.CloseBag", Refresh, ns)
	ns.toolkit:EventFrame(ns.module, {
		TRANSMOG_COLLECTION_SOURCE_ADDED = CollectionChanged,
		TRANSMOG_COLLECTION_SOURCE_REMOVED = CollectionChanged,
		-- Blizzard asks again after these when the data was not all there (CollectionsUtil.lua, GetPreferredSourceID).
		TRANSMOG_COLLECTION_ITEM_UPDATE = CollectionChanged,
		TRANSMOG_SOURCE_COLLECTABILITY_UPDATE = CollectionChanged,
		-- A failed load is not read again: reading asks for it once more, and it would fail in a loop.
		GET_ITEM_INFO_RECEIVED = function(_, success)
			if success then
				Refresh()
			end
		end,
	})
end
