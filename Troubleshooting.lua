local _, ns = ...

--@debug@
-- The toolkit's working-build log. Each new item's appearance fields are traced, with blocked actions and
-- error lines from the game beside them. A tester build keeps only the lines in testerKeep.
-- question appearance read: which of the appearance fields decides whether this character can learn a look on Forever,
-- and which collection line does Blizzard's own tooltip show for each state?
-- question bank page: why do bank items show no mark (no look, hidden button, or no hook call)?
-- question bank marks slow: is a slow bank page spent on first reads, on making marks, or on neither?
-- question merchant page: does each merchant and buyback item get the state its look has, and how long does a page take?
-- question quest rewards: does each quest reward item get the state its look has, in the quest giver's window and the quest log?
-- question loot window: does each loot row's item get the state its look has, and does its mark go when the row is looted or the window closes?
-- question bag marks slow: is a slow bag pass spent on first reads of an item's look, on making marks, or on neither?
ns.module.testerKeep = {}

function ns.module.state()
	return "enabled", ns.db.enabled and true or false, "owned_checks", ns.db.ownedChecks and true or false,
		"controller_style", ns.toolkit.IsGamepadUI() and true or false
end

-- Started by Core.lua at login, after the options.
function ns.StartWorkingLog()
	ns.toolkit:StartLog(ns.module, ns.db, {})
end
--@end-debug@
