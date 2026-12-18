local _, ns = ...

--@debug@
-- The toolkit's working-build log. Each new item's appearance fields are traced, with blocked actions and
-- error lines from the game beside them. A tester build keeps only the lines in testerKeep.
-- question collection probe: is a class-locked look (Red Defias Mask, rogue only) learned on a character of another class?
-- question appearance read: which of the appearance fields decides whether this character can learn a look on Forever?
-- question bank page: why do bank items show no mark (no look, hidden button, or no hook call)?
-- question bank marks slow: is a slow bank page spent on first reads (read_ms), on making marks, or on neither?
-- question merchant page: does each merchant and buyback item get the state its look has, and how long does a page take?
-- question quest rewards: does each quest reward item get the state its look has, in the quest giver's window and the quest log?
-- question loot window: does each loot row's item get the state its look has, and does its mark go when the row is looted or the window closes?
-- question bag marks slow: is a slow bag pass spent on first reads of an item's look (read_ms), on making marks, or on neither?
ns.module.testerKeep = {}

function ns.module.state()
	return "enabled", ns.db.enabled and true or false, "owned_checks", ns.db.ownedChecks and true or false,
		"controller_style", ns.toolkit.IsGamepadUI() and true or false
end

-- Started by Core.lua at login, after the options.
function ns.StartWorkingLog()
	ns.toolkit:StartLog(ns.module, ns.db, {})
	-- Items the player has had but not in bags now: a class-locked one (Red Defias Mask, rogue only) and one this
	-- character can't use that was learned by selling it (Training Sword of the Eagle).
	for _, itemID in ipairs({ 7997, 8178 }) do
		Item:CreateFromItemID(itemID):ContinueOnItemLoad(function()
			local appearance, source = C_TransmogCollection.GetItemInfo(itemID)
			local info = source and C_TransmogCollection.GetAppearanceInfoBySource(source)
			local hasData, canCollect
			if source then
				hasData, canCollect = C_TransmogCollection.PlayerCanCollectSource(source)
			end
			ns.toolkit:Trace(ns.module, "collection probe", "item_id", itemID, "appearance_id", appearance,
				"source_id", source, "has_transmog", C_TransmogCollection.PlayerHasTransmog(itemID),
				"source_collected", info and info.sourceIsCollected, "appearance_collected", info and info.appearanceIsCollected,
				"has_data", hasData, "can_collect", canCollect, "state", (ns.StateFor(select(2, C_Item.GetItemInfo(itemID)))))
		end)
	end
end
--@end-debug@
