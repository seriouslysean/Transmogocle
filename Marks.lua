-- Marks on bag items: a check, a dimmed check or a red X in the item's top-right corner (docs/design.md, "Marks").
local _, ns = ...

-- Blizzard's own pair (Blizzard_CharacterCreate/Camelot/Blizzard_CharacterCreate.lua).
local ATLAS = {
	[ns.STATE.HAVE] = "common-icon-checkmark",
	[ns.STATE.OTHER_ITEM] = "common-icon-checkmark",
	[ns.STATE.LEARNABLE] = "common-icon-redx",
}
-- The dimmed check differs from the check by brightness, so it reads without color.
local ALPHA = { [ns.STATE.HAVE] = 1, [ns.STATE.OTHER_ITEM] = 0.5, [ns.STATE.LEARNABLE] = 1 }
-- Blizzard's bag frames are toplevel, raised above everything in their MEDIUM strata as they open, so a mark at
-- any MEDIUM level draws under the items. HIGH is the strata Blizzard uses above them (Mainline/ContainerFrame.xml,
-- ContainerFrameCombinedBags.CountContainer).
local ABOVE_BAGS = "HIGH"
-- Above the item button's own textures, cooldown and count.
local OVERLAY_LEVELS = 5

-- Our own frames, anchored over Blizzard's item buttons. A mark made with a Blizzard parent sets off smart
-- navigation's refresh from addon code, which the game refuses (docs/design.md, "Frames").
local holder = CreateFrame("Frame", nil, UIParent)

-- Per Blizzard item button, kept here and never as a field on their frame.
local marks = setmetatable({}, { __mode = "k" })
--@debug@
local placementTraced = false
--@end-debug@

-- Every bag frame, read from the frames themselves, which Blizzard makes at load from XML. Blizzard's
-- enumerator builds its list lazily, and a list our code built would be read by Blizzard's own bag code
-- (Mainline/ContainerFrame.lua, ContainerFrameUtil_EnumerateContainerFrames).
local bagFrames = { ContainerFrameCombinedBags }
for _, frame in ipairs(ContainerFrameContainer.ContainerFrames) do
	table.insert(bagFrames, frame)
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
		-- The junk coin's offset, mirrored to the top-right (Mainline/ContainerFrame.xml).
		mark:SetPoint("TOPRIGHT", itemButton, "TOPRIGHT", -1, 0)
		marks[itemButton] = mark
	end
	return mark
end

local function MarkButton(itemButton)
	local state = ns.db.enabled ~= false and itemButton:IsVisible()
		and ns.StateFor(C_Container.GetContainerItemLink(itemButton:GetBagID(), itemButton:GetID()))
	if not state then
		Hide(itemButton)
		return
	end
	local mark = Mark(itemButton)
	-- Blizzard scales bag frames down to fit the screen, and the mark's parent is not the bag.
	mark:SetScale(itemButton:GetEffectiveScale() / holder:GetEffectiveScale())
	mark:SetSize(itemButton.JunkIcon:GetSize())
	mark:SetFrameStrata(ABOVE_BAGS)
	mark:SetFrameLevel(itemButton:GetFrameLevel() + OVERLAY_LEVELS)
	mark.Icon:SetAtlas(ATLAS[state])
	mark:SetAlpha(ALPHA[state])
	mark:Show()
	--@debug@
	if not placementTraced then
		placementTraced = true
		local atlas = C_Texture.GetAtlasInfo(ATLAS[state])
		local width, height = mark:GetSize()
		ns.toolkit:Trace(ns.module, "mark placed", "state", state, "atlas_found", atlas and true or false,
			"icon_atlas", mark.Icon:GetAtlas(), "width", width, "height", height, "scale", mark:GetScale(),
			"junk_width", (itemButton.JunkIcon:GetSize()), "strata", mark:GetFrameStrata(), "level", mark:GetFrameLevel(),
			"button_strata", itemButton:GetFrameStrata(), "button_level", itemButton:GetFrameLevel(),
			"visible", mark:IsVisible(), "holder_visible", holder:IsVisible(), "alpha", mark:GetEffectiveAlpha(),
			"left", mark:GetLeft(), "top", mark:GetTop(), "button_left", itemButton:GetLeft(), "button_top", (itemButton:GetTop()))
	end
	--@end-debug@
end

local function MarkFrame(frame)
	--@debug@
	local started = debugprofilestop()
	--@end-debug@
	for _, itemButton in frame:EnumerateValidItems() do
		MarkButton(itemButton)
	end
	--@debug@
	ns.toolkit:Time(ns.module, "bag marks", started)
	--@end-debug@
end

local function HideFrame(frame)
	--@debug@
	local count = 0
	--@end-debug@
	for _, itemButton in frame:EnumerateValidItems() do
		--@debug@
		if marks[itemButton] and marks[itemButton]:IsShown() then count = count + 1 end
		--@end-debug@
		Hide(itemButton)
	end
	--@debug@
	ns.toolkit:Trace(ns.module, "marks hidden", "frame", frame:GetName(), "shown_before", count)
	--@end-debug@
end

-- Every open bag's items again, and no mark left on a button that is gone.
local function RefreshAll()
	for itemButton in pairs(marks) do
		if not (ns.db.enabled ~= false and itemButton:IsVisible()) then
			Hide(itemButton)
		end
	end
	for _, frame in ipairs(bagFrames) do
		if frame:IsShown() then
			MarkFrame(frame)
		end
	end
	--@debug@
	local shown, first = 0, nil
	for itemButton, mark in pairs(marks) do
		if mark:IsVisible() then
			shown = shown + 1
			first = first or itemButton
		end
	end
	ns.toolkit:Trace(ns.module, "marks shown", "count", shown, "combined_shown", ContainerFrameCombinedBags:IsShown(),
		"combined_level", ContainerFrameCombinedBags:GetFrameLevel(), "button_level", first and first:GetFrameLevel(),
		"mark_level", first and marks[first]:GetFrameLevel())
	--@end-debug@
end
ns.RefreshMarks = RefreshAll

-- A burst of collection or item-data events redraws once.
local Refresh = ns.toolkit:Coalesce(ns.module, RefreshAll, nil, "marks events")

local function CollectionChanged()
	ns.ForgetStates()
	Refresh()
end

function ns.InitMarks()
	-- Each frame copies its mixin's methods when it is made, so the hook goes on every frame (docs/game.md, "Bags").
	for _, frame in ipairs(bagFrames) do
		hooksecurefunc(frame, "UpdateItems", MarkFrame)
	end
	-- Blizzard scales the other open bags again on each open and close, so both redraw.
	EventRegistry:RegisterCallback("ContainerFrame.OpenBag", Refresh, ns)
	EventRegistry:RegisterCallback("ContainerFrame.CloseBag", function(_, frame)
		HideFrame(frame)
		Refresh()
	end, ns)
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
