local _, ns = ...

-- A working build's probes. The TOC's debug block keeps this file out of every player's build.
-- question mark shown: do the marks open on the page's test steps look right in game? Read in the pictures the rows below take.

-- Rolls come at no set time. The mouse and keyboard frames still wait for a look in game (docs/design.md, "Surfaces").
local PICTURED = { rolls = true }
local SHOWN_BY = 0.6 -- past a window's fade
local OPAQUE = 0.9
-- Window to true, while its line waits.
local waitingToShow = {}

-- Writes a line if the first mark of a burst of draws can still be seen a moment later.
function ns.ProbeMark(window, itemButton, icon)
	if not PICTURED[window] or waitingToShow[window] then return end
	waitingToShow[window] = true
	C_Timer.After(SHOWN_BY, function()
		waitingToShow[window] = nil
		if icon:IsVisible() and itemButton:GetEffectiveAlpha() > OPAQUE then
			ns.module.log.working("mark shown", "window", window)
		end
	end)
end

-- A row goes once its step has passed.
if IsMacClient() then
	ns.toolkit:PictureWhen(ns.module, {
		{ "tm-roll", "mark shown", window = "rolls" },
	})
else
	ns.toolkit:PictureWhen(ns.module, {
		{ "tm-scroll", "marks drawn", window = "recipe_list", setting = "all" },
	})
end
