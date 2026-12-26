local _, ns = ...

-- A working build's probes. The TOC's debug block keeps this file out of every player's build.
-- question late look: does an item with a look ever read as loading first, so that its mark is missing until a redraw?

-- Item link or ID to when it first read as loading.
local waiting = {}

-- answer is "loading", "look" or "none". Writes one line when an item starts to wait and one when it is answered.
function ns.ProbeLook(item, answer)
	local since = waiting[item]
	if answer == "loading" then
		if since then return end
		waiting[item] = GetTime()
	elseif since then
		waiting[item] = nil
	else
		return
	end
	ns.module.log.working("late look", "item", tostring(item):match("item:(%d+)") or item, "answer", answer,
		"after_s", since and GetTime() - since or 0)
end

-- question mark shown: do the marks open on the page's test steps look right in game? Read in the pictures the rows below take.

-- The loot window and the rolls come at no set time, and quest rewards are gone with the quest.
local PICTURED = { loot = true, quest = true, quest_log = true, rolls = true }
-- A loot row fades in for 0.1 s, and fades out as auto loot takes it (Mainline/LootFrame.xml, ShowAnim and SlideOutRightAnim).
local FADED_IN = 0.15
local OPAQUE = 0.9
-- Window to true, while its line waits.
local waitingToShow = {}

-- Writes a line once a drawn mark can be seen, one for each burst of draws.
function ns.ProbeMark(window, itemButton)
	if not PICTURED[window] or waitingToShow[window] then return end
	waitingToShow[window] = true
	C_Timer.After(FADED_IN, function()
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
		{ "tm-loot", "mark shown", window = "loot" },
		{ "tm-rolls", "mark shown", window = "rolls" },
	})
end
