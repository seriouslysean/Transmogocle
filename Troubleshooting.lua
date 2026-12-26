local _, ns = ...

-- A working build's probes. The TOC's debug block keeps this file out of every player's build.
-- question mark shown: do the marks open on the page's test steps look right in game? Read in the pictures the rows below take.

-- Rolls come at no set time, and quest rewards are gone with the quest.
local PICTURED = { quest = true, quest_log = true, rolls = true }
-- The quest log draws its rewards before it shows them (Mainline/QuestMapFrame.lua, QuestMapFrame_ShowQuestDetails).
local SHOWN_BY = 0.15
local OPAQUE = 0.9
-- Window to true, while its line waits.
local waitingToShow = {}

-- Writes a line once a drawn mark can be seen, one for each burst of draws.
function ns.ProbeMark(window, itemButton)
	if not PICTURED[window] or waitingToShow[window] then return end
	waitingToShow[window] = true
	C_Timer.After(SHOWN_BY, function()
		waitingToShow[window] = nil
		if itemButton:IsVisible() and itemButton:GetEffectiveAlpha() > OPAQUE then
			ns.module.log.working("mark shown", "window", window)
		end
	end)
end

-- A row goes once its step has passed.
if IsMacClient() then
	ns.toolkit:PictureWhen(ns.module, {
		{ "tm-mac", "mark shown", window = "quest" },
		{ "tm-mac-log", "mark shown", window = "quest_log" },
		{ "tm-roll", "mark shown", window = "rolls" },
	})
else
	ns.toolkit:PictureWhen(ns.module, {
		{ "tm-scroll", "marks drawn", window = "recipe_list", setting = "all" },
		{ "tm-rolls", "mark shown", window = "rolls" },
	})
end
