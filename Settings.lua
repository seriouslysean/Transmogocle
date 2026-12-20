local addonName, ns = ...
local L = ns.L

-- One table drives the chat help and the Commands rows; the kit adds the "open the options" entry and help.
ns.commands = {}

function ns.InitSettings()
	local toolkit = ns.toolkit
	local module = toolkit:RegisterModule(addonName)
	toolkit:BuildOptions(module, ns.db, {
		{ heading = GENERAL, place = "features", rows = {
			{ kind = "checkbox", key = "enabled", label = L["Enable Transmogocle"], default = true,
				tooltip = L["Turns Transmogocle on or off."], onChange = ns.RefreshMarks },
			{ kind = "choice", key = "marks", label = L["Mark Appearances"], default = ns.MARKS_DEFAULT,
				tooltip = L["Choose which appearances get a mark on items."], onChange = ns.RefreshMarks, values = {
					{ value = ns.MARK_STOPS[1], label = HOUSING_CATALOG_FILTERS_UNCOLLECTED, description = L["Marks appearances you haven't collected."] },
					{ value = ns.MARK_STOPS[2], label = L["Other Items Too"],
						description = L["Also marks ones from another item, which add nothing new."] },
					{ value = ns.MARK_STOPS[3], label = ALL, description = L["Also marks ones collected from this item."] },
				} },
		} },
	})
	toolkit:RegisterCommands(module, ns.commands)
	toolkit:FinishModule(module)
end
