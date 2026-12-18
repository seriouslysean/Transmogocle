local _, ns = ...

--@debug@
-- The toolkit's working-build log. Mark timings and loot window passes are traced, with blocked actions and
-- error lines from the game beside them. A tester build keeps only the lines in testerKeep.
-- question loot window: does each loot row's item get the state its look has, and does its mark go when the row is looted or the window closes?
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
