# Design

Transmogocle marks an item's icon with whether the current character has its appearance. Client WoW Forever 1.60.1 (71542). Blizzard's UI source is the `forever` branch at that build (d3c9f5a).

## The job

- Show, on an item icon the player already sees, whether its look is in their collection.
- Read only the player's own collection, from the game. Ship no data.
- Leave out where an appearance drops, set counts and lists of missing looks. Forever's wardrobe hides uncollected appearances on purpose (`Blizzard_Collections/Camelot/Blizzard_Wardrobe.lua`, `InitItemsFilterButtonSetupMenu`). Showing them would hand the player what they have not found (ethos rule 1).

## States

Each item gets one state from the game (`Blizzard_APIDocumentationGenerated/TransmogItemsDocumentation.lua`).

1. `C_TransmogCollection.GetItemInfo(itemLink)`, or an item ID where Blizzard gives no link, gives `itemAppearanceID` and `itemModifiedAppearanceID`. No ID means the item has no appearance, so no mark.
2. `C_TransmogCollection.PlayerHasTransmogItemModifiedAppearance(itemModifiedAppearanceID)` says whether this item's look is had.
3. `C_TransmogCollection.GetAllAppearanceSources(itemAppearanceID)` lists every item with the look. Ask step 2 of each, and stop at the first one had.
4. `C_TransmogCollection.PlayerCanCollectSource(itemModifiedAppearanceID)` gives `hasItemData`.

| State | Test | Mark |
|---|---|---|
| Have | step 2 | tick, at All |
| Have from another item | not step 2 for this item, and step 2 for another item in step 3 | eye, at Shared Appearances and All |
| Don't have | neither, once `hasItemData` | wardrobe icon |
| No appearance | no ID from step 1 | none |

- Never use `GetAppearanceInfoBySource` for step 3. Its `appearanceIsCollected` answers for what this class can wear. In 424 logged reads on the Deck, all 148 of a collected item the class can't wear gave false, and all 201 of a wearable one gave true.
- Blizzard walks the same list when an item can't be collected (`Blizzard_FrameXMLUtil/CollectionsUtil.lua`, `GetPreferredSourceID`).
- Half of all looks have one item and 95% have five or fewer. The longest list has 67 (client data 1.60.1.71542).
- Without `hasItemData`, ask again on `TRANSMOG_COLLECTION_ITEM_UPDATE` and `TRANSMOG_SOURCE_COLLECTABILITY_UPDATE`, as Blizzard does (same file; `TransmogDocumentation.lua`).
- Any character learns any look on Forever: one it can't wear is learned by selling or disenchanting the item. `canCollect` answers only for equipping, so it decides nothing. Measured on the Deck, 2026-12-17, build 1699a76: a druid sold Training Sword of the Eagle (item 8178, `canCollect` false, `isAnySourceValidForPlayer` false) and the game added it to the collection; 26 other items that character can't use read as collected.
- A class-locked look is learned too: the same druid has Red Defias Mask (item 7997, rogue only) collected. Measured on the Deck, 2026-12-17, build 6b04e43. The same reading gave nothing from `GetAppearanceInfoBySource` for the sold sword while `PlayerHasTransmog` said had, so step 2 decides Have.

## Marks

- Blizzard's form is the corner mark on a bag item button. `JunkIcon` (`bags-junkcoin`) and `UpgradeIcon` (`bags-greenarrow`) sit top-left on `OVERLAY` (`Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml`). Transmogocle's mark sits top-right, so it never covers them.
- A look to learn shows the wardrobe's own appearance icon, `lootroll-icon-transmog` (`Blizzard_Collections/Mainline/Blizzard_Wardrobe.xml`, `PrecedingVariantIcon`).
- An owned look shows nothing by default. Only the look matters at the transmogrifier, so a second item with a known look adds nothing to wear.
- The "Mark Appearances" choice picks how far marks go: Uncollected (the default), Shared Appearances, or All. Each stop adds the next state.
- Shared Appearances adds the transmog window's eye, `transmog-icon-hidden-small`, for a look known from another item. All adds its tick, `transmog-icon-tick-small`, for this item's own look (`Blizzard_Transmog/Blizzard_TransmogTemplates.xml`).
- All three marks come from Blizzard's transmog art. Picked by eye from a working-build tester that drew 29 Forever atlases on bag items, Deck, build 682cf86.
- The eye is 23 by 19 on Forever (`C_Texture.GetAtlasInfo`, Deck, build 367c19c), so it keeps that shape at each mark's width, centred on the corner.
- Each other mark is 14 by 14 at the button's scale, hanging 2 over the top-right corner, as Blizzard's check on an item icon hangs over its corner (`Blizzard_UIWidgets/Blizzard_UIWidgetTemplateBase.xml`).
- A 1-unit black outline from four shifted copies keeps the mark readable on bright icons. Chosen from an in-game comparison on the Deck, build 71427.

## Frames

Draw the mark on the button for bags, the bank, the loot window and rolls. Draw a mark frame over the button for the merchant, quest rewards, mail and the auction house (decision 0037).

- One holder frame on `UIParent`. A mark frame's parent is the holder, or a Transmogocle clip frame on `UIParent` for a surface that scrolls. Never a Blizzard frame.
  - Smart navigation hooks every `CreateFrame` that has a parent, and refreshes the parent's gamepad panel from it (`Blizzard_GamepadSmartNavigation/SmartNavigation.lua`, `SetupFrameHooks`, `UpdateParent`). From addon code that refresh is refused, and the player sees "Interface action failed because of an AddOn".
  - The holder is in no gamepad panel, so it sets off no refresh, and making a mark lazily is fine.
- Keep each button's mark and state in weak tables keyed by the button. Write no field on Blizzard's frames.
- Read the button's strata and level each time a mark is placed.
- Draw a mark one strata above its button's. A toplevel window draws over a mark in its own strata at any level: bags in MEDIUM, and the loot window in HIGH (Mac, 2026-12-18: a HIGH mark at level 8 over a level 1 loot window was not seen; a higher strata was).
- Before marking a new surface, read its window's `frameStrata` and `toplevel` in Blizzard's XML.
- A mark the game calls visible but nobody sees: test one build at `TOOLTIP` strata first. Drawn under something shows there. Not drawn at all does not.
- Give a mark no mouse script, so smart navigation never treats it as a button (`Blizzard_GamepadSmartNavigation/Utility.lua`, `SmartNavigation_CanFocusFrame`).
- A mark frame does not hide with its button, because its parent is Transmogocle's. Each surface names its hide trigger below. A sweep hides any mark whose button is not `IsVisible`.
- On the loot window, the rolls and the bags: the mark as five textures the item button itself draws, Blizzard's form for an item overlay (`Blizzard_ItemButton`, `IconOverlay`). They hide, clip and layer with the button. Smart navigation hooks `CreateFrame` only (`Blizzard_GamepadSmartNavigation/SmartNavigation.lua`), not `CreateTexture`.
  - Deck, 2026-12-18, build 227fe36: marks made and seen in the loot window, d-pad moves through its rows, no blocked action. A mark first made in combat is not tested yet.
  - Bags, Deck, 2026-12-19, build a036037, only Transmogocle enabled: marks seen in the combined backpack, d-pad moves through it, marks shown with the bags opened in combat, and a sword looted in combat marked owned in its new slot. `tools/deck-smoke.sh` exit 0. The loot window does not open over the bags on the Deck, so drawing over them is untested and moot for a mark on the button.

## Surfaces

Item icons only. Each surface is one hook and one link source on the same mark (`Marks.lua`). Test one surface a session on the Deck, in this order.

| # | Surface | Covers | Status |
|---|---|---|---|
| 1 | Bags | | done |
| 2 | Bank | | done |
| 3 | Loot window | mobs, containers, chests and other objects | done |
| 4 | Merchant and buyback | town vendors | done |
| 5 | Group loot rolls | mouse and keyboard frames, and the gamepad roll list | done |
| 6 | Quest rewards | quest giver and quest log | done |
| 7 | Mail | inbox items, an open letter's items and the send tab's items | done |
| 8 | Trade | both sides | waits for a group to test |
| 9 | Auction house | browse results, an item's auctions, own auctions and bids, and the buy and sell item | done |
| 10 | Crafting | the selected recipe's product icon and each recipe row in the professions window | done |
| 11 | Crafting orders | the customer orders window | later, careful |
| 12 | Guild bank | | if Forever has one in use |

### Hooks found so far

| Surface | Blizzard's frame | Mark on | Hide on | Source |
|---|---|---|---|---|
| Bags | `ContainerFrame1` to `ContainerFrame7`, `ContainerFrameCombinedBags` | each frame's `UpdateItems` | none, the mark is drawn on the button | `Mainline/ContainerFrame.lua`, `game.md`, "Bags" |
| Bank | `BankPanel` item buttons | post-hooks on `BankPanel` `GenerateItemSlotsForSelectedTab` and `RefreshBankPanel` mark the page; `BankPanelItemButtonMixin` `Refresh` marks one changed slot | `BankPanel` `OnHide`, and a sweep of released buttons on each page draw | `Mainline/BankFrameTemplates.lua` sets a button up before showing it, so the page hook does the first draw; `Camelot/BankFrame.lua` calls `Refresh` by table lookup |
| Loot window | `LootFrame.ScrollBox` rows' `Item` buttons | `OnEvent` script hook for `LOOT_OPENED` and slot events; the scroll box's `OnDataRangeChanged` callback | none, the mark is drawn on the button | `Mainline/LootFrame.lua` fills the scroll box before it shows the window, and hides a looted row in its `LOOT_SLOT_CLEARED` handler |
| Mail | `MailItem1Button`-`MailItem7Button` (first item), `OpenMailFrame.OpenMailAttachments`, `SendMailFrame.SendMailAttachments` | post-hook on `InboxFrame` and `OpenMailFrame` `Update`, and on `SendMailFrame_Update`; each frame's `OnShow`, since a tab shows its frame without a draw | each of the three frames' `OnHide`, which closing the mailbox also fires | `Mainline/MailFrame.lua` redraws all three on `MAIL_INBOX_UPDATE` and `MAIL_SEND_INFO_UPDATE` |
| Auction house | the item name cell of each row in Browse results, an item's auctions, own auctions and bids; the item display of buy, sell and own auction | each list's `RefreshScrollFrame` and its scroll box's `OnDataRangeChanged`; each display's `SetItemInternal` and `OnShow` | each list's and display's `OnHide` | `Shared/Blizzard_AuctionHouseItemList.lua`, `Shared/Blizzard_AuctionHouseSharedTemplates.lua`, loaded on demand |
| Crafting | the recipe form's `OutputIcon` and the crafter order view's `ItemIcon` | post-hook on `Professions.SetupOutputIconCommon`, item ID or link from `itemIDOrLink` | no product, or the button hides | `Blizzard_ProfessionsTemplates/Blizzard_Professions.lua`, loaded on demand |
| Recipe rows | each recipe row of `ProfessionsFrame.CraftingPage.RecipeList.ScrollBox` | the scroll box's `OnInitializedFrame` callback and its `OnShow`; link from `C_TradeSkillUI.GetRecipeOutputItemData` for the highest learned rank | none, the mark is drawn on the row; no product gives no mark | `Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.lua`, `Blizzard_Professions/Blizzard_ProfessionsCrafting.lua`, loaded on demand |
| Loot rolls | `GroupLootFrame1` to `4` and the rows of `GamepadGroupLootRollFrame`, each `IconFrame` | post-hook on `GroupLootFrame_SetupItemDisplay`, which the mouse frames call from `OnShow` and the gamepad list as it sets up a row; the gamepad window's `OnShow`; link from `GetLootRollItemLink(frame.rollID)` | none, the mark is drawn on the button | `Mainline/GroupLootFrame.lua`, `GroupLootFrame.xml` |
| Quest rewards | `QuestInfoRewardsFrame` and `MapQuestInfoRewardsFrame` `RewardButtons` | post-hooks on `QuestInfo_Display` and `QuestInfo_ShowRewards`, link from `GetQuestItemLink` or `GetQuestLogItemLink` | both frames' `OnHide`, sweep; the marks' clip follows the rewards' fade through `QuestInfo_HideAlphaDependentText`, `QuestInfo_ShowAlphaDependentText`, `QuestInfo_FadeInAlphaDependentText` and the reward panel's `OnShow` | `Mainline/QuestInfo.lua`, `Mainline/QuestFrame.lua` |
| Merchant | `MerchantItem1` to `10`, buyback `MerchantItem1` to `12` and `MerchantBuyBackItem` | `MerchantFrame_UpdateMerchantInfo`, `MerchantFrame_UpdateBuybackInfo` | merchant `OnHide` | `Mainline/MerchantFrame.lua` |

- The loot window's scroll box reports new rows through its own callback registry (`OnDataRangeChanged`), which fires after it sets the rows up (`Blizzard_SharedXML/Shared/Scroll/ScrollBox.lua`). A registered callback is a clean read (`game.md`, B10).
- A loot mark is drawn on the row's item button, so it hides, slides and fades with the row ("Frames"). A row whose slot type is `None` has no `Item` and gets no mark.
- Buyback links come from `GetBuybackItemLink`.
- An auction house row's 14 px icon gets the same mark at 9 px on its top-right corner, overhang 1. Chosen on the Mac over a mark at the row's end (2026-12-18, build 1275c05, captures WoWScrnShot_121826_144210 and 144220).
- A recipe item (plans, patterns) gets no mark. Its product is marked in the professions window, as a player may not have the profession.
- A list row that stands for one item and has no item icon (a profession recipe row) gets its mark at the row's right edge, the column Blizzard keeps for row status. It moves left of Blizzard's lock when one shows (`Blizzard_ProfessionsRecipeList.lua`, `ProfessionsRecipeListRecipeMixin:Init`).
- Row marks read only the rows the scroll box has on screen, on Blizzard's own redraws, never a whole list and never every frame. Measure a long list's first open on the Deck before calling it done.
- Mark Blizzard's windows only. A window another addon draws in place of Blizzard's gets no marks.
- Quest reward marks sit in a Transmogocle clipping frame over the scroll frame that holds the rewards. A reward scrolled out of view loses its mark with it.
- Under the Gamepad UI the roll frames hide (`GroupLootContainer_InitGamepad`). Rolls show instead in `GamepadGroupLootRollFrame`, a ScrollBox list toggled by `ToggleLootRollFrame` (`Mainline/GroupLootFrame.lua`).
  - Deck, 2026-12-20, build ba17846, Stormwind Stockade in a party: Boneslicer's row shows the tick. The roll link reads in the instance. Blizzard's row shows no transmog sign of its own.
  - A working-build layer probe (build 872cbe6) read the gamepad window as MEDIUM, level 1. A frame in MEDIUM at level 6 was covered. The roll mark is drawn on the button, so this does not apply to it.

## Updates

- Mark on the surface's own update and the events above only. No `OnUpdate`, no timer.
- Cache each item's appearance IDs for the session, so a bag update asks `GetItemInfo` once per item. They never change, so no event clears them. Clear a "no appearance" answer with the states, as the game may give nothing for an item it has not loaded fully.
- Cache step 3's answer by `itemAppearanceID`, so items that share a look ask once.
- A bag's first open after login is a one-off within one display frame (16 ms, kit rules, "Performance"). The combined backpack, 78 buttons, 13 state reads and 14 marks made: 4.3 to 5.2 ms. Later opens average 1.3 ms. Deck, 2026-12-20, builds 872cbe6 and ba17846.
- Cache each state by `itemModifiedAppearanceID`. Whether a look is had from another item depends on the whole appearance, so `TRANSMOG_COLLECTION_SOURCE_ADDED` and `TRANSMOG_COLLECTION_SOURCE_REMOVED` wipe every state, step 3 answer and "no appearance" answer, and redraw the shown marks (`TransmogDocumentation.lua`).
- `TRANSMOG_COLLECTION_ITEM_UPDATE` and `TRANSMOG_SOURCE_COLLECTABILITY_UPDATE` wipe the same caches.
- Worst frame per surface on the Deck, builds from 2026-12-18 to 2026-12-20: quest rewards 5.4 ms, mail 2.4, merchant 2.0, auction house 1.5, loot window 3.6, a redraw from collection or item events 2.9. Bank, 2026-12-17: 4.8. Each is a one-off under one display frame (16 ms).

## Tooltip

- The game's tooltip already says "You haven't collected this appearance" on an uncollected item (`TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN`, Deck captures, 2026-12-20). Transmogocle adds no tooltip line.

## Departs from Blizzard

- Blizzard draws an item overlay as a texture in the button's own `OVERLAY` layer. On the merchant, quest rewards, mail and the auction house, Transmogocle draws its own frame over the button, on `UIParent`, one strata above the button's.
  - Reason: a frame made with a Blizzard parent sets off smart navigation's refresh, which the game refuses from addon code ("Frames").
  - Cost: a mark shows through a window of its own strata dragged over the item.
  - Return: marks drawn on the button, done on the bags, the bank, the loot window and rolls ("Frames").
- The quest rewards' clip fades itself in with `QUESTINFO_FADE_IN`, as it is not a child of the rewards frame that Blizzard fades.
- The mark's 1-unit black outline, from four shifted copies, and its 14 px size are Transmogocle's own ("Marks").
