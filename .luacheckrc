-- Lint for the client's Lua 5.1; embedded libraries are linted by their own authors.
-- `globals` lists the only globals the addon sets; add each game global it reads to `read_globals`.
std = "lua51"
exclude_files = { "Libs/JigBoltgripToolkit", "Libs/AceLocale-3.0", "Libs/LibStub" }
globals = { "TransmogocleDB", "SlashCmdList", "SLASH_BOLTGRIP1", "BINDING_HEADER_JIGBOLTGRIPTOOLKIT" }
max_line_length = false
ignore = { "21./self", "212" }
read_globals = {
	"C_Container", "C_Item", "C_TransmogCollection", "_G", "ContainerFrameCombinedBags", "BankPanel", "BankPanelItemButtonMixin", "MerchantFrame", "MerchantBuyBackItemItemButton", "MERCHANT_ITEMS_PER_PAGE", "BUYBACK_ITEMS_PER_PAGE", "GetMerchantItemLink", "GetBuybackItemLink", "GetNumBuybackItems", "QuestInfoFrame", "QuestInfoRewardsFrame", "MapQuestInfoRewardsFrame", "GetQuestItemLink", "GetQuestLogItemLink", "QuestRewardScrollChildFrame", "QuestFrameRewardPanel", "QUESTINFO_FADE_IN", "LootFrame", "ScrollBoxListMixin", "GetLootSlotType", "GetLootSlotLink", "Enum", "INBOXITEMS_TO_DISPLAY", "ATTACHMENTS_MAX_RECEIVE", "ATTACHMENTS_MAX_SEND", "InboxFrame", "OpenMailFrame", "SendMailFrame", "AuctionHouseFrame", "GetInboxNumItems", "GetInboxHeaderInfo", "GetInboxItemLink", "GetSendMailItem", "ContainerFrameContainer", "CreateFrame",
	"debugprofilestop", "EventUtil", "ALL", "tInvert", "HOUSING_CATALOG_FILTERS_UNCOLLECTED", "GENERAL", "GroupLootFrame4", "GroupLootFrame3", "GroupLootFrame2", "GroupLootFrame1", "GetLootRollItemLink", "GamepadGroupLootRollFrame", "hooksecurefunc", "LibStub", "UIParent", "wipe",
}
files["tests"] = { std = "+busted" }
