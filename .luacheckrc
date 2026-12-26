-- Lint for the client's Lua 5.1; embedded libraries are linted by their own authors.
-- `globals` lists the only globals the addon sets; add each game global it reads to `read_globals`.
std = "lua51"
exclude_files = { "Libs/JigBoltgripToolkit", "Libs/AceLocale-3.0", "Libs/LibStub" }
globals = { "TransmogocleDB" }
max_line_length = false
ignore = { "21./self", "212" }
read_globals = {
	"C_Container", "C_Item", "C_Timer", "IsMacClient", "GetTime", "C_TransmogCollection", "_G", "ContainerFrameCombinedBags", "BankPanel", "BankPanelItemButtonMixin", "MerchantFrame", "MerchantBuyBackItemItemButton", "MERCHANT_ITEMS_PER_PAGE", "BUYBACK_ITEMS_PER_PAGE", "C_MerchantFrame", "GetMerchantItemLink", "GetNumBuybackItems", "QuestInfoFrame", "QuestInfoRewardsFrame", "MapQuestInfoRewardsFrame", "GetQuestItemLink", "GetQuestLogItemLink", "LootFrame", "ScrollBoxListMixin", "GetLootSlotType", "GetLootSlotLink", "Enum", "INBOXITEMS_TO_DISPLAY", "ATTACHMENTS_MAX_SEND", "InboxFrame", "OpenMailFrame", "SendMailFrame", "AuctionHouseFrame", "GetInboxNumItems", "GetInboxHeaderInfo", "GetInboxItemLink", "GetSendMailItem", "ContainerFrameContainer",
	 "EventRegistry", "EventUtil", "ALL", "tInvert", "HOUSING_CATALOG_FILTERS_UNCOLLECTED", "GroupLootFrame4", "GroupLootFrame3", "GroupLootFrame2", "GroupLootFrame1", "GetLootRollItemLink", "GamepadGroupLootRollFrame", "hooksecurefunc", "LibStub", "wipe",
}
files["tests"] = { std = "+busted" }
