local addonName, ns = ...
-- The toolkit's work file (Libs/JigBoltgripToolkit/Work.lua) has set ns.toolkit by now; the locale is looked up once.
ns.L = LibStub("AceLocale-3.0"):GetLocale(addonName)

-- The module's record, from file load on: every file names the module to the toolkit with ns.module. The class
-- is the one whose color the name takes in chat.
ns.module = ns.toolkit:NewModule(addonName, "WARRIOR", "transmogocle")

-- The settings on the log's session line.
function ns.module.state()
	return "enabled", ns.options.enabled ~= false, "marks", ns.options.marks or ns.MARKS_DEFAULT,
		"controller_style", ns.toolkit.IsGamepadUI() and true or false
end

-- Saved data is read here only, once the game has loaded it: the toolkit runs the migrations (one function per
-- schema step, in order) and fills the defaults.
EventUtil.ContinueOnAddOnLoaded(addonName, function()
	ns.db = ns.toolkit:LoadSaved(ns.module, addonName .. "DB",
		{ character = addonName .. "CharDB", schema = 1, migrations = {}, defaults = {} })
	-- Every page option is read here: the character's own set, or the account's.
	ns.options = ns.toolkit:CharacterSettings(ns.module, ns.db)
	ns.InitSettings()
	ns.toolkit:StartLog(ns.module, ns.db, {})
	ns.InitMarks()
end)
