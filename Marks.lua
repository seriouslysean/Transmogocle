-- Marks on bag, bank, merchant, quest reward, loot, roll, mail and auction house items and on product icons and recipe rows in the professions window.
-- In the item's top-right corner, the wardrobe icon for a look to learn, the eye for a look known from another item
-- and the tick for an owned look, as "Mark Appearances" picks (docs/design.md, "Marks").
local _, ns = ...

local ATLAS = {
	[ns.STATE.HAVE] = "transmog-icon-tick-small",
	[ns.STATE.OTHER_ITEM] = "transmog-icon-hidden-small",
	[ns.STATE.LEARNABLE] = "lootroll-icon-transmog",
}
-- The "Mark Appearances" stops in order. Each marks its own state and every state before it.
ns.MARK_STOPS = { "uncollected", "other", "all" }
ns.MARKS_DEFAULT = ns.MARK_STOPS[1]
local SHOWN_FROM = { [ns.STATE.LEARNABLE] = 1, [ns.STATE.OTHER_ITEM] = 2, [ns.STATE.HAVE] = 3 }
local STOP = tInvert(ns.MARK_STOPS)
local MARK_SIZE = 14
-- Height over width. The eye is 23 x 19 on Forever (C_Texture.GetAtlasInfo), so it keeps that shape in the corner.
local ASPECT = { [ns.STATE.OTHER_ITEM] = 19 / 23 }
-- An auction row's icon is 14 px (Shared/Blizzard_AuctionHouseTableBuilder.xml, AuctionHouseTableCellItemDisplayTemplate),
-- so its mark is smaller, picked on the Mac (docs/design.md, "Hooks found so far").
local SMALL_MARK_SIZE = 9
local SMALL_OVERHANG = 1
-- Hangs over the button's corner, as Blizzard's check on an item icon does.
local OVERHANG = 2
-- Four black copies one unit off each diagonal make the outline.
local OUTLINE = { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }
-- Per Blizzard item button, kept here and never as a field on their frame.
local marks = setmetatable({}, { __mode = "k" })

-- Every bag frame, read from the frames themselves, which Blizzard makes at load from XML. Blizzard's
-- enumerator builds its list lazily, and a list our code built would be read by Blizzard's own bag code
-- (Mainline/ContainerFrame.lua, ContainerFrameUtil_EnumerateContainerFrames).
local bagFrames = { ContainerFrameCombinedBags }
for _, frame in ipairs(ContainerFrameContainer.ContainerFrames) do
	table.insert(bagFrames, frame)
end

-- Enable Transmogocle off: every pass stops before reading an item. RefreshAll hid the marks when it changed.
local function Off()
	return ns.options.enabled == false
end

-- Only this file shows or hides a mark, so mark.on is always what the player sees.
local function Hide(itemButton)
	local mark = marks[itemButton]
	if mark and mark.on then
		mark.on = false
		mark:Hide()
	end
end

-- Textures the item button draws itself, Blizzard's form for an item overlay
-- (Blizzard_ItemButton, IconOverlay). They hide, clip, fade and layer with it. Smart navigation hooks CreateFrame only
-- (SmartNavigation.lua).
local MarkMixin = {}
MarkMixin.__index = MarkMixin

function MarkMixin:Show()
	self.Icon:Show()
	for _, shadow in ipairs(self.Outline) do
		shadow:Show()
	end
end

function MarkMixin:Hide()
	self.Icon:Hide()
	for _, shadow in ipairs(self.Outline) do
		shadow:Hide()
	end
end

-- MarkButton sizes and places a mark on its first state.
local function MarkOf(itemButton)
	local mark = marks[itemButton]
	if not mark then
		mark = setmetatable({ Outline = {} }, MarkMixin)
		mark.Icon = itemButton:CreateTexture(nil, "OVERLAY", nil, 7)
		-- Tied to two corners, so each copy takes the icon's size.
		for index, shift in ipairs(OUTLINE) do
			local shadow = itemButton:CreateTexture(nil, "OVERLAY", nil, 6)
			shadow:SetPoint("TOPLEFT", mark.Icon, "TOPLEFT", shift[1], shift[2])
			shadow:SetPoint("BOTTOMRIGHT", mark.Icon, "BOTTOMRIGHT", shift[1], shift[2])
			shadow:SetVertexColor(0, 0, 0)
			mark.Outline[index] = shadow
		end
		marks[itemButton] = mark
	end
	return mark
end

-- An item whose data the game has not loaded yet, so item data arriving is worth a redraw.
local waitingForData = false

-- What each window held, for a line in a beta's log that says why an item has no mark. A burst of draws makes one line a
-- window, each item counted once. A release counts nothing.
local LOG_DELAY = 3
local seen, lastCounts = {}, {}
local Count

if ns.module.log.BETA then
	local LogSeen = ns.toolkit:Coalesce(ns.module, function()
		for window, results in pairs(seen) do
			local total, of = 0, {}
			for _, result in pairs(results) do
				total = total + 1
				of[result] = (of[result] or 0) + 1
			end
			local STATE = ns.STATE
			local learnable, other, have = of[STATE.LEARNABLE] or 0, of[STATE.OTHER_ITEM] or 0, of[STATE.HAVE] or 0
			local off, none, loading = of.off or 0, of.none or 0, of.loading or 0
			-- Blizzard redraws a window again and again, so counts that match its last line are not written.
			local counts = table.concat({ total, learnable, other, have, off, none, loading }, " ")
			if lastCounts[window] ~= counts then
				lastCounts[window] = counts
				ns.module.log.beta("marks drawn", "window", window, "total", total, "uncollected", learnable, "shared", other,
					"collected", have, "setting_hides", off, "no_mark", none, "loading", loading)
			end
		end
		wipe(seen)
	end, LOG_DELAY, "marks log")

	function Count(window, item, state, shown)
		-- One window can give an item's ID and its link, and the latest draw counts. A currency's link has no item ID.
		local itemID = type(item) == "string" and tonumber(item:match("|Hitem:(%d+)")) or item
		seen[window] = seen[window] or {}
		seen[window][itemID] = shown and state or state and "off" or state == nil and "loading" or "none"
		LogSeen()
	end
end

-- window names the window in the log. item is a link or an item ID, which read the same look. corner is the region the
-- mark sits on, when not the button.
-- small marks a list row's 14 px icon, and rowLeft places a mark in a row, that far from its left.
local function MarkButton(window, itemButton, item, corner, small, rowLeft)
	local state = ns.StateFor(item)
	if state == nil then
		waitingForData = true
	end
	-- A choice saves its value only once changed, and a saved value no stop has reads as the default.
	local shown = state and SHOWN_FROM[state] <= (STOP[ns.options.marks] or STOP[ns.MARKS_DEFAULT])
	if Count and item then Count(window, item, state, shown) end
	if not shown then
		Hide(itemButton)
		return
	end
	local mark = MarkOf(itemButton)
	-- A redraw mostly finds the same state, so the five atlas sets run only on a change.
	if mark.state ~= state then
		mark.state = state
		mark.Icon:SetAtlas(ATLAS[state])
		for _, shadow in ipairs(mark.Outline) do
			shadow:SetAtlas(ATLAS[state])
		end
		local size, overhang = small and SMALL_MARK_SIZE or MARK_SIZE, small and SMALL_OVERHANG or OVERHANG
		local height = size * (ASPECT[state] or 1)
		mark.Icon:SetSize(size, height)
		if rowLeft then
			mark.Icon:SetPoint("LEFT", itemButton, "LEFT", rowLeft, 0)
		else
			mark.Icon:SetPoint("TOPRIGHT", corner or itemButton, "TOPRIGHT", overhang, overhang - (size - height) / 2)
		end
	end
	if not mark.on then
		mark.on = true
		mark:Show()
	end
end

local function MarkFrame(frame)
	if Off() then return end
	for _, itemButton in frame:EnumerateValidItems() do
		MarkButton("bags", itemButton, C_Container.GetContainerItemID(itemButton:GetBagID(), itemButton:GetID()))
	end
end
MarkFrame = ns.toolkit:Timed(ns.module, "bag marks", MarkFrame)

-- Bank buttons come from a pool. A page draw refreshes each one as it sets it up, and a changed slot refreshes its own
-- (Mainline/BankFrameTemplates.lua, BankPanelItemButtonMixin:Init and Refresh).
local function MarkBankButton(itemButton)
	if Off() then return end
	MarkButton("bank", itemButton, C_Container.GetContainerItemID(itemButton:GetBankTabID(), itemButton:GetContainerSlotID()))
end

-- The merchant's buttons are fixed and named, and one draw fills a whole page (Mainline/MerchantFrame.lua).
-- Read on the first draw, from Blizzard's page sizes.
local merchantButtons = {}

-- Blizzard redraws the merchant on every bag change, open or not (MerchantFrame.lua, MerchantFrame_OnEvent).
local function MarkMerchantPage()
	if Off() or not MerchantFrame:IsVisible() then return end
	if not merchantButtons[1] then
		for i = 1, math.max(MERCHANT_ITEMS_PER_PAGE, BUYBACK_ITEMS_PER_PAGE) do
			merchantButtons[i] = _G["MerchantItem" .. i .. "ItemButton"]
		end
	end
	local buyback, sold = MerchantFrame.selectedTab ~= 1, GetNumBuybackItems()
	for i, itemButton in ipairs(merchantButtons) do
		local item
		if buyback then
			item = i <= sold and C_MerchantFrame.GetBuybackItemID(i) or nil
		elseif i <= MERCHANT_ITEMS_PER_PAGE then
			-- A link, as a vendor can sell a currency, whose ID could pass for an item's.
			item = GetMerchantItemLink((MerchantFrame.page - 1) * MERCHANT_ITEMS_PER_PAGE + i)
		end
		MarkButton("vendor", itemButton, item)
	end
	-- The newest sale, shown beside the merchant's own page.
	MarkButton("vendor", MerchantBuyBackItemItemButton, not buyback and sold > 0 and C_MerchantFrame.GetBuybackItemID(sold) or nil)
end
MarkMerchantPage = ns.toolkit:Timed(ns.module, "merchant marks", MarkMerchantPage)

-- Every quest panel draws its rewards through QuestInfo_Display, and an item's data arriving redraws them through
-- QuestInfo_ShowRewards (Mainline/QuestFrame.lua). A link is read as Blizzard's own click does (QuestInfoRewardItemMixin:OnClick).
local function MarkQuestRewards()
	if Off() then return end
	local rewardsFrame = QuestInfoFrame.rewardsFrame
	if not rewardsFrame:IsVisible() then
		return
	end
	for _, itemButton in ipairs(rewardsFrame.RewardButtons) do
		local link
		if itemButton.objectType == "item" and itemButton:IsShown() then
			if QuestInfoFrame.questLog then
				link = GetQuestLogItemLink(itemButton.type, itemButton:GetID())
			else
				link = GetQuestItemLink(itemButton.type, itemButton:GetID())
			end
		end
		-- A reward button is its icon and its name plate side by side (Mainline/QuestInfo.xml, LargeItemButtonTemplate).
		MarkButton("quest", itemButton, link, itemButton.Icon)
	end
end
MarkQuestRewards = ns.toolkit:Timed(ns.module, "quest marks", MarkQuestRewards)

-- The loot window's rows come and go from a scroll box (Mainline/LootFrame.lua).

local function MarkLootRow(row)
	local itemButton = row.Item
	if itemButton then
		local slot = row:GetSlotIndex()
		local link = GetLootSlotType(slot) == Enum.LootSlotType.Item and GetLootSlotLink(slot) or nil
		MarkButton("loot", itemButton, link)
	end
end

-- Blizzard fills the scroll box as the window opens, before it shows it, and the box hands out rows as they scroll into
-- view. A changed slot redraws its row alone (LootFrameMixin:OnEvent).
local function MarkLootWindow()
	if Off() then return end
	LootFrame.ScrollBox:ForEachFrame(MarkLootRow)
end
MarkLootWindow = ns.toolkit:Timed(ns.module, "loot marks", MarkLootWindow)

-- A roll's item, on the mouse roll frames and the gamepad Loot Rolls rows alike. Both draw it from
-- GroupLootFrame_SetupItemDisplay (Mainline/GroupLootFrame.lua), which a row without a roll leaves early.
-- The mouse frames call it from their OnShow, so they are visible when marked.
local function MarkRoll(frame)
	if Off() then return end
	MarkButton("rolls", frame.IconFrame, frame.rollID and GetLootRollItemLink(frame.rollID))
end

-- Mainline/GroupLootFrame.lua, NUM_GROUP_LOOT_FRAMES.
local MOUSE_ROLL_FRAMES = { GroupLootFrame1, GroupLootFrame2, GroupLootFrame3, GroupLootFrame4 }

-- Every roll shown, on both surfaces. The gamepad list's rows are set up as they enter the list, which may be while its
-- window is closed, so it is marked again when it opens.
local function MarkRolls()
	if Off() then return end
	for _, frame in ipairs(MOUSE_ROLL_FRAMES) do
		if frame:IsShown() then
			MarkRoll(frame)
		end
	end
	if GamepadGroupLootRollFrame:IsShown() then
		GamepadGroupLootRollFrame.ScrollBox:ForEachFrame(MarkRoll)
	end
end
MarkRolls = ns.toolkit:Timed(ns.module, "roll marks", MarkRolls)

-- The mail frames' buttons are fixed and named (Blizzard_MailFrame/MailFrame.xml). An inbox row shows its first item's icon.
-- GetInboxHeaderInfo's firstItemLink (Blizzard_MailFrame/MailFrame.lua, InboxMixin:Update).
local FIRST_ITEM_LINK = 15
local inboxButtons = {}

local function MarkInbox()
	if Off() then return end
	if not inboxButtons[1] then
		for i = 1, INBOXITEMS_TO_DISPLAY do
			inboxButtons[i] = _G["MailItem" .. i .. "Button"]
		end
	end
	local letters = GetInboxNumItems()
	for i, itemButton in ipairs(inboxButtons) do
		local index = (InboxFrame.pageNum - 1) * INBOXITEMS_TO_DISPLAY + i
		MarkButton("inbox", itemButton, index <= letters and select(FIRST_ITEM_LINK, GetInboxHeaderInfo(index)) or nil)
	end
end
MarkInbox = ns.toolkit:Timed(ns.module, "inbox marks", MarkInbox)

local function MarkLetter()
	if Off() or not OpenMailFrame:IsValidMailID() then return end
	for i, itemButton in ipairs(OpenMailFrame.OpenMailAttachments) do
		-- A link, as an attachment can be a currency, whose ID could pass for an item's.
		MarkButton("letter", itemButton, GetInboxItemLink(InboxFrame.openMailID, i))
	end
end
MarkLetter = ns.toolkit:Timed(ns.module, "letter marks", MarkLetter)

local function MarkSendTab()
	if Off() then return end
	-- The frame has more buttons than send slots (Blizzard_MailFrame/MailFrame.lua, ATTACHMENTS_MAX_SEND).
	for i = 1, ATTACHMENTS_MAX_SEND do
		-- The client lists no link call for a send slot, and the item's ID reads the same look.
		MarkButton("send_mail", SendMailFrame.SendMailAttachments[i], (select(2, GetSendMailItem(i))))
	end
end
MarkSendTab = ns.toolkit:Timed(ns.module, "send marks", MarkSendTab)

-- The auction house loads on demand (Blizzard_AuctionHouseUI.toc). Its lists are scroll boxes of table rows, and each
-- row's item name cell draws a 14 px icon, which gets a small mark.
local auctionLists, auctionDisplays = {}, {}

local function MarkAuctionRow(row)
	local data = row.rowData
	local item = data and data.itemKey.itemID
	for _, cell in ipairs(row.cells) do
		-- The item name cell is the one with Blizzard's name truncation (AuctionHouseTableCellItemDisplayMixin).
		if cell.HandleItemNameTruncation then
			MarkButton("auctions", cell, item, cell.Icon, true)
		end
	end
end

local function MarkAuctionList(list)
	if Off() then return end
	list.ScrollBox:ForEachFrame(MarkAuctionRow)
end
MarkAuctionList = ns.toolkit:Timed(ns.module, "auction marks", MarkAuctionList)

-- The large item buttons: the item to buy, the item to sell, and the selected own auction.
local function MarkAuctionDisplay(display)
	if Off() then return end
	MarkButton("auctions", display.ItemButton, display:GetItemLink())
end

local function MarkAuctionHouse()
	for _, list in ipairs(auctionLists) do
		if list:IsVisible() then
			MarkAuctionList(list)
		end
	end
	for _, display in ipairs(auctionDisplays) do
		MarkAuctionDisplay(display)
	end
end

local function InitAuctionHouse()
	local frame = AuctionHouseFrame
	-- The lists with an item name cell (Shared/Blizzard_AuctionHouseTableBuilder.lua). An item's own auctions have none.
	auctionLists = { frame.BrowseResultsFrame.ItemList, frame.AuctionsFrame.AllAuctionsList, frame.AuctionsFrame.BidsList }
	auctionDisplays = { frame.ItemBuyFrame.ItemDisplay, frame.ItemSellFrame.ItemDisplay, frame.AuctionsFrame.ItemDisplay }
	-- Each draw gives the scroll box a new data provider, and the box tells of its rows after it sets them up, then too
	-- and as they scroll into view (Shared/Blizzard_AuctionHouseItemList.lua, RefreshScrollFrame;
	-- Blizzard_SharedXML/Shared/Scroll/ScrollBox.lua, Update).
	for _, list in ipairs(auctionLists) do
		list.ScrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnDataRangeChanged, function()
			MarkAuctionList(list)
		end, ns)
	end
	-- Every item a display shows, including one whose data arrives later, goes through SetItemInternal
	-- (Shared/Blizzard_AuctionHouseSharedTemplates.lua, AuctionHouseItemDisplayMixin).
	for _, display in ipairs(auctionDisplays) do
		hooksecurefunc(display, "SetItemInternal", MarkAuctionDisplay)
	end
end

-- Recipes and crafter orders share one product icon setup (Blizzard_Professions.lua).
local outputItems = setmetatable({}, { __mode = "k" })

local function MarkOutputIcon(outputIcon, _, _, _, itemIDOrLink)
	-- Kept while the module is off too, for the redraw when it is turned on.
	outputItems[outputIcon] = itemIDOrLink or false
	if Off() then return end
	MarkButton("recipe", outputIcon, itemIDOrLink)
end

-- Recipe ID to the item it makes, which never changes. One that gives none is asked again, in case its data had not loaded.
local recipeItems = {}
local recipeScrollBox

-- A recipe row's mark sits left of the skill arrow. A marked row's arrow and name move right to make room.
local ROW_MARK_LEFT = 3
local MARK_ROOM = 17
-- Where Blizzard puts the arrow's slot, which its name is anchored to (Blizzard_ProfessionsRecipeList.xml, SkillUps).
local ARROW_LEFT = -9
-- What Blizzard's own width leaves free past the name (Blizzard_ProfessionsRecipeList.lua, ProfessionsRecipeListRecipeMixin:Init).
local ROW_PADDING = 10

-- Rows whose arrow and name are moved, each with the function that moves it.
local movedNames = setmetatable({}, { __mode = "k" })

-- Moves the arrow and the name in Blizzard's list and fits the name before the row's end. Blizzard's width is meant to
-- leave room for the craft count and leaves none, as hasCount is not set where it is read (same Init). Blizzard's tooltip
-- shows a cut name in full.
local function MoveName(row, room)
	local label, count, lock = row.Label, row.Count, row.LockedIcon
	-- Blizzard lifts an Optimal arrow one pixel, so its height is kept.
	local _, _, _, _, lift = row.SkillUps:GetPoint(1)
	row.SkillUps:SetPoint("LEFT", row, "LEFT", ARROW_LEFT + room, lift)
	local taken = row.SkillUps:GetWidth() + (lock:IsShown() and lock:GetWidth() or 0)
	if room == 0 then
		taken = taken + ROW_PADDING
	else
		taken = taken + room + (count:IsShown() and count:GetStringWidth() or 0)
	end
	label:SetWidth(row:GetWidth())
	label:SetWidth(math.min(row:GetWidth() - taken, label:GetStringWidth()))
	if room > 0 and ns.ProbeRecipeName then ns.ProbeRecipeName(row) end
end

-- move takes the row and the room its name leaves, 0 for none.
local function MarkRow(window, row, item, move)
	MarkButton(window, row, item, nil, false, ROW_MARK_LEFT)
	local mark = marks[row]
	if mark and mark.on then
		movedNames[row] = move
		move(row, MARK_ROOM)
	elseif movedNames[row] then
		movedNames[row] = nil
		move(row, 0)
	end
end

local function MarkRecipeRow(row, node)
	if Off() then return end
	local recipeInfo = node:GetData().recipeInfo
	if not recipeInfo then return end
	-- The list and the form show the highest learned rank (Blizzard_ProfessionsCrafting.lua).
	local recipeID = (_G.Professions.GetHighestLearnedRecipe(recipeInfo) or recipeInfo).recipeID
	local item = recipeItems[recipeID]
	if not item then
		item = _G.C_TradeSkillUI.GetRecipeOutputItemData(recipeID).itemID
		recipeItems[recipeID] = item
	end
	MarkRow("recipe_list", row, item, MoveName)
end
MarkRecipeRow = ns.toolkit:Timed(ns.module, "recipe row marks", MarkRecipeRow)

local function MarkRecipeRows()
	if recipeScrollBox and recipeScrollBox:IsVisible() and not Off() then
		recipeScrollBox:ForEachFrame(MarkRecipeRow)
	end
end
MarkRecipeRows = ns.toolkit:Timed(ns.module, "recipe list marks", MarkRecipeRows)

-- Each row draws its new count on this event, so the names are fitted a frame later.
local RefitRecipeNames = ns.toolkit:Coalesce(ns.module, MarkRecipeRows, nil, "recipe counts")

-- Recipe Vacuum's list, when it is installed. It tells of each row it draws and the item the recipe makes, and its row's
-- LeaveRoom moves the arrow and the name. Neither addon needs the other: with no listener or no sender, nothing happens.
local PANEL_ROW_EVENT = "RecipeVacuum.RowShown"
local panelItems = setmetatable({}, { __mode = "k" })

local function MovePanelName(row, room)
	row:LeaveRoom(room)
end

local function MarkPanelRow(_, row, itemID)
	-- Kept while the module is off too, for the redraw when it is turned on.
	panelItems[row] = itemID or false
	if Off() then return end
	MarkRow("recipe_vacuum", row, itemID, MovePanelName)
end
MarkPanelRow = ns.toolkit:Timed(ns.module, "panel row marks", MarkPanelRow)

local function InitProfessions()
	local Professions = _G.Professions
	hooksecurefunc(Professions, "SetupOutputIconCommon", MarkOutputIcon)
	EventUtil.ContinueOnAddOnLoaded("Blizzard_Professions", function()
		recipeScrollBox = _G.ProfessionsFrame.CraftingPage.RecipeList.ScrollBox
		-- The factory calls Init on the button's copy of the mixin (Blizzard_ProfessionsRecipeList.lua).
		recipeScrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnInitializedFrame, function(_, row, node)
			MarkRecipeRow(row, node)
		end, ns)
		-- The page can fill the list before showing it (Blizzard_ProfessionsCrafting.lua).
		recipeScrollBox:HookScript("OnShow", MarkRecipeRows)
		EventRegistry:RegisterCallback("ProfessionsRecipeListMixin.Event.RefreshCraftableCount", function()
			RefitRecipeNames()
		end, ns)
		MarkRecipeRows()
	end)
end

-- Every item shown again. A closed window draws its marks as it opens.
local function RefreshAll()
	waitingForData = false
	if Off() then
		for itemButton in pairs(marks) do
			Hide(itemButton)
		end
		for row, move in pairs(movedNames) do
			move(row, 0)
		end
		wipe(movedNames)
		return
	end
	for _, frame in ipairs(bagFrames) do
		if frame:IsShown() then
			MarkFrame(frame)
		end
	end
	if BankPanel:IsVisible() then
		for itemButton in BankPanel:EnumerateValidItems() do
			MarkBankButton(itemButton)
		end
	end
	MarkMerchantPage()
	MarkQuestRewards()
	if LootFrame:IsVisible() then
		MarkLootWindow()
	end
	MarkRolls()
	if InboxFrame:IsVisible() then
		MarkInbox()
	end
	if OpenMailFrame:IsVisible() then
		MarkLetter()
	end
	if SendMailFrame:IsVisible() then
		MarkSendTab()
	end
	MarkAuctionHouse()
	for outputIcon, item in pairs(outputItems) do
		MarkButton("recipe", outputIcon, item)
	end
	MarkRecipeRows()
	-- A row its list has put away is hidden, and is announced again before it is shown.
	for row, item in pairs(panelItems) do
		if row:IsShown() then
			MarkRow("recipe_vacuum", row, item, MovePanelName)
		end
	end
end
ns.RefreshMarks = RefreshAll

-- A burst of collection or item-data events redraws once.
local Refresh = ns.toolkit:Coalesce(ns.module, RefreshAll, nil, "marks events")

local function CollectionChanged()
	ns.ForgetStates()
	Refresh()
end


function ns.InitMarks()
	-- Each frame copies its mixin's methods when it is made, so the hook goes on every frame (docs/game.md, "Bags").
	for _, frame in ipairs(bagFrames) do
		hooksecurefunc(frame, "UpdateItems", MarkFrame)
	end
	-- Forever's bank button calls this method through the global table on every refresh (Camelot/BankFrame.lua).
	hooksecurefunc(BankPanelItemButtonMixin, "Refresh", MarkBankButton)
	-- Each merchant draw, for a page turn, a tab change or a purchase (Mainline/MerchantFrame.lua).
	hooksecurefunc("MerchantFrame_UpdateMerchantInfo", MarkMerchantPage)
	hooksecurefunc("MerchantFrame_UpdateBuybackInfo", MarkMerchantPage)
	hooksecurefunc("GroupLootFrame_SetupItemDisplay", MarkRoll)
	GamepadGroupLootRollFrame:HookScript("OnShow", MarkRolls)
	hooksecurefunc("QuestInfo_Display", MarkQuestRewards)
	hooksecurefunc("QuestInfo_ShowRewards", MarkQuestRewards)
	-- The quest log draws its rewards before it shows them (Mainline/QuestMapFrame.lua, QuestMapFrame_ShowQuestDetails).
	for _, rewardsFrame in ipairs({ QuestInfoRewardsFrame, MapQuestInfoRewardsFrame }) do
		rewardsFrame:HookScript("OnShow", MarkQuestRewards)
	end
	LootFrame:HookScript("OnEvent", function(_, event)
		if event == "LOOT_SLOT_CHANGED" then
			MarkLootWindow()
		end
	end)
	LootFrame.ScrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnDataRangeChanged, MarkLootWindow, ns)
	-- Each inbox page, letter and send draw, including the redraws on MAIL_INBOX_UPDATE and MAIL_SEND_INFO_UPDATE
	-- (Blizzard_MailFrame/MailFrame.lua, MailMixin:OnEvent). The inbox alone shows without a draw, on a tab change
	-- (MailFrameTab_OnClick).
	hooksecurefunc(InboxFrame, "Update", MarkInbox)
	InboxFrame:HookScript("OnShow", MarkInbox)
	hooksecurefunc(OpenMailFrame, "Update", MarkLetter)
	hooksecurefunc("SendMailFrame_Update", MarkSendTab)
	EventUtil.ContinueOnAddOnLoaded("Blizzard_AuctionHouseUI", InitAuctionHouse)
	EventUtil.ContinueOnAddOnLoaded("Blizzard_ProfessionsTemplates", InitProfessions)
	EventRegistry:RegisterCallback(PANEL_ROW_EVENT, MarkPanelRow, ns)
	ns.toolkit:EventFrame(ns.module, {
		TRANSMOG_COLLECTION_SOURCE_ADDED = CollectionChanged,
		TRANSMOG_COLLECTION_SOURCE_REMOVED = CollectionChanged,
		-- Blizzard asks again after these when the data was not all there (CollectionsUtil.lua, GetPreferredSourceID).
		TRANSMOG_COLLECTION_ITEM_UPDATE = CollectionChanged,
		TRANSMOG_SOURCE_COLLECTABILITY_UPDATE = CollectionChanged,
		-- A failed load is not read again: reading asks for it once more, and it would fail in a loop.
		GET_ITEM_INFO_RECEIVED = function(_, success)
			if success and waitingForData then
				Refresh()
			end
		end,
	})
end
