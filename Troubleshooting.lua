local _, ns = ...

--@debug@
-- The toolkit's working-build log. Each new item's appearance fields are traced, with blocked actions and
-- error lines from the game beside them. A tester build keeps only the lines in testerKeep.
-- question appearance read: which of the appearance fields decides whether this character can learn a look on Forever?
-- question gallery shown: do the candidate badge designs draw on Forever, with real bag icons, so the owner can pick?
ns.module.testerKeep = {}

function ns.module.state()
	return "enabled", ns.db.enabled and true or false, "controller_style", ns.toolkit.IsGamepadUI() and true or false
end

-- Started by Core.lua at login, after the options.
function ns.StartWorkingLog()
	ns.toolkit:StartLog(ns.module, ns.db, {})
end

-- Mark gallery: candidate badge designs, one row each, on real icons from the player's bags at the bags' own scale,
-- for the three states. Each row ends with one icon per state at 2.5x, for shape only. Shown beside the bags while
-- they are open. Plain textures only, so the gamepad cursor never stops on it.
local CHECK, X = "common-icon-checkmark", "common-icon-redx"
local YELLOW_CHECK = "activities-icon-checkmark-small-yellow"
local STATES = { "have", "other_item", "learnable" }
local ITEM_SIZE = 37
local GAP = 5
local ICONS_PER_STATE = 5
local ZOOM = 2.5
local ROW = 37 * ZOOM + 12
local LEFT = 130

-- A glyph with a 1-unit black outline drawn from four shifted copies, as Blizzard's bag corner icons carry their
-- own edge. Full-colour icons draw without the outline.
local function Mark(parent, icon, atlas, size, corner, outline)
	local sign = corner == "TOPRIGHT" and 1 or -1
	local x, y = 2 * sign, 2 * sign
	if outline then
		for _, offset in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
			local shadow = parent:CreateTexture(nil, "OVERLAY", nil, 1)
			shadow:SetAtlas(atlas)
			shadow:SetSize(size, size)
			shadow:SetPoint(corner, icon, corner, x + offset[1], y + offset[2])
			shadow:SetVertexColor(0, 0, 0)
		end
	end
	local glyph = parent:CreateTexture(nil, "OVERLAY", nil, 3)
	glyph:SetAtlas(atlas)
	glyph:SetSize(size, size)
	glyph:SetPoint(corner, icon, corner, x, y)
end

-- Each set: the glyph per state (false leaves that state unmarked), the corner, and whether it takes an outline.
-- lootroll-icon-transmog is the wardrobe's own appearance icon (Blizzard_Wardrobe.xml:694);
-- lootroll-toast-icon-transmog-up is the group loot Transmog roll button (GroupLootFrame.xml:542).
local DESIGNS = {
	{ label = "1 row 4\ntop right", corner = "TOPRIGHT", glyphs = { CHECK, YELLOW_CHECK, X }, outline = true },
	{ label = "2 row 4\nbottom left", corner = "BOTTOMLEFT", glyphs = { CHECK, YELLOW_CHECK, X }, outline = true },
	{ label = "3 wardrobe icon\nfor learnable", corner = "BOTTOMLEFT",
		glyphs = { CHECK, YELLOW_CHECK, "lootroll-icon-transmog" }, outline = true },
	{ label = "4 transmog roll\nbutton for learnable", corner = "BOTTOMLEFT",
		glyphs = { CHECK, YELLOW_CHECK, "lootroll-toast-icon-transmog-up" } },
	{ label = "5 plus\nfor learnable", corner = "BOTTOMLEFT", glyphs = { CHECK, YELLOW_CHECK, "common-icon-plus" },
		outline = true },
	{ label = "6 star\nfor learnable", corner = "BOTTOMLEFT",
		glyphs = { CHECK, YELLOW_CHECK, "campcollection-icon-star" } },
	{ label = "7 only learnable\nwardrobe icon", corner = "BOTTOMLEFT",
		glyphs = { false, false, "lootroll-icon-transmog" }, outline = true },
	{ label = "8 only learnable\ntransmog roll button", corner = "BOTTOMLEFT",
		glyphs = { false, false, "lootroll-toast-icon-transmog-up" } },
}
local SIZE = 14

local function Draw(parent, icon, design, column)
	local atlas = design.glyphs[column]
	if atlas then
		Mark(parent, icon, atlas, SIZE, design.corner, design.outline and atlas ~= "lootroll-toast-icon-transmog-up")
	end
end

local gallery

-- Up to ICONS_PER_STATE different icons from the bags, with their quality.
local function BagIcons()
	local icons, seen = {}, {}
	for bag = 0, NUM_BAG_SLOTS do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.iconFileID and not seen[info.iconFileID] and #icons < ICONS_PER_STATE then
				seen[info.iconFileID] = true
				table.insert(icons, { icon = info.iconFileID, quality = info.quality })
			end
		end
	end
	return icons
end

-- The item as a bag button draws it: icon, then the white frame tinted by quality.
local function Item(parent, x, y, item)
	local icon = parent:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(item.icon)
	icon:SetSize(ITEM_SIZE, ITEM_SIZE)
	icon:SetPoint("TOPLEFT", x, y)
	local color = item.quality and ITEM_QUALITY_COLORS[item.quality]
	if color and item.quality >= 2 then
		local border = parent:CreateTexture(nil, "OVERLAY", nil, 0)
		border:SetTexture("Interface\\Common\\WhiteIconFrame")
		border:SetAllPoints(icon)
		border:SetVertexColor(color.r, color.g, color.b)
	end
	return icon
end

local function BuildGallery()
	local icons = BagIcons()
	local stateWidth = ICONS_PER_STATE * (ITEM_SIZE + GAP) + 10
	gallery = CreateFrame("Frame", nil, UIParent, "TooltipBackdropTemplate")
	gallery:SetFrameStrata("HIGH")
	gallery:SetScale(ContainerFrameCombinedBags:GetEffectiveScale() / UIParent:GetEffectiveScale())
	gallery:SetSize(LEFT + #STATES * stateWidth + #STATES * (ITEM_SIZE + 8) * ZOOM + 10, 40 + #DESIGNS * ROW)
	gallery:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, -110)
	for column, state in ipairs(STATES) do
		local head = gallery:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		head:SetPoint("TOPLEFT", LEFT + (column - 1) * stateWidth, -10)
		head:SetText(state)
	end
	for row, design in ipairs(DESIGNS) do
		local y = -32 - (row - 1) * ROW
		local label = gallery:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		label:SetPoint("TOPLEFT", 10, y - 30)
		label:SetJustifyH("LEFT")
		label:SetText(design.label)
		for column in ipairs(STATES) do
			for index, item in ipairs(icons) do
				local x = LEFT + (column - 1) * stateWidth + (index - 1) * (ITEM_SIZE + GAP)
				Draw(gallery, Item(gallery, x, y - 30, item), design, column)
			end
			local zoom = CreateFrame("Frame", nil, gallery)
			zoom:SetScale(ZOOM)
			zoom:SetSize(ITEM_SIZE + 8, ITEM_SIZE + 8)
			zoom:SetPoint("TOPLEFT", (LEFT + #STATES * stateWidth + (column - 1) * (ITEM_SIZE + 8) * ZOOM) / ZOOM, y / ZOOM)
			Draw(zoom, Item(zoom, 4, -4, icons[1] or { icon = 134400 }), design, column)
		end
	end
	local missing = {}
	for _, design in ipairs(DESIGNS) do
		for _, atlas in ipairs(design.glyphs) do
			if atlas and not C_Texture.GetAtlasInfo(atlas) then table.insert(missing, atlas) end
		end
	end
	ns.toolkit:Trace(ns.module, "gallery shown", "designs", #DESIGNS, "icons", #icons, "missing",
		(table.concat(missing, ",")))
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
