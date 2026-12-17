-- GPL-3.0 with additional terms under section 7: README.md, "License".

-- Each item's appearance state, from the player's own collection (docs/design.md, "States").
local _, ns = ...

ns.STATE = { HAVE = "have", OTHER_ITEM = "other_item", LEARNABLE = "learnable" }

-- Item link to itemModifiedAppearanceID, false for an item with no appearance.
local sourceOf = {}
-- itemModifiedAppearanceID to its state, false for no mark.
local stateOf = {}

local function SourceID(link)
	local source = sourceOf[link]
	if source == nil then
		local _, modified = C_TransmogCollection.GetItemInfo(link)
		-- An item whose data has not loaded gives nothing yet. Only a loaded one is known to have no appearance.
		if modified or C_Item.IsItemDataCachedByID(link) then
			source = modified or false
			sourceOf[link] = source
		end
	end
	return source
end

local function ReadState(source)
	local info = C_TransmogCollection.GetAppearanceInfoBySource(source)
	if info and info.sourceIsCollected then
		return ns.STATE.HAVE, info
	elseif info and info.appearanceIsCollected then
		return ns.STATE.OTHER_ITEM, info
	end
	-- Nothing from the call means uncollected (Blizzard_FrameXMLUtil/CollectionsUtil.lua, GetPreferredSourceID).
	local hasData, canCollect = C_TransmogCollection.PlayerCanCollectSource(source)
	if not hasData then
		return nil, info
	end
	return canCollect and ns.STATE.LEARNABLE or false, info, canCollect
end

-- The mark for an item link: a ns.STATE value, false for none, nil while the game is still loading its data.
function ns.StateFor(link)
	if not link then
		return false
	end
	local source = SourceID(link)
	if not source then
		return source
	end
	local state = stateOf[source]
	if state ~= nil then
		return state
	end
	local info, canCollect
	state, info, canCollect = ReadState(source)
	if state ~= nil then
		stateOf[source] = state
	end
	-- Which field decides learning on Forever is open (docs/design.md, "States"), so each new item logs them all.
	if ns.toolkit:IsLogging(ns.module) then
		ns.toolkit:Trace(ns.module, "appearance read", "item_id", C_Item.GetItemInfoInstant(link), "source_id", source,
			"state", state, "has_info", info and true or false,
			"source_collected", info and info.sourceIsCollected,
			"source_permanent", info and info.sourceIsCollectedPermanent,
			"source_conditional", info and info.sourceIsCollectedConditional,
			"appearance_collected", info and info.appearanceIsCollected,
			"any_valid", info and info.isAnySourceValidForPlayer,
			"can_display", info and info.canDisplayOnPlayer, "can_collect", canCollect)
	end
	return state
end

-- Whether a look is had from another item depends on the whole appearance, so any change clears every state.
function ns.ForgetStates()
	wipe(stateOf)
end
