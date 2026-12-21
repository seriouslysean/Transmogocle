local _, ns = ...

--@debug@
-- The toolkit's working-build log. Mark timings and roll passes are traced, with blocked actions and
-- error lines from the game beside them. A tester build keeps only the lines in testerKeep.
-- question rolls: which roll items get which state, on the mouse frames and the gamepad list?
-- question shared look: does asking each item of a look disagree with the game only for looks the class can't wear?
-- question not collectable: which source type does the game give an item nobody can collect, such as Arclight Spanner?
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
