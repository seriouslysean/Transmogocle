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
			{ kind = "checkbox", key = "ownedChecks", label = L["Show Checks on Owned Looks"], default = false,
				tooltip = L["A green check marks a look you have. A yellow check marks a look you have from another item."],
				onChange = ns.RefreshMarks },
		} },
	})
	toolkit:RegisterCommands(module, ns.commands)
	toolkit:FinishModule(module)
end
