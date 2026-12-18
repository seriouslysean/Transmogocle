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
	-- The appearance call can give nothing for a source the player has (a sold sword, read at login), so ask directly.
	if C_TransmogCollection.PlayerHasTransmogItemModifiedAppearance(source) then
		return ns.STATE.HAVE
	end
	local info = C_TransmogCollection.GetAppearanceInfoBySource(source)
	if info and info.appearanceIsCollected then
		return ns.STATE.OTHER_ITEM
	end
	-- Nothing from the call means uncollected (Blizzard_FrameXMLUtil/CollectionsUtil.lua, GetPreferredSourceID).
	-- Any character learns any look on Forever, by selling or disenchanting what it can't wear, so its canCollect,
	-- which answers for equipping, does not decide; only hasItemData counts (docs/design.md, "States").
	local hasData = C_TransmogCollection.PlayerCanCollectSource(source)
	return hasData and ns.STATE.LEARNABLE or nil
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
	--@debug@
	ns.reads = (ns.reads or 0) + 1
	local started = debugprofilestop()
	--@end-debug@
	state = ReadState(source)
	--@debug@
	ns.readMs = (ns.readMs or 0) + debugprofilestop() - started
	--@end-debug@
	if state ~= nil then
		stateOf[source] = state
	end
	return state
end

-- Whether a look is had from another item depends on the whole appearance, so any change clears every state.
-- The link's IDs go too, since the game may have given nothing for an item it had not loaded fully.
function ns.ForgetStates()
	wipe(stateOf)
	wipe(sourceOf)
end
