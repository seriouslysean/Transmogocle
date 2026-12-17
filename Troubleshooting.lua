local _, ns = ...

--@debug@
-- The toolkit's working-build log. Each new item's appearance fields are traced, with blocked actions and
-- error lines from the game beside them. A tester build keeps only the lines in testerKeep.
-- question appearance read: which of the appearance fields decides whether this character can learn a look on Forever?
-- question mark placed: why does a placed mark not show on the Deck (atlas, size, layer or position)?
-- question marks shown: are placed marks hidden again by our own redraw or a bag close?
-- question marks hidden: are placed marks hidden again by our own redraw or a bag close?
ns.module.testerKeep = {}

function ns.module.state()
	return "enabled", ns.db.enabled and true or false, "controller_style", ns.toolkit.IsGamepadUI() and true or false
end

-- Started by Core.lua at login, after the options.
function ns.StartWorkingLog()
	ns.toolkit:StartLog(ns.module, ns.db, {})
end
--@end-debug@
