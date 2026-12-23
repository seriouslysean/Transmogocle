local _, ns = ...

-- A working build's probes. The TOC's debug block keeps this file out of every player's build.
-- question recipe name: does a cut name's craft count end inside the row?

local seen = {}

-- Once for each cut name and count in Blizzard's list.
function ns.ProbeRecipeName(row)
	local name, count = row.Label:GetText(), row.Count:IsShown() and row.Count:GetText() or "none"
	if not row.Label:IsTruncated() or seen[name .. count] then return end
	local text = (row.Count:IsShown() and row.Count or row.Label):GetRight()
	local edge = row.LockedIcon:IsShown() and row.LockedIcon:GetLeft() or row:GetRight()
	if not text or not edge then return end
	seen[name .. count] = true
	ns.module.log.working("recipe name", "name", name, "count", count, "gap", edge - text)
end
