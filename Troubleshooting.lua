local _, ns = ...

--@debug@
-- The toolkit's working-build log. Each new item's appearance fields are traced, with blocked actions and
-- error lines from the game beside them. A tester build keeps only the lines in testerKeep.
-- question appearance read: which of the appearance fields decides whether this character can learn a look on Forever,
-- and which collection line does Blizzard's own tooltip show for each state?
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
local CHECK = "common-icon-checkmark"
local YELLOW_CHECK = "activities-icon-checkmark-small-yellow"
local STATES = { "have", "other_item", "learnable" }
local ITEM_SIZE = 37
local GAP = 5
local ICONS_PER_STATE = 5
local ZOOM = 2.5
local ROW = 37 * ZOOM + 12
local LEFT = 130

local MOG = "lootroll-icon-transmog"
local CIRCLE_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local SIZE = 14

-- A flat colour cut to a circle by Blizzard's round mask, so no borrowed bevel or ring art.
local function Disc(parent, size, color, alpha)
	local disc = parent:CreateTexture(nil, "OVERLAY", nil, 0)
	disc:SetColorTexture(color[1], color[2], color[3], alpha)
	disc:SetSize(size, size)
	local mask = parent:CreateMaskTexture()
	mask:SetTexture(CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(disc)
	disc:AddMaskTexture(mask)
	return disc
end

-- One state's mark at the top-right corner. spec: atlas, size, offset (overhang), outline, tint, desaturate,
-- disc (size, colour, alpha) behind it.
local function Mark(parent, icon, spec)
	local size, offset = spec.size or SIZE, spec.offset or 2
	local anchor = icon
	if spec.disc then
		anchor = Disc(parent, spec.disc[1], spec.disc[2], spec.disc[3])
		anchor:SetPoint("TOPRIGHT", icon, "TOPRIGHT", offset, offset)
	end
	local function Place(texture, dx, dy)
		if spec.disc then
			texture:SetPoint("CENTER", anchor, "CENTER", dx, dy)
		else
			texture:SetPoint("TOPRIGHT", icon, "TOPRIGHT", offset + dx, offset + dy)
		end
	end
	if spec.outline then
		for _, shift in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
			local shadow = parent:CreateTexture(nil, "OVERLAY", nil, 1)
			shadow:SetAtlas(spec.atlas)
			shadow:SetSize(size, size)
			shadow:SetVertexColor(0, 0, 0)
			Place(shadow, shift[1], shift[2])
		end
	end
	local glyph = parent:CreateTexture(nil, "OVERLAY", nil, 3)
	glyph:SetAtlas(spec.atlas)
	glyph:SetSize(size, size)
	glyph:SetDesaturated(spec.desaturate or false)
	if spec.tint then glyph:SetVertexColor(spec.tint[1], spec.tint[2], spec.tint[3]) end
	Place(glyph, 0, 0)
end

local HAVE = { atlas = CHECK, outline = true }
local OTHER = { atlas = YELLOW_CHECK, outline = true }
local DARK = { 0.04, 0.035, 0.03 }

-- Treatments of the wardrobe's appearance icon (Blizzard_Wardrobe.xml:694), all top right. Each row gives the
-- mark per state; false leaves that state unmarked.
local DESIGNS = {
	{ label = "1 mog 14\noutline", marks = { HAVE, OTHER, { atlas = MOG, outline = true } } },
	{ label = "2 mog 14\nno outline", marks = { HAVE, OTHER, { atlas = MOG } } },
	{ label = "3 mog 17\noverhang 4", marks = { HAVE, OTHER, { atlas = MOG, size = 17, offset = 4, outline = true } } },
	{ label = "4 mog 12 on\ndark disc 16", marks = { HAVE, OTHER, { atlas = MOG, size = 12, offset = 3,
		disc = { 16, DARK, 0.96 } } } },
	{ label = "5 mog 14 on\nsoft shadow 20", marks = { HAVE, OTHER, { atlas = MOG, offset = 3,
		disc = { 20, { 0, 0, 0 }, 0.55 } } } },
	{ label = "6 mog for all\ngreen, gold, colour", marks = {
		{ atlas = MOG, outline = true, desaturate = true, tint = { 0.3, 1, 0.3 } },
		{ atlas = MOG, outline = true, desaturate = true, tint = { 1, 0.82, 0 } },
		{ atlas = MOG, outline = true } } },
	{ label = "7 mog for all\ngrey, gold, colour", marks = {
		{ atlas = MOG, outline = true, desaturate = true, tint = { 0.6, 0.6, 0.6 } },
		{ atlas = MOG, outline = true, desaturate = true, tint = { 1, 0.82, 0 } },
		{ atlas = MOG, outline = true } } },
	{ label = "8 only learnable\nmog 17 overhang 4", marks = { false, false,
		{ atlas = MOG, size = 17, offset = 4, outline = true } } },
}

local function Draw(parent, icon, design, column)
	local spec = design.marks[column]
	if spec then
		Mark(parent, icon, spec)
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
	for _, atlas in ipairs({ CHECK, YELLOW_CHECK, MOG }) do
		if not C_Texture.GetAtlasInfo(atlas) then table.insert(missing, atlas) end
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
