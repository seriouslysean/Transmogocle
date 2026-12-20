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
-- A toplevel window raised as it opens draws over a mark in its own strata at any level: bags in MEDIUM
-- (Mainline/ContainerFrame.xml), and the loot window in HIGH (Mainline/LootFrame.xml), seen on the Mac with marks at a
-- higher level than the window. A mark draws one strata above its item's, from the client's strata order.
local STRATA_ABOVE = {
	BACKGROUND = "LOW", LOW = "MEDIUM", MEDIUM = "HIGH", HIGH = "DIALOG", DIALOG = "FULLSCREEN",
	FULLSCREEN = "FULLSCREEN_DIALOG", FULLSCREEN_DIALOG = "TOOLTIP", TOOLTIP = "TOOLTIP",
}
-- Above the item button's own textures, cooldown and count.
local OVERLAY_LEVELS = 5

-- Our own frames, anchored over Blizzard's item buttons, under the holder or a clip frame of our own. A frame made with a Blizzard parent sets off smart
-- navigation's refresh from addon code, which the game refuses (docs/design.md, "Frames").
local holder = CreateFrame("Frame", nil, UIParent)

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
	return ns.db.enabled == false
end

local function Hide(itemButton)
	local mark = marks[itemButton]
	if mark then
		mark:Hide()
	end
end

-- Hides the marks of buttons that are gone, or of every button once their window closes.
local function Sweep(buttons, open)
	for itemButton in pairs(buttons) do
		if not (open and itemButton:IsVisible()) then
			Hide(itemButton)
		end
	end
end

-- Textures the item button draws itself, Blizzard's form for an item overlay
-- (Blizzard_ItemButton, IconOverlay). Smart navigation hooks CreateFrame only (SmartNavigation.lua).
local ON_BUTTON = {}
local ButtonMark = {}
ButtonMark.__index = ButtonMark

function ButtonMark:Show()
	self.Icon:Show()
	for _, shadow in ipairs(self.Outline) do
		shadow:Show()
	end
end

function ButtonMark:Hide()
	self.Icon:Hide()
	for _, shadow in ipairs(self.Outline) do
		shadow:Hide()
	end
end

-- MarkButton sizes and places a mark on its first state.
local function NewButtonMark(itemButton)
	local mark = setmetatable({ onButton = true, Outline = {} }, ButtonMark)
	mark.Icon = itemButton:CreateTexture(nil, "OVERLAY", nil, 7)
	return mark, itemButton, 6
end

local function NewFrameMark(parent)
	local mark = CreateFrame("Frame", nil, parent or holder)
	mark.Outline = {}
	mark.Icon = mark:CreateTexture(nil, "OVERLAY", nil, 3)
	mark.Icon:SetAllPoints()
	return mark, mark, 1
end

local function Mark(itemButton, parent)
	local mark = marks[itemButton]
	if not mark then
		local drawer, outlineLevel
		if parent == ON_BUTTON then
			mark, drawer, outlineLevel = NewButtonMark(itemButton)
		else
			mark, drawer, outlineLevel = NewFrameMark(parent)
		end
		for index, shift in ipairs(OUTLINE) do
			local shadow = drawer:CreateTexture(nil, "OVERLAY", nil, outlineLevel)
			shadow:SetPoint("CENTER", mark.Icon, "CENTER", shift[1], shift[2])
			shadow:SetVertexColor(0, 0, 0)
			mark.Outline[index] = shadow
		end
		marks[itemButton] = mark
	end
	return mark
end

-- A shown item whose data the game has not loaded yet, so item data arriving is worth a redraw.
local waitingForData = false

-- The small mark fits a list row or its 14 px icon (docs/design.md, "Hooks found so far").
local function MarkButton(itemButton, link, parent, corner, small, rowPoint)
	local state = itemButton:IsVisible() and ns.StateFor(link)
	if state == nil then
		waitingForData = true
	end
	-- A choice saves its value only once changed, and a saved value no stop has reads as the default.
	if not state or SHOWN_FROM[state] > (STOP[ns.db.marks] or STOP[ns.MARKS_DEFAULT]) then
		Hide(itemButton)
		return state
	end
	local mark = Mark(itemButton, parent)
	if not mark.onButton then
		-- Blizzard scales bag frames down to fit the screen, and the mark's parent is not the bag.
		mark:SetScale(itemButton:GetEffectiveScale() / mark:GetParent():GetEffectiveScale())
		mark:SetFrameStrata(STRATA_ABOVE[itemButton:GetFrameStrata()])
		mark:SetFrameLevel(itemButton:GetFrameLevel() + OVERLAY_LEVELS)
	end
	-- A redraw mostly finds the same state, so the five atlas sets run only on a change.
	if mark.state ~= state then
		mark.state = state
		mark.Icon:SetAtlas(ATLAS[state])
		for _, shadow in ipairs(mark.Outline) do
			shadow:SetAtlas(ATLAS[state])
		end
		local size, overhang = small and SMALL_MARK_SIZE or MARK_SIZE, small and SMALL_OVERHANG or OVERHANG
		local height = size * (ASPECT[state] or 1)
		local drawn = mark.onButton and mark.Icon or mark
		drawn:SetSize(size, height)
		if not rowPoint then
			drawn:SetPoint("TOPRIGHT", corner or itemButton, "TOPRIGHT", overhang, overhang - (size - height) / 2)
		end
		for _, shadow in ipairs(mark.Outline) do
			shadow:SetSize(size, height)
		end
	end
	-- A pooled row can gain or lose its lock without changing the mark (Blizzard_ProfessionsRecipeList.lua).
	if rowPoint then
		mark.Icon:SetPoint("RIGHT", corner, rowPoint)
	end
	mark:Show()
	return state
end

local function MarkFrame(frame)
	if Off() then return end
	--@debug@
	local started = debugprofilestop()
	--@end-debug@
	for _, itemButton in frame:EnumerateValidItems() do
		MarkButton(itemButton, C_Container.GetContainerItemLink(itemButton:GetBagID(), itemButton:GetID()), ON_BUTTON)
	end
	--@debug@
	ns.toolkit:Time(ns.module, "bag marks", started)
	--@end-debug@
end

-- Bank buttons come from a pool and refresh one at a time (Mainline/BankFrameTemplates.lua, BankPanelItemButtonMixin).
local bankButtons = setmetatable({}, { __mode = "k" })

local function MarkBankButton(itemButton)
	if Off() then return end
	bankButtons[itemButton] = true
	MarkButton(itemButton, C_Container.GetContainerItemLink(itemButton:GetBankTabID(), itemButton:GetContainerSlotID()), ON_BUTTON)
end

-- A page is drawn by setting each button up before showing it, so the per-button hook sees it hidden
-- (BankFrameTemplates.lua, GenerateAndPlaceOnePageOfItemButtons). Mark the whole page once it is drawn, and clear
-- the marks of buttons the pool released on a tab change, a page change or a locked bank.
local function MarkBankPage()
	if Off() then return end
	--@debug@
	local started = debugprofilestop()
	--@end-debug@
	Sweep(bankButtons, true)
	for itemButton in BankPanel:EnumerateValidItems() do
		MarkBankButton(itemButton)
	end
	--@debug@
	ns.toolkit:Time(ns.module, "bank marks", started)
	--@end-debug@
end

-- The merchant's buttons are fixed and named, and one draw fills a whole page (Mainline/MerchantFrame.lua).
-- Read on the first draw, from Blizzard's page sizes.
local merchantButtons = {}

-- Blizzard redraws the merchant on every bag change, open or not (MerchantFrame.lua, MerchantFrame_OnEvent).
local function MarkMerchantPage()
	if Off() then return end
	if not merchantButtons[1] then
		for i = 1, math.max(MERCHANT_ITEMS_PER_PAGE, BUYBACK_ITEMS_PER_PAGE) do
			merchantButtons[i] = _G["MerchantItem" .. i .. "ItemButton"]
		end
	end
	if not MerchantFrame:IsVisible() then
		for _, itemButton in ipairs(merchantButtons) do
			Hide(itemButton)
		end
		Hide(MerchantBuyBackItemItemButton)
		return
	end
	--@debug@
	local started = debugprofilestop()
	--@end-debug@
	local buyback = MerchantFrame.selectedTab ~= 1
	for i, itemButton in ipairs(merchantButtons) do
		local link
		if buyback then
			link = GetBuybackItemLink(i)
		elseif i <= MERCHANT_ITEMS_PER_PAGE then
			link = GetMerchantItemLink((MerchantFrame.page - 1) * MERCHANT_ITEMS_PER_PAGE + i)
		end
		MarkButton(itemButton, link)
	end
	-- The newest sale, shown beside the merchant's own page.
	MarkButton(MerchantBuyBackItemItemButton, not buyback and GetBuybackItemLink(GetNumBuybackItems()) or nil)
	--@debug@
	ns.toolkit:Time(ns.module, "merchant marks", started)
	--@end-debug@
end

-- Quest rewards and auction rows sit in areas that clip them. Our own frame over that area clips their marks the same way.
local clips = setmetatable({}, { __mode = "k" })
local questButtons = setmetatable({}, { __mode = "k" })

local function ClipOf(frame)
	local clip = clips[frame]
	if not clip then
		clip = CreateFrame("Frame", nil, UIParent)
		clip:SetClipsChildren(true)
		-- Our own fade, as Blizzard's fade list is theirs to write (Blizzard_SharedXML/Shared/Frame/UIFrameFade.lua).
		clip.FadeIn = clip:CreateAnimationGroup()
		clip.FadeIn:SetToFinalAlpha(true)
		local alpha = clip.FadeIn:CreateAnimation("Alpha")
		alpha:SetFromAlpha(0)
		alpha:SetToAlpha(1)
		alpha:SetDuration(QUESTINFO_FADE_IN)
		clips[frame] = clip
	end
	return clip
end

-- The clip covers the nearest area above the frame that clips what it holds.
local function ClipFor(frame)
	local clip = ClipOf(frame)
	-- A frame can show before it is placed in a clipping area, as quest rewards do (Mainline/QuestInfo.lua, QuestInfo_Display).
	local area = frame:GetParent()
	while area and not (area:IsObjectType("ScrollFrame") or area:DoesClipChildren()) do
		area = area:GetParent()
	end
	if not area then
		return nil
	end
	clip:ClearAllPoints()
	clip:SetAllPoints(area)
	clip:SetFrameStrata(STRATA_ABOVE[frame:GetFrameStrata()])
	return clip
end

-- The quest giver's rewards wait unseen while the quest text writes itself, then fade in (Mainline/QuestFrame.lua,
-- QuestFrameDetailPanel_OnShow and QuestFrameRewardPanel_OnShow). Their marks follow.
local function HoldsRewards(parent)
	return QuestInfoRewardsFrame:GetParent() == parent
end

local function HideQuestMarks(parent)
	if HoldsRewards(parent) then
		ClipOf(QuestInfoRewardsFrame).FadeIn:Stop()
		ClipOf(QuestInfoRewardsFrame):SetAlpha(0)
	end
end

local function ShowQuestMarks(parent)
	if HoldsRewards(parent) then
		ClipOf(QuestInfoRewardsFrame).FadeIn:Stop()
		ClipOf(QuestInfoRewardsFrame):SetAlpha(1)
	end
end

local function FadeInQuestMarks(parent)
	if HoldsRewards(parent) then
		ClipOf(QuestInfoRewardsFrame).FadeIn:Restart()
	end
end

local function FadeInRewardPanelMarks()
	if QuestRewardScrollChildFrame:GetAlpha() == 0 then
		FadeInQuestMarks(QuestRewardScrollChildFrame)
	end
end

-- Every quest panel draws its rewards through QuestInfo_Display, and an item's data arriving redraws them through
-- QuestInfo_ShowRewards (Mainline/QuestFrame.lua). A link is read as Blizzard's own click does (QuestInfoRewardItemMixin:OnClick).
local function MarkQuestRewards()
	if Off() then return end
	Sweep(questButtons, true)
	local rewardsFrame = QuestInfoFrame.rewardsFrame
	if not rewardsFrame:IsVisible() then
		return
	end
	--@debug@
	local started = debugprofilestop()
	--@end-debug@
	local clip = ClipFor(rewardsFrame)
	if not clip then
		return
	end
	for _, itemButton in ipairs(rewardsFrame.RewardButtons) do
		questButtons[itemButton] = true
		local link
		if itemButton.objectType == "item" then
			if QuestInfoFrame.questLog then
				link = GetQuestLogItemLink(itemButton.type, itemButton:GetID())
			else
				link = GetQuestItemLink(itemButton.type, itemButton:GetID())
			end
		end
		-- A reward button is its icon and its name plate side by side (Mainline/QuestInfo.xml, LargeItemButtonTemplate).
		MarkButton(itemButton, link, clip, itemButton.Icon)
	end
	--@debug@
	ns.toolkit:Time(ns.module, "quest marks", started)
	--@end-debug@
end

-- The loot window's rows come and go from a scroll box (Mainline/LootFrame.lua).

local function MarkLootRow(row)
	local itemButton = row.Item
	if itemButton then
		local slot = row:GetSlotIndex()
		local link = GetLootSlotType(slot) == Enum.LootSlotType.Item and GetLootSlotLink(slot) or nil
		MarkButton(itemButton, link, ON_BUTTON)
	end
end

-- Blizzard opens and redraws the window from its own OnEvent (LootFrameMixin:OnEvent, LOOT_OPENED and slot events),
-- and its scroll box hands out rows as they scroll into view.
local function MarkLootWindow()
	if Off() then return end
	if not LootFrame:IsVisible() then
		return
	end
	--@debug@
	local started = debugprofilestop()
	--@end-debug@
	LootFrame.ScrollBox:ForEachFrame(MarkLootRow)
	--@debug@
	ns.toolkit:Time(ns.module, "loot marks", started)
	--@end-debug@
end

-- A roll's item, on the mouse roll frames and the gamepad Loot Rolls rows alike. Both draw it from
-- GroupLootFrame_SetupItemDisplay (Mainline/GroupLootFrame.lua), which a row without a roll leaves early.
-- The mouse frames call it from their OnShow, so they are visible when marked.
--@debug@
local rollItems = {}
--@end-debug@

local function MarkRoll(frame)
	if Off() then return end
	local link = frame.rollID and GetLootRollItemLink(frame.rollID)
	local state = MarkButton(frame.IconFrame, link, ON_BUTTON)
	--@debug@
	if link and frame.IconFrame:IsVisible() then
		table.insert(rollItems, tostring(C_Item.GetItemInfoInstant(link)) .. ":" .. tostring(state))
	end
	--@end-debug@
end

-- Mainline/GroupLootFrame.lua, NUM_GROUP_LOOT_FRAMES.
local MOUSE_ROLL_FRAMES = { GroupLootFrame1, GroupLootFrame2, GroupLootFrame3, GroupLootFrame4 }

-- Every roll shown, on both surfaces. Its trace also lists the rolls marked by the hook since the last pass. The gamepad list's rows are set up as they enter the list,
-- which may be while its window is closed, so it is marked again when it opens.
local function MarkRolls()
	if Off() then return end
	--@debug@
	local started = debugprofilestop()
	--@end-debug@
	for _, frame in ipairs(MOUSE_ROLL_FRAMES) do
		if frame:IsShown() then
			MarkRoll(frame)
		end
	end
	if GamepadGroupLootRollFrame:IsShown() then
		GamepadGroupLootRollFrame.ScrollBox:ForEachFrame(MarkRoll)
	end
	--@debug@
	ns.toolkit:Time(ns.module, "roll marks", started)
	if #rollItems > 0 then
		ns.toolkit:Trace(ns.module, "rolls", "items", (table.concat(rollItems, ",")))
		wipe(rollItems)
	end
	--@end-debug@
end

-- The mail frames' buttons are fixed and named (Mainline/MailFrame.xml). An inbox row shows its first item's icon.
-- GetInboxHeaderInfo's firstItemLink (Mainline/MailFrame.lua, InboxMixin:Update).
local FIRST_ITEM_LINK = 15
local inboxButtons, openMailButtons, sendMailButtons = {}, {}, {}

-- One pass over the inbox page, the open letter and the send tab: a few dozen buttons, read from cached states.
local function MarkMail()
	if Off() then return end
	if not inboxButtons[1] then
		for i = 1, INBOXITEMS_TO_DISPLAY do
			inboxButtons[i] = _G["MailItem" .. i .. "Button"]
		end
		for i = 1, ATTACHMENTS_MAX_RECEIVE do
			openMailButtons[i] = OpenMailFrame.OpenMailAttachments[i]
		end
		for i = 1, ATTACHMENTS_MAX_SEND do
			sendMailButtons[i] = SendMailFrame.SendMailAttachments[i]
		end
	end
	--@debug@
	local started = debugprofilestop()
	--@end-debug@
	local inbox, letters = InboxFrame:IsVisible(), GetInboxNumItems()
	for i, itemButton in ipairs(inboxButtons) do
		local index = (InboxFrame.pageNum - 1) * INBOXITEMS_TO_DISPLAY + i
		MarkButton(itemButton, inbox and index <= letters and select(FIRST_ITEM_LINK, GetInboxHeaderInfo(index)) or nil)
	end
	local letter = OpenMailFrame:IsVisible() and InboxFrame.openMailID
	for i, itemButton in ipairs(openMailButtons) do
		MarkButton(itemButton, letter and GetInboxItemLink(letter, i) or nil)
	end
	local sending = SendMailFrame:IsVisible()
	for i, itemButton in ipairs(sendMailButtons) do
		-- The client lists no link call for a send slot, and the item's ID reads the same look (Mainline/MailFrame.lua, GetSendMailItem).
		MarkButton(itemButton, sending and select(2, GetSendMailItem(i)) or nil)
	end
	--@debug@
	ns.toolkit:Time(ns.module, "mail marks", started)
	--@end-debug@
end

-- The auction house loads on demand (Blizzard_AuctionHouseUI.toc). Its lists are scroll boxes of table rows, and each
-- row's item name cell draws a 14 px icon, which gets a small mark.
local auctionLists, auctionDisplays = {}, {}
local auctionCells = setmetatable({}, { __mode = "k" })
-- Set for each list, so the row function is made once.
local auctionClip

-- Browse rows carry only an item key; the other lists' rows carry a link (C_AuctionHouse result infos).
local function MarkAuctionRow(row)
	local data = row.rowData
	local link = data and (data.itemLink or (data.itemKey and data.itemKey.itemID)) or nil
	for _, cell in ipairs(row.cells) do
		-- The item name cell is the one with Blizzard's name truncation (AuctionHouseTableCellItemDisplayMixin).
		if cell.HandleItemNameTruncation then
			auctionCells[cell] = true
			MarkButton(cell, link, auctionClip, cell.Icon, true)
		end
	end
end

local function MarkAuctionLists()
	if Off() then return end
	Sweep(auctionCells, true)
	--@debug@
	local started = debugprofilestop()
	--@end-debug@
	for _, list in ipairs(auctionLists) do
		if list:IsVisible() then
			auctionClip = ClipFor(list.ScrollBox.ScrollTarget)
			list.ScrollBox:ForEachFrame(MarkAuctionRow)
		end
	end
	--@debug@
	ns.toolkit:Time(ns.module, "auction marks", started)
	--@end-debug@
end

-- The large item buttons: the item to buy, the item to sell, and the selected own auction.
local function MarkAuctionDisplay(display)
	if Off() then return end
	MarkButton(display.ItemButton, display:IsVisible() and display:GetItemLink() or nil)
end

local function MarkAuctionHouse()
	MarkAuctionLists()
	for _, display in ipairs(auctionDisplays) do
		MarkAuctionDisplay(display)
	end
end

local function InitAuctionHouse()
	local frame = AuctionHouseFrame
	auctionLists = { frame.BrowseResultsFrame.ItemList, frame.ItemBuyFrame.ItemList, frame.AuctionsFrame.AllAuctionsList,
		frame.AuctionsFrame.BidsList, frame.AuctionsFrame.ItemList }
	auctionDisplays = { frame.ItemBuyFrame.ItemDisplay, frame.ItemSellFrame.ItemDisplay, frame.AuctionsFrame.ItemDisplay }
	-- A list draws through RefreshScrollFrame, and its scroll box tells of rows scrolled into view after it sets them up
	-- (Shared/Blizzard_AuctionHouseItemList.lua; Blizzard_SharedXML/Shared/Scroll/ScrollBox.lua).
	for _, list in ipairs(auctionLists) do
		hooksecurefunc(list, "RefreshScrollFrame", MarkAuctionLists)
		list.ScrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnDataRangeChanged, MarkAuctionLists, auctionCells)
		list:HookScript("OnHide", MarkAuctionLists)
	end
	-- Every item a display shows, including one whose data arrives later, goes through SetItemInternal
	-- (Shared/Blizzard_AuctionHouseSharedTemplates.lua, AuctionHouseItemDisplayMixin).
	for _, display in ipairs(auctionDisplays) do
		hooksecurefunc(display, "SetItemInternal", MarkAuctionDisplay)
		display:HookScript("OnShow", MarkAuctionDisplay)
		display:HookScript("OnHide", MarkAuctionDisplay)
	end
end

-- Recipes and crafter orders share one product icon setup (Blizzard_Professions.lua).
local outputLinks = setmetatable({}, { __mode = "k" })

local function MarkOutputIcon(outputIcon, _, _, _, itemIDOrLink)
	if Off() then return end
	local link = type(itemIDOrLink) == "number" and "item:" .. itemIDOrLink or itemIDOrLink
	outputLinks[outputIcon] = link
	MarkButton(outputIcon, link, ON_BUTTON)
end

local recipeLinks = setmetatable({}, { __mode = "k" })
local recipeScrollBox

local function MarkRecipeRow(row, node)
	if Off() then return end
	local recipeInfo = node:GetData().recipeInfo
	if not recipeInfo then return end
	local link = recipeLinks[row]
	if link == nil then
		-- The list and the form show the highest learned rank (Blizzard_ProfessionsCrafting.lua).
		recipeInfo = _G.Professions.GetHighestLearnedRecipe(recipeInfo) or recipeInfo
		local output = _G.C_TradeSkillUI.GetRecipeOutputItemData(recipeInfo.recipeID)
		link = output.hyperlink or (output.itemID and "item:" .. output.itemID) or false
		recipeLinks[row] = link
	end
	local locked = row.LockedIcon:IsShown()
	MarkButton(row, link, ON_BUTTON, locked and row.LockedIcon or row, true, locked and "LEFT" or "RIGHT")
end

local function MarkRecipeRows()
	if recipeScrollBox and recipeScrollBox:IsVisible() and not Off() then
		recipeScrollBox:ForEachFrame(MarkRecipeRow)
	end
end

local function InitProfessions()
	local Professions = _G.Professions
	hooksecurefunc(Professions, "SetupOutputIconCommon", MarkOutputIcon)
	EventUtil.ContinueOnAddOnLoaded("Blizzard_Professions", function()
		recipeScrollBox = _G.ProfessionsFrame.CraftingPage.RecipeList.ScrollBox
		-- The factory calls Init on the button's copy of the mixin (Blizzard_ProfessionsRecipeList.lua).
		recipeScrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnInitializedFrame, function(_, row, node)
			recipeLinks[row] = nil
			MarkRecipeRow(row, node)
		end, recipeLinks)
		-- The page can fill the list before showing it (Blizzard_ProfessionsCrafting.lua).
		recipeScrollBox:HookScript("OnShow", MarkRecipeRows)
		MarkRecipeRows()
	end)
end

-- Every visible item again, and no mark left on a button that is gone.
local function RefreshAll()
	waitingForData = false
	Sweep(marks, ns.db.enabled ~= false)
	for _, frame in ipairs(bagFrames) do
		if frame:IsShown() then
			MarkFrame(frame)
		end
	end
	for itemButton in pairs(bankButtons) do
		if itemButton:IsVisible() then
			MarkBankButton(itemButton)
		end
	end
	MarkMerchantPage()
	MarkQuestRewards()
	MarkLootWindow()
	MarkRolls()
	MarkMail()
	MarkAuctionHouse()
	for outputIcon, link in pairs(outputLinks) do
		if outputIcon:IsVisible() and not Off() then
			MarkButton(outputIcon, link, ON_BUTTON)
		end
	end
	MarkRecipeRows()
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
	-- Forever's bank button calls this method through the global table on every refresh (Camelot/BankFrame.lua),
	-- so a moved or changed item redraws its own mark.
	hooksecurefunc(BankPanelItemButtonMixin, "Refresh", MarkBankButton)
	-- Every page draw, and every path that empties the page for a lock or purchase prompt (BankFrameTemplates.lua).
	hooksecurefunc(BankPanel, "GenerateItemSlotsForSelectedTab", MarkBankPage)
	hooksecurefunc(BankPanel, "RefreshBankPanel", MarkBankPage)
	BankPanel:HookScript("OnHide", MarkBankPage)
	-- Each merchant draw, for a page turn, a tab change or a purchase (Mainline/MerchantFrame.lua).
	hooksecurefunc("MerchantFrame_UpdateMerchantInfo", MarkMerchantPage)
	hooksecurefunc("MerchantFrame_UpdateBuybackInfo", MarkMerchantPage)
	MerchantFrame:HookScript("OnHide", MarkMerchantPage)
	hooksecurefunc("GroupLootFrame_SetupItemDisplay", MarkRoll)
	GamepadGroupLootRollFrame:HookScript("OnShow", MarkRolls)
	hooksecurefunc("QuestInfo_Display", MarkQuestRewards)
	hooksecurefunc("QuestInfo_ShowRewards", MarkQuestRewards)
	-- The quest log draws its rewards before it shows them (Mainline/QuestMapFrame.lua, QuestMapFrame_ShowQuestDetails).
	for _, rewardsFrame in ipairs({ QuestInfoRewardsFrame, MapQuestInfoRewardsFrame }) do
		rewardsFrame:HookScript("OnShow", MarkQuestRewards)
		rewardsFrame:HookScript("OnHide", MarkQuestRewards)
	end
	hooksecurefunc("QuestInfo_HideAlphaDependentText", HideQuestMarks)
	hooksecurefunc("QuestInfo_ShowAlphaDependentText", ShowQuestMarks)
	hooksecurefunc("QuestInfo_FadeInAlphaDependentText", FadeInQuestMarks)
	QuestFrameRewardPanel:HookScript("OnShow", FadeInRewardPanelMarks)
	LootFrame:HookScript("OnEvent", MarkLootWindow)
	LootFrame.ScrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnDataRangeChanged, MarkLootWindow, ns)
	-- Each inbox page, letter and send draw, including the redraws on MAIL_INBOX_UPDATE and MAIL_SEND_INFO_UPDATE
	-- (Mainline/MailFrame.lua, MailMixin:OnEvent). A tab shows its frame without a draw, and the send tab draws while
	-- still hidden (MailFrameTab_OnClick), so each frame also marks as it shows. Closing the mailbox hides the frames in it.
	hooksecurefunc(InboxFrame, "Update", MarkMail)
	hooksecurefunc(OpenMailFrame, "Update", MarkMail)
	hooksecurefunc("SendMailFrame_Update", MarkMail)
	for _, frame in ipairs({ InboxFrame, OpenMailFrame, SendMailFrame }) do
		frame:HookScript("OnShow", MarkMail)
		frame:HookScript("OnHide", MarkMail)
	end
	EventUtil.ContinueOnAddOnLoaded("Blizzard_AuctionHouseUI", InitAuctionHouse)
	EventUtil.ContinueOnAddOnLoaded("Blizzard_ProfessionsTemplates", InitProfessions)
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
