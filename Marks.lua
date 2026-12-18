-- Marks on bag, bank, merchant, quest reward, loot, mail and auction house items: the wardrobe icon for a look to learn, and with the option a check for an owned look, in the
-- item's top-right corner (docs/design.md, "Marks").
local _, ns = ...

local ATLAS = {
	[ns.STATE.HAVE] = "common-icon-checkmark",
	[ns.STATE.OTHER_ITEM] = "activities-icon-checkmark-small-yellow",
	[ns.STATE.LEARNABLE] = "lootroll-icon-transmog",
}
-- Owned looks are marked only with the option on.
local OWNED = { [ns.STATE.HAVE] = true, [ns.STATE.OTHER_ITEM] = true }
local MARK_SIZE = 14
-- An auction row's icon is 14 px (Shared/Blizzard_AuctionHouseTableBuilder.xml, AuctionHouseTableCellItemDisplayTemplate),
-- so its mark is scaled to sit on the icon's corner as a bag mark sits on a 37 px button.
local SMALL_MARK_SIZE = 9
local SMALL_OVERHANG = 1
-- Hangs over the button's corner, as Blizzard's check on an item icon does.
local OVERHANG = 2
-- Four black copies one unit off each diagonal make the outline.
local OUTLINE = { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }
-- Blizzard's bag frames are toplevel, raised above everything in their MEDIUM strata as they open, so a mark at
-- any MEDIUM level draws under the items. HIGH is the strata Blizzard uses above them (Mainline/ContainerFrame.xml,
-- ContainerFrameCombinedBags.CountContainer).
local ABOVE_BAGS = "HIGH"
-- Above the item button's own textures, cooldown and count.
local OVERLAY_LEVELS = 5
local CLIP_LEVELS = 10

-- Our own frames, anchored over Blizzard's item buttons, under the holder or a clip frame of our own. A mark made with a Blizzard parent sets off smart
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

local function Mark(itemButton, parent, corner, small)
	local mark = marks[itemButton]
	if not mark then
		local size, overhang = small and SMALL_MARK_SIZE or MARK_SIZE, small and SMALL_OVERHANG or OVERHANG
		mark = CreateFrame("Frame", nil, parent or holder)
		mark:SetSize(size, size)
		mark:SetPoint("TOPRIGHT", corner or itemButton, "TOPRIGHT", overhang, overhang)
		mark.Outline = {}
		for index, shift in ipairs(OUTLINE) do
			local shadow = mark:CreateTexture(nil, "OVERLAY", nil, 1)
			shadow:SetSize(size, size)
			shadow:SetPoint("CENTER", shift[1], shift[2])
			shadow:SetVertexColor(0, 0, 0)
			mark.Outline[index] = shadow
		end
		mark.Icon = mark:CreateTexture(nil, "OVERLAY", nil, 3)
		mark.Icon:SetAllPoints()
		marks[itemButton] = mark
		--@debug@
		ns.created = (ns.created or 0) + 1
		--@end-debug@
	end
	return mark
end

-- small marks a list row's 14 px icon (docs/design.md, "Marks").
local function MarkButton(itemButton, link, parent, corner, small)
	local state = ns.db.enabled ~= false and itemButton:IsVisible() and ns.StateFor(link)
	if not state or (OWNED[state] and not ns.db.ownedChecks) then
		Hide(itemButton)
		return state
	end
	local mark = Mark(itemButton, parent, corner, small)
	-- Blizzard scales bag frames down to fit the screen, and the mark's parent is not the bag.
	mark:SetScale(itemButton:GetEffectiveScale() / mark:GetParent():GetEffectiveScale())
	mark:SetFrameStrata(ABOVE_BAGS)
	mark:SetFrameLevel(itemButton:GetFrameLevel() + OVERLAY_LEVELS)
	-- A redraw mostly finds the same state, so the five atlas sets run only on a change.
	if mark.state ~= state then
		mark.state = state
		mark.Icon:SetAtlas(ATLAS[state])
		for _, shadow in ipairs(mark.Outline) do
			shadow:SetAtlas(ATLAS[state])
		end
	end
	mark:Show()
	return state
end

local function MarkFrame(frame)
	--@debug@
	local started = debugprofilestop()
	--@end-debug@
	for _, itemButton in frame:EnumerateValidItems() do
		MarkButton(itemButton, C_Container.GetContainerItemLink(itemButton:GetBagID(), itemButton:GetID()))
	end
	--@debug@
	ns.toolkit:Time(ns.module, "bag marks", started)
	--@end-debug@
end

-- Bank buttons come from a pool and refresh one at a time (Mainline/BankFrameTemplates.lua, BankPanelItemButtonMixin).
local bankButtons = setmetatable({}, { __mode = "k" })

local function MarkBankButton(itemButton)
	bankButtons[itemButton] = true
	MarkButton(itemButton, C_Container.GetContainerItemLink(itemButton:GetBankTabID(), itemButton:GetContainerSlotID()))
end

-- A page is drawn by setting each button up before showing it, so the per-button hook sees it hidden
-- (BankFrameTemplates.lua, GenerateAndPlaceOnePageOfItemButtons). Mark the whole page once it is drawn, and clear
-- the marks of buttons the pool released on a tab change, a page change or a locked bank.
local function MarkBankPage()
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

-- Quest rewards and loot rows sit in areas that clip them. Our own frame over that area clips their marks the same way.
local clips = setmetatable({}, { __mode = "k" })
local questButtons = setmetatable({}, { __mode = "k" })

local function ClipOf(frame)
	local clip = clips[frame]
	if not clip then
		clip = CreateFrame("Frame", nil, UIParent)
		clip:SetClipsChildren(true)
		clip:SetFrameStrata(ABOVE_BAGS)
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
	-- The loot window sits in HIGH and raises itself as it opens (Mainline/LootFrame.xml, toplevel), so a clip left at a
	-- low level draws its marks under the rows. Above the rows and their item buttons, which sit a few levels over the frame.
	clip:SetFrameLevel(frame:GetFrameLevel() + CLIP_LEVELS)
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

-- The loot window's rows come and go from a scroll box (Mainline/LootFrame.lua), which clips them like quest rewards.
local lootButtons = setmetatable({}, { __mode = "k" })

-- Set for each pass, so the row function is made once.
local lootClip
--@debug@
local lootItems = {}
--@end-debug@

local function MarkLootRow(row)
	local itemButton = row.Item
	if itemButton then
		lootButtons[itemButton] = true
		local slot = row:GetSlotIndex()
		-- An auto-looted row slides away before it hides (LootFrameMixin:OnEvent, LOOT_SLOT_CLEARED).
		local link = GetLootSlotType(slot) == Enum.LootSlotType.Item and not row.SlideOutRightAnim:IsPlaying()
			and GetLootSlotLink(slot) or nil
		-- Test: marks made under the clip were reported visible but not seen; this build marks without it.
		local state = MarkButton(itemButton, link)
		--@debug@
		-- Test: the top layer, to tell a mark drawn under something from a mark not drawn at all.
		if marks[itemButton] then
			marks[itemButton]:SetFrameStrata("TOOLTIP")
		end
		--@end-debug@
		--@debug@
		if link and itemButton:IsVisible() then
			table.insert(lootItems, tostring(C_Item.GetItemInfoInstant(link)) .. ":" .. tostring(state))
		end
		--@end-debug@
	end
end

-- Blizzard opens and redraws the window from its own OnEvent (LootFrameMixin:OnEvent, LOOT_OPENED and slot events),
-- and its scroll box hands out rows as they scroll into view.
-- A closing window fades out (Mainline/ScrollingFlatPanel.lua, PlayCloseAnimation), so its marks go when the fade starts.
local function MarkLootWindow()
	local open = LootFrame:IsVisible() and not LootFrame.HideAnim:IsPlaying()
	--@debug@
	-- Where each shown loot mark is, before this pass changes it: a mark made and shown has not been seen on screen.
	for itemButton in pairs(lootButtons) do
		local mark = marks[itemButton]
		if mark and mark:IsShown() then
			local parent = mark:GetParent()
			local function Rect(frame)
				local left, bottom, width, height = frame:GetRect()
				return left and ("%.0f,%.0f,%.0fx%.0f"):format(left, bottom, width, height) or "none"
			end
			ns.toolkit:Trace(ns.module, "loot mark", "visible", mark:IsVisible(), "alpha", ("%.2f"):format(mark:GetEffectiveAlpha()),
				"rect", Rect(mark), "button", Rect(itemButton), "parent", parent == holder and "holder" or Rect(parent),
				"parent_visible", parent:IsVisible(), "strata", mark:GetFrameStrata(), "level", mark:GetFrameLevel(),
				"atlas", tostring(mark.Icon:GetAtlas()), "scale", (("%.2f"):format(mark:GetEffectiveScale())),
				"button_scale", (("%.2f"):format(itemButton:GetEffectiveScale())), "parent_strata", parent:GetFrameStrata(),
				"parent_level", parent:GetFrameLevel(), "window_strata", LootFrame:GetFrameStrata(),
				"window", Rect(LootFrame), "window_scale", (("%.2f"):format(LootFrame:GetEffectiveScale())))
		end
	end
	--@end-debug@
	Sweep(lootButtons, open)
	if not open then
		return
	end
	--@debug@
	local started, reads, created = debugprofilestop(), ns.reads or 0, ns.created or 0
	wipe(lootItems)
	--@end-debug@
	lootClip = ClipFor(LootFrame.ScrollBox.ScrollTarget)
	LootFrame.ScrollBox:ForEachFrame(MarkLootRow)
	--@debug@
	ns.toolkit:Time(ns.module, "loot marks", started)
	ns.toolkit:Trace(ns.module, "loot window", "ms", ("%.1f"):format(debugprofilestop() - started),
		"reads", (ns.reads or 0) - reads, "created", (ns.created or 0) - created, "items", (table.concat(lootItems, ",")),
		"window_level", LootFrame:GetFrameLevel(), "clip_level", lootClip and lootClip:GetFrameLevel() or "none")
	--@end-debug@
end

-- The mail frames' buttons are fixed and named (Mainline/MailFrame.xml). An inbox row shows its first item's icon.
-- GetInboxHeaderInfo's firstItemLink (Mainline/MailFrame.lua, InboxMixin:Update).
local FIRST_ITEM_LINK = 15
local inboxButtons, openMailButtons, sendMailButtons = {}, {}, {}

-- One pass over the inbox page, the open letter and the send tab: a few dozen buttons, read from cached states.
local function MarkMail()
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

local function HideFrame(frame)
	for _, itemButton in frame:EnumerateValidItems() do
		Hide(itemButton)
	end
end

-- Every open bag, bank page, merchant page, quest reward, loot row, mail item and auction item again, and no mark left on a button that is gone.
local function RefreshAll()
	for itemButton in pairs(marks) do
		if not (ns.db.enabled ~= false and itemButton:IsVisible()) then
			Hide(itemButton)
		end
	end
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
	MarkMail()
	MarkAuctionHouse()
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
	LootFrame:HookScript("OnHide", MarkLootWindow)
	LootFrame.HideAnim:HookScript("OnPlay", MarkLootWindow)
	LootFrame.ScrollBox:RegisterCallback(ScrollBoxListMixin.Event.OnDataRangeChanged, MarkLootWindow, lootButtons)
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
	-- Blizzard scales the other open bags again on each open and close, so both redraw.
	EventRegistry:RegisterCallback("ContainerFrame.OpenBag", Refresh, ns)
	EventRegistry:RegisterCallback("ContainerFrame.CloseBag", function(_, frame)
		HideFrame(frame)
		Refresh()
	end, ns)
	ns.toolkit:EventFrame(ns.module, {
		TRANSMOG_COLLECTION_SOURCE_ADDED = CollectionChanged,
		TRANSMOG_COLLECTION_SOURCE_REMOVED = CollectionChanged,
		-- Blizzard asks again after these when the data was not all there (CollectionsUtil.lua, GetPreferredSourceID).
		TRANSMOG_COLLECTION_ITEM_UPDATE = CollectionChanged,
		TRANSMOG_SOURCE_COLLECTABILITY_UPDATE = CollectionChanged,
		-- A failed load is not read again: reading asks for it once more, and it would fail in a loop.
		GET_ITEM_INFO_RECEIVED = function(_, success)
			if success then
				Refresh()
			end
		end,
	})
end
