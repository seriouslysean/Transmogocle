local _, ns = ...

--@debug@
-- The toolkit's working-build log. Each new item's appearance fields are traced, with blocked actions and
-- error lines from the game beside them. A tester build keeps only the lines in testerKeep.
-- question appearance read: which of the appearance fields decides whether this character can learn a look on Forever?
-- question gallery shown: which candidate circles exist on Forever, so the owner picks from what the game has?
ns.module.testerKeep = {}

function ns.module.state()
	return "enabled", ns.db.enabled and true or false, "controller_style", ns.toolkit.IsGamepadUI() and true or false
end

-- Started by Core.lua at login, after the options.
function ns.StartWorkingLog()
	ns.toolkit:StartLog(ns.module, ns.db, {})
end

-- Mark gallery: each candidate circle the game ships behind the same marks, one row per circle, on one item icon.
-- Shown beside the bags while they are open. Plain textures only, so the gamepad cursor never stops on it.
-- A circle entry is an atlas, or a file path with a tint.
local CIRCLES = {
	{ name = "none" },
	{ name = "Interface\\CharacterFrame\\TempPortraitAlphaMask", tint = { 0, 0, 0, 0.75 } },
	{ name = "bountiful-dark-circle" },
	{ name = "motion-sickness-darkening-circle-black" },
	{ name = "lemixartifact-node-circle-shadow" },
	{ name = "talents-node-circle-gray" },
	{ name = "Legacy-Tree-Frame-level-circle" },
	{ name = "TalentHeader-PointCircle-Silver" },
	{ name = "TalentHeader-PointCircle-Gold" },
	{ name = "character-create-icon-circle-frame" },
	{ name = "friendship-parts-circle" },
	{ name = "jailerstower-wayfinder-rewardcircle" },
	{ name = "lootroll-pendingdot" },
	{ name = "levelup-dot-gold" },
}
-- Have, have from another item (dimmed), don't have; then the ready check pair.
local MARKS = {
	{ name = "common-icon-checkmark" }, { name = "common-icon-checkmark", alpha = 0.5 }, { name = "common-icon-redx" },
	{ name = "UI-LFG-ReadyMark" }, { name = "UI-LFG-DeclineMark" },
}
local CIRCLE_SIZE = 17
local MARK_SIZE = 12
local ITEM_ICON = "Interface\\Icons\\INV_Chest_Chain"
local ITEM_SIZE = 37
local CELL = 42
local ROW = 41
local LEFT = 30

local gallery

local function Paint(texture, entry)
	if entry.name:find("\\") then
		texture:SetTexture(entry.name)
	else
		texture:SetAtlas(entry.name)
	end
	if entry.tint then
		texture:SetVertexColor(unpack(entry.tint))
	end
end

local function BuildGallery()
	gallery = CreateFrame("Frame", nil, UIParent, "TooltipBackdropTemplate")
	gallery:SetFrameStrata("HIGH")
	gallery:SetSize(LEFT + #MARKS * CELL + 230, 16 + #CIRCLES * ROW)
	gallery:SetPoint("CENTER", UIParent, "CENTER", -250, 0)
	local missing = {}
	for row, circle in ipairs(CIRCLES) do
		local y = -8 - (row - 1) * ROW
		local number = gallery:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		number:SetPoint("TOPLEFT", 8, y - 12)
		number:SetText(tostring(row))
		for column, entry in ipairs(MARKS) do
			local icon = gallery:CreateTexture(nil, "ARTWORK", nil, 0)
			icon:SetTexture(ITEM_ICON)
			icon:SetSize(ITEM_SIZE, ITEM_SIZE)
			icon:SetPoint("TOPLEFT", LEFT + (column - 1) * CELL, y)
			local mark = gallery:CreateTexture(nil, "OVERLAY", nil, 2)
			Paint(mark, entry)
			mark:SetSize(MARK_SIZE, MARK_SIZE)
			mark:SetPoint("CENTER", icon, "TOPRIGHT", -CIRCLE_SIZE / 2, -CIRCLE_SIZE / 2)
			mark:SetAlpha(entry.alpha or 1)
			if circle.name ~= "none" then
				local back = gallery:CreateTexture(nil, "OVERLAY", nil, 1)
				Paint(back, circle)
				back:SetSize(CIRCLE_SIZE, CIRCLE_SIZE)
				back:SetPoint("TOPRIGHT", icon, "TOPRIGHT")
				back:SetAlpha(entry.alpha or 1)
			end
		end
		local label = gallery:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		label:SetPoint("TOPLEFT", LEFT + #MARKS * CELL + 4, y - 12)
		label:SetText(circle.name:match("[^\\]+$"))
		if circle.name ~= "none" and not circle.name:find("\\") and not C_Texture.GetAtlasInfo(circle.name) then
			table.insert(missing, circle.name)
		end
	end
	ns.toolkit:Trace(ns.module, "gallery shown", "candidates", #CIRCLES, "missing", (table.concat(missing, ",")))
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
