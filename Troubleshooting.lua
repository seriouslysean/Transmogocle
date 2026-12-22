local _, ns = ...

-- A working build's probes. The TOC's debug block keeps this file out of every player's build.
-- question rolls: which roll items get which state, on the mouse frames and the gamepad list?
-- question shared look: does asking each item of a look disagree with the game only for looks the class can't wear?
-- question not collectable: which source type does the game give an item nobody can collect, such as Arclight Spanner?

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
		if First("type " .. sourceType) then
			ns.module.log.working("not collectable", "source", source, "type", sourceType)
		end
	end
end

local rollItems = {}

function ns.ProbeRoll(frame, link, state)
	if link and frame.IconFrame:IsVisible() then
		table.insert(rollItems, tostring(C_Item.GetItemInfoInstant(link)) .. ":" .. tostring(state))
	end
end

-- The rolls of a pass, with those the hook marked since the last one.
function ns.ProbeRollPass()
	if #rollItems > 0 then
		ns.module.log.working("rolls", "items", (table.concat(rollItems, ",")))
		wipe(rollItems)
	end
end
