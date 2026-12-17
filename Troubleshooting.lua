-- GPL-3.0 with additional terms under section 7: README.md, "License".

local _, ns = ...

--@debug@
-- The toolkit's working-build log. Each new item's appearance fields are traced, with blocked actions and
-- error lines from the game beside them. A tester build keeps only the lines in testerKeep.
ns.module.testerKeep = {}

function ns.module.state()
	return "enabled", ns.db.enabled and true or false, "controller_style", ns.toolkit.IsGamepadUI() and true or false
end

-- Started by Core.lua at login, after the options.
function ns.StartWorkingLog()
	ns.toolkit:StartLog(ns.module, ns.db, {})
end
--@end-debug@
