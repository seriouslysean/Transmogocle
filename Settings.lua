local addonName, ns = ...
local L = ns.L

-- One table drives the chat help and the Commands rows; the toolkit adds the "open the options" entry and help.
ns.commands = {}

function ns.InitSettings()
	local toolkit = ns.toolkit
	local module = toolkit:RegisterModule(addonName)
	toolkit:BuildOptions(module, ns.options, {
		{ place = "lead", rows = {
			{ kind = "checkbox", key = "enabled", label = L["Enable Transmogocle"], default = true,
				tooltip = L["Display marks on items with appearances you haven't collected."], onChange = ns.RefreshMarks },
			{ kind = "choice", key = "marks", under = "enabled", label = L["Mark Appearances"], default = ns.MARKS_DEFAULT,
				tooltip = L["Controls which appearances are marked on items."], onChange = ns.RefreshMarks, values = {
					{ value = ns.MARK_STOPS[1], label = HOUSING_CATALOG_FILTERS_UNCOLLECTED, description = L["Only mark appearances you haven't collected."] },
					{ value = ns.MARK_STOPS[2], label = L["Shared Appearances"],
						description = L["Mark appearances you haven't collected, and items that share an appearance you've collected."] },
					{ value = ns.MARK_STOPS[3], label = ALL, description = L["Mark all appearances, including those you've collected."] },
				} },
		} },
	})
	toolkit:RegisterCommands(module, ns.commands)
	toolkit:FinishModule(module)
end
