local _, ns = ...

-- A working build's probes. The TOC's debug block keeps this file out of every player's build.
-- question shared look: does asking each item of a look disagree with the game only for looks the class can't wear?
-- question not collectable: does the game's account answer say no only for an item nobody can collect, such as Arclight Spanner, and which source type does it give one?

-- One line for each answer and source type, since a class can't wear many looks.
local seen = {}

local function First(key)
	local first = not seen[key]
	seen[key] = true
	return first
end

-- Called for a source the player does not have, with whether another item of its look is had.
function ns.ProbeLook(source, had)
	local info = C_TransmogCollection.GetAppearanceInfoBySource(source)
	local gameSays = info and info.appearanceIsCollected or false
	if had ~= gameSays and First("had " .. tostring(had)) then
		ns.module.log.working("shared look", "source", source, "had", had, "game", gameSays)
	end
	local hasData, canCollect = C_TransmogCollection.PlayerCanCollectSource(source)
	if not had and hasData and not canCollect then
		local sourceInfo = C_TransmogCollection.GetSourceInfo(source)
		local sourceType = tostring(sourceInfo and sourceInfo.sourceType)
		-- Blizzard's own test for an item transmog can't use, apart from one this class can't use
		-- (Mainline/DressUpFrames.lua, DressUpCustomSetDetailsSlotMixin:OnEnter).
		local _, account = C_TransmogCollection.AccountCanCollectSource(source)
		if First("type " .. sourceType .. " " .. tostring(account)) then
			ns.module.log.working("not collectable", "source", source, "type", sourceType, "account", account)
		end
	end
end
