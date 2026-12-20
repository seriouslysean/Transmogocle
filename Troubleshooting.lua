local _, ns = ...

--@debug@
-- The toolkit's working-build log. Mark timings, slow bag passes and loot window passes are traced, with blocked actions and
-- error lines from the game beside them. A tester build keeps only the lines in testerKeep.
-- question bag marks slow: is a bag pass over 4 ms the first open's mark creation, the reads, or the button count?
-- question rolls: which roll items get which state, on the mouse frames and the gamepad list?
-- question layer probe: which strata draws above the mouse roll frames and the loot history window? Remove once answered.
ns.module.testerKeep = {}

function ns.module.state()
	return "enabled", ns.db.enabled ~= false, "marks", ns.db.marks or ns.MARKS_DEFAULT,
		"controller_style", ns.toolkit.IsGamepadUI() and true or false
end

-- Started by Core.lua at login, after the options.
function ns.StartWorkingLog()
	ns.toolkit:StartLog(ns.module, ns.db, {})
end
--@end-debug@
