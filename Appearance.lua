-- Each item's appearance state, from the player's own collection (docs/design.md, "States").
local _, ns = ...

ns.STATE = { HAVE = "have", OTHER_ITEM = "other_item", LEARNABLE = "learnable" }

-- Item link or ID to itemModifiedAppearanceID. An item's look never changes.
local sourceOf = {}
-- Items the game gives no appearance for. Kept apart, as it may answer nothing for one it has not loaded fully.
local noLook = {}
-- itemModifiedAppearanceID to its itemAppearanceID, the look several items can share.
local lookOf = {}
-- itemModifiedAppearanceID to its state.
local stateOf = {}
-- itemAppearanceID to whether any of its items is collected.
local hadByLook = {}

-- False for an item with no appearance, nil while its data has not loaded.
local function SourceID(item)
	local source = sourceOf[item]
	if source then
		return source
	end
	if noLook[item] then
		return false
	end
	local look, modified = C_TransmogCollection.GetItemInfo(item)
	if modified then
		sourceOf[item] = modified
		lookOf[modified] = look
		return modified
	end
	if C_Item.IsItemDataCachedByID(item) then
		noLook[item] = true
		return false
	end
	return nil
end

-- Asks each item of the look, because the game's appearanceIsCollected is false for a collected look the class can't
-- wear (docs/design.md, "States").
local function LookHad(look)
	local had = hadByLook[look]
	if had == nil then
		had = false
		for _, source in ipairs(C_TransmogCollection.GetAllAppearanceSources(look)) do
			if C_TransmogCollection.PlayerHasTransmogItemModifiedAppearance(source) then
				had = true
				break
			end
		end
		hadByLook[look] = had
	end
	return had
end

--@debug@
-- One line for each answer and source type, since a class can't wear many looks.
local traced = {}

local function First(key)
	local first = not traced[key]
	traced[key] = true
	return first
end
--@end-debug@

local function ReadState(source)
	if C_TransmogCollection.PlayerHasTransmogItemModifiedAppearance(source) then
		return ns.STATE.HAVE
	end
	local had = LookHad(lookOf[source])
	--@debug@
	local info = C_TransmogCollection.GetAppearanceInfoBySource(source)
	local gameSays = info and info.appearanceIsCollected or false
	if had ~= gameSays and First("had " .. tostring(had)) then
		ns.toolkit:Trace(ns.module, "shared look", "source", source, "had", had, "game", gameSays)
	end
	--@end-debug@
	if had then
		return ns.STATE.OTHER_ITEM
	end
	-- Any character learns any look on Forever, by selling or disenchanting what it can't wear, so its canCollect,
	-- which answers for equipping, does not decide; only hasItemData counts (docs/design.md, "States").
	local hasData, canCollect = C_TransmogCollection.PlayerCanCollectSource(source)
	--@debug@
	if hasData and not canCollect then
		local sourceInfo = C_TransmogCollection.GetSourceInfo(source)
		local sourceType = tostring(sourceInfo and sourceInfo.sourceType)
		if First("type " .. sourceType) then
			ns.toolkit:Trace(ns.module, "not collectable", "source", source, "type", sourceType)
		end
	end
	--@end-debug@
	return hasData and ns.STATE.LEARNABLE or nil
end

-- The mark for an item link or ID: a ns.STATE value, false for none, nil while the game is still loading its data.
function ns.StateFor(item)
	if not item then
		return false
	end
	local source = SourceID(item)
	if not source then
		return source
	end
	local state = stateOf[source]
	if state ~= nil then
		return state
	end
	state = ReadState(source)
	if state ~= nil then
		stateOf[source] = state
	end
	return state
end

-- Whether a look is had from another item depends on the whole appearance, so any change clears every state.
function ns.ForgetStates()
	wipe(stateOf)
	wipe(hadByLook)
	wipe(noLook)
end
