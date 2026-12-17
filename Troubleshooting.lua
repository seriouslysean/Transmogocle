local _, ns = ...

--@debug@
-- The toolkit's working-build log. Each new item's appearance fields are traced, with blocked actions and
-- error lines from the game beside them. A tester build keeps only the lines in testerKeep.
-- question appearance read: which of the appearance fields decides whether this character can learn a look on Forever?
-- question gallery shown: which candidate marks exist on Forever, so the owner picks from what the game has?
ns.module.testerKeep = {}

function ns.module.state()
	return "enabled", ns.db.enabled and true or false, "controller_style", ns.toolkit.IsGamepadUI() and true or false
end

-- Started by Core.lua at login, after the options.
function ns.StartWorkingLog()
	ns.toolkit:StartLog(ns.module, ns.db, {})
end

-- Mark gallery: every candidate mark the game ships, numbered, on one item icon at 14 px, and the collection
-- borders over the whole icon. Shown beside the bags while they are open. Plain textures only, so the gamepad
-- cursor never stops on it.
local GALLERY = {
	"common-icon-checkmark", "UI-LFG-ReadyMark", "checkmark-minimal", "Interface\\Buttons\\UI-CheckBox-Check",
	"worldquest-tracker-checkmark", "housing-dashboard-small-checkmark", "TrackingCheckmark",
	"groupfinder-icon-greencheckmark", "auctionhouse-icon-checkmark", "activities-icon-checkmark-small",
	"activities-icon-checkmark-small-yellow", "common-dropdown-icon-checkmark-yellow-classic",
	"common-dropdown-icon-checkmark-yellow-classic-2", "event-scheduler-green-checkmark", "Adventures-Checkmark",
	"CovenantSanctum-Renown-Checkmark-Large", "AlliedRace-UnlockingFrame-Checkmark", "islands-queue-progressbar-checkmark",
	"common-icon-redx", "UI-LFG-DeclineMark", "groupfinder-icon-redx", "adventureguide-redx",
	"auctionhouse-ui-filter-redx", "communities-icon-redx", "lootroll-toast-icon-pass-up",
	"Interface\\Buttons\\UI-GroupLoot-Pass-Up",
	"common-icon-plus", "Char-Stat-Plus", "UI-LFG-PendingMark", "bags-newitem", "friends-icon-eye",
	"Bonus-Objective-Star", "campcollection-icon-star", "FXAM-QuestBang",
}
-- Blizzard's wardrobe draws these around each item it shows (Blizzard_Collections).
local BORDERS = { "collections-itemborder-collected", "collections-itemborder-uncollected" }
local MARK_SIZE = 14
local COLUMNS = 9
local ITEM_ICON = "Interface\\Icons\\INV_Chest_Chain"
local ITEM_SIZE = 37
local CELL = 46

local gallery

local function IsFile(path)
	return path:find("\\") ~= nil
end

local function Item(parent, index)
	local column, row = (index - 1) % COLUMNS, math.floor((index - 1) / COLUMNS)
	local icon = parent:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(ITEM_ICON)
	icon:SetSize(ITEM_SIZE, ITEM_SIZE)
	icon:SetPoint("TOPLEFT", 12 + column * CELL, -12 - row * (CELL + 10))
	local number = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	number:SetPoint("TOP", icon, "BOTTOM", 0, -1)
	number:SetText(tostring(index))
	return icon
end

local function BuildGallery()
	gallery = CreateFrame("Frame", nil, UIParent, "TooltipBackdropTemplate")
	gallery:SetFrameStrata("HIGH")
	local count = #GALLERY + #BORDERS
	local rows = math.ceil(count / COLUMNS)
	gallery:SetSize(24 + COLUMNS * CELL, 24 + rows * (CELL + 10) + 14 * math.ceil(count / 3) + 8)
	gallery:SetPoint("CENTER", UIParent, "CENTER", -230, 0)
	local missing, legend = {}, {}
	for index, path in ipairs(GALLERY) do
		local mark = gallery:CreateTexture(nil, "OVERLAY")
		if IsFile(path) then
			mark:SetTexture(path)
		else
			mark:SetAtlas(path)
			if not C_Texture.GetAtlasInfo(path) then table.insert(missing, path) end
		end
		mark:SetSize(MARK_SIZE, MARK_SIZE)
		mark:SetPoint("TOPRIGHT", Item(gallery, index), "TOPRIGHT", -1, 0)
		table.insert(legend, index .. " " .. path:match("[^\\]+$"))
	end
	for offset, atlas in ipairs(BORDERS) do
		local index = #GALLERY + offset
		local border = gallery:CreateTexture(nil, "OVERLAY")
		border:SetAtlas(atlas)
		border:SetAllPoints(Item(gallery, index))
		if not C_Texture.GetAtlasInfo(atlas) then table.insert(missing, atlas) end
		table.insert(legend, index .. " " .. atlas)
	end
	for column = 1, 3 do
		local lines = {}
		for index = column, #legend, 3 do
			table.insert(lines, legend[index])
		end
		local text = gallery:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		text:SetPoint("TOPLEFT", 12 + (column - 1) * math.floor(COLUMNS * CELL / 3), -12 - rows * (CELL + 10))
		text:SetJustifyH("LEFT")
		text:SetText(table.concat(lines, "\n"))
	end
	ns.toolkit:Trace(ns.module, "gallery shown", "candidates", count, "missing", (table.concat(missing, ",")))
end

local galleryOwner = {}
EventRegistry:RegisterCallback("ContainerFrame.OpenBag", function()
	if not gallery then
		BuildGallery()
	end
	gallery:Show()
end, galleryOwner)
EventRegistry:RegisterCallback("ContainerFrame.CloseBag", function()
	if gallery and not IsAnyBagOpen() then
		gallery:Hide()
	end
end, galleryOwner)
--@end-debug@
