local _, ns = ...

-- A working build's probes. The TOC's debug block keeps this file out of every player's build.
-- question recipe name: does a shortened name's craft count end before the mark?

local seen = {}

-- Once for each shortened name and count.
function ns.ProbeRecipeName(row, icon)
	local name, count = row.Label:GetText(), row.Count:IsShown() and row.Count:GetText() or "none"
	if not row.Label:IsTruncated() or seen[name .. count] then return end
	local edge = (row.Count:IsShown() and row.Count or row.Label):GetRight()
	if not edge or not icon:GetLeft() then return end
	seen[name .. count] = true
	ns.module.log.working("recipe name", "name", name, "count", count, "gap", icon:GetLeft() - edge)
end
