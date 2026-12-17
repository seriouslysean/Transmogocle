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
local CIRCLE_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local STATES = { "have", "other_item", "learnable" }
local STATE_COLOR = {
	have = { 0.1, 0.8, 0.1 }, other_item = { 1, 0.82, 0 }, learnable = { 1, 0.25, 0.25 },
}
local DARK_STATE_COLOR = {
	have = { 0.05, 0.45, 0.05 }, other_item = { 0.6, 0.45, 0 }, learnable = { 0.6, 0.05, 0.05 },
}
local ITEM_SIZE = 37
local GAP = 5
local ICONS_PER_STATE = 5
local ZOOM = 2.5
local ROW = 37 * ZOOM + 12
local LEFT = 120

local function Glyph(parent, atlas, size, layer, sublevel)
	local glyph = parent:CreateTexture(nil, layer or "OVERLAY", nil, sublevel or 3)
	glyph:SetAtlas(atlas)
	glyph:SetSize(size, size)
	return glyph
end

-- A flat colour cut to a circle by Blizzard's round mask, so no borrowed bevel or ring art.
local function Disc(parent, size, color, alpha, sublevel)
	local disc = parent:CreateTexture(nil, "OVERLAY", nil, sublevel)
	disc:SetColorTexture(color[1], color[2], color[3], alpha or 1)
	disc:SetSize(size, size)
	local mask = parent:CreateMaskTexture()
	mask:SetTexture(CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(disc)
	disc:AddMaskTexture(mask)
	return disc
end

local function CheckFor(state)
	return state == "learnable" and X or CHECK
end

local DESIGNS = {
	{ label = "1 current\nglyph 20", draw = function(f, icon, state)
		local g = Glyph(f, CheckFor(state), 20)
		g:SetPoint("TOPRIGHT", icon, "TOPRIGHT", -1, 0)
		if state == "other_item" then g:SetAlpha(0.5) end
	end },
	{ label = "2 rimmed disc\nrim 18 disc 15\nglyph 12", draw = function(f, icon, state)
		local rim = Disc(f, 18, STATE_COLOR[state], 1, 1)
		rim:SetPoint("CENTER", icon, "TOPRIGHT", -6, -6)
		Disc(f, 15, { 0, 0, 0 }, 0.9, 2):SetPoint("CENTER", rim)
		local g = Glyph(f, CheckFor(state), 12)
		g:SetPoint("CENTER", rim)
		if state == "other_item" then
			g:SetDesaturated(true)
			g:SetVertexColor(1, 0.82, 0)
		end
	end },
	{ label = "3 colour disc\ndisc 15 edge 17\npale glyph 11", draw = function(f, icon, state)
		local edge = Disc(f, 17, { 0, 0, 0 }, 1, 1)
		edge:SetPoint("CENTER", icon, "TOPRIGHT", -6, -6)
		Disc(f, 15, DARK_STATE_COLOR[state], 1, 2):SetPoint("CENTER", edge)
		local g = Glyph(f, CheckFor(state), 11)
		g:SetPoint("CENTER", edge)
		g:SetDesaturated(true)
		g:SetVertexColor(1, 1, 0.92)
	end },
	{ label = "4 outlined glyph\nglyph 14, no disc\ngold check", draw = function(f, icon, state)
		local atlas = state == "other_item" and YELLOW_CHECK or CheckFor(state)
		for _, offset in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
			local shadow = Glyph(f, atlas, 14, "OVERLAY", 1)
			shadow:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 2 + offset[1], 2 + offset[2])
			shadow:SetVertexColor(0, 0, 0)
		end
		Glyph(f, atlas, 14):SetPoint("TOPRIGHT", icon, "TOPRIGHT", 2, 2)
	end },
	{ label = "5 dark disc\ndisc 14 glyph 12\ngold check", draw = function(f, icon, state)
		local disc = Disc(f, 14, { 0.04, 0.035, 0.03 }, 0.96, 1)
		disc:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 1, 1)
		Glyph(f, state == "other_item" and YELLOW_CHECK or CheckFor(state), 12):SetPoint("CENTER", disc)
	end },
	{ label = "6 dark disc\nivory for other\ndisc 15 glyph 12", draw = function(f, icon, state)
		local ivory = state == "other_item"
		local disc = Disc(f, 15, ivory and { 0.9, 0.84, 0.69 } or { 0.04, 0.035, 0.03 }, ivory and 1 or 0.96, 1)
		disc:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 2, 2)
		local g = Glyph(f, CheckFor(state), 12)
		g:SetPoint("CENTER", disc)
		if ivory then
			g:SetDesaturated(true)
			g:SetVertexColor(0, 0, 0)
		end
	end },
}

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
		for column, state in ipairs(STATES) do
			for index, item in ipairs(icons) do
				local x = LEFT + (column - 1) * stateWidth + (index - 1) * (ITEM_SIZE + GAP)
				design.draw(gallery, Item(gallery, x, y - 30, item), state)
			end
			local zoom = CreateFrame("Frame", nil, gallery)
			zoom:SetScale(ZOOM)
			zoom:SetSize(ITEM_SIZE + 8, ITEM_SIZE + 8)
			zoom:SetPoint("TOPLEFT", (LEFT + #STATES * stateWidth + (column - 1) * (ITEM_SIZE + 8) * ZOOM) / ZOOM, y / ZOOM)
			design.draw(zoom, Item(zoom, 4, -4, icons[1] or { icon = 134400 }), state)
		end
	end
	ns.toolkit:Trace(ns.module, "gallery shown", "designs", #DESIGNS, "icons", #icons,
		"yellow_check", C_Texture.GetAtlasInfo(YELLOW_CHECK) ~= nil)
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
