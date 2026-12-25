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
