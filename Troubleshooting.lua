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

-- Mark gallery: every candidate check and X the game ships, on one item icon at three sizes, shown beside the
-- bags while they are open. Plain textures only, so the gamepad cursor never stops on it.
local GALLERY = {
	{ check = "common-icon-checkmark", x = "common-icon-redx" },
	{ check = "UI-LFG-ReadyMark", x = "UI-LFG-DeclineMark" },
	{ check = "checkmark-minimal", x = "groupfinder-icon-redx" },
	{ check = "Interface\\Buttons\\UI-CheckBox-Check", x = "Interface\\Buttons\\UI-GroupLoot-Pass-Up", file = true },
	{ check = "worldquest-tracker-checkmark", x = "adventureguide-redx" },
	{ check = "housing-dashboard-small-checkmark", x = "auctionhouse-ui-filter-redx" },
	{ check = "TrackingCheckmark", x = "lootroll-toast-icon-pass-up" },
}
local SIZES = { 12, 14, 16 }
local ITEM_ICON = "Interface\\Icons\\INV_Chest_Chain"
local ITEM_SIZE = 37
local CELL = 44

local gallery

local function Cell(parent, column, row, path, size, isFile, alpha)
	local x, y = 40 + (column - 1) * CELL, -30 - (row - 1) * CELL
	local icon = parent:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(ITEM_ICON)
	icon:SetSize(ITEM_SIZE, ITEM_SIZE)
	icon:SetPoint("TOPLEFT", x, y)
	local mark = parent:CreateTexture(nil, "OVERLAY")
	if isFile then
		mark:SetTexture(path)
	else
		mark:SetAtlas(path)
	end
	mark:SetSize(size, size)
	mark:SetPoint("TOPRIGHT", icon, "TOPRIGHT", -1, 0)
	mark:SetAlpha(alpha or 1)
end

local function Label(parent, text, point, x, y)
	local label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint(point, x, y)
	label:SetText(text)
	return label
end

local function BuildGallery()
	gallery = CreateFrame("Frame", nil, UIParent, "TooltipBackdropTemplate")
	gallery:SetFrameStrata("HIGH")
	gallery:SetSize(40 + 7 * CELL + 10, 40 + #GALLERY * CELL + #GALLERY * 14 + 20)
	gallery:SetPoint("CENTER", UIParent, "CENTER", -260, 0)
	Label(gallery, "check 12 14 16, dim 14 | x 12 14 16", "TOPLEFT", 40, -10)
	local missing = {}
	for row, pair in ipairs(GALLERY) do
		Label(gallery, tostring(row), "TOPLEFT", 14, -30 - (row - 1) * CELL - 12)
		for column, size in ipairs(SIZES) do
			Cell(gallery, column, row, pair.check, size, pair.file)
		end
		Cell(gallery, 4, row, pair.check, 14, pair.file, 0.5)
		for column, size in ipairs(SIZES) do
			Cell(gallery, 4 + column, row, pair.x, size, pair.file)
		end
		for _, path in ipairs({ pair.check, pair.x }) do
			if not pair.file and not C_Texture.GetAtlasInfo(path) then
				table.insert(missing, path)
			end
		end
	end
	local legend = {}
	for row, pair in ipairs(GALLERY) do
		table.insert(legend, ("%d %s / %s"):format(row, pair.check:match("[^\\]+$"), pair.x:match("[^\\]+$")))
	end
	local text = Label(gallery, table.concat(legend, "\n"), "TOPLEFT", 14, -30 - #GALLERY * CELL - 6)
	text:SetJustifyH("LEFT")
	ns.toolkit:Trace(ns.module, "gallery shown", "candidates", #GALLERY, "missing", (table.concat(missing, ",")))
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
