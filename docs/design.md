# Design

Transmogocle marks an item's icon with whether the current character has its appearance. Client WoW Forever 1.60.1 (71619). Blizzard's UI source is the `forever` branch at that build (2b3f09328).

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
- Half of all looks have one item and 97% have five or fewer. The longest list has 67 (client data 1.60.1.71619).
- Known gap: nothing asks the game to load an item it hasn't loaded, so such an item has no mark until its window is drawn again. On the Deck, 2026-12-24, build 45d6d2a, 12 cooking rows read as loading and no item data event came. Food has no look, so no mark was missing. A working build's `late look` line shows whether an item with a look ever waits.
- Without `hasItemData`, ask again on `TRANSMOG_COLLECTION_ITEM_UPDATE` and `TRANSMOG_SOURCE_COLLECTABILITY_UPDATE`, as Blizzard does (same file; `TransmogDocumentation.lua`).
- Any character learns any look on Forever: selling an item it can't wear teaches the look. `canCollect` answers only for equipping, so it decides nothing. Measured on the Deck, 2026-12-17, build 1699a76: a druid sold Training Sword of the Eagle (item 8178, `canCollect` false, `isAnySourceValidForPlayer` false) and the game added it to the collection; 26 other items that character can't use read as collected.
- Disenchanting teaches a look too. Seen on the Deck, 2026-12-20: a priest cast it five times in two minutes and the game reported four looks added, with no vendor open. The log doesn't name the items, so it doesn't show that the priest couldn't wear them.
- `AccountCanCollectSource` is no better a test. It gave false for ordinary drops, such as item 15244 (Deck, 2026-12-23, build adbade3).
- Ammunition and thrown weapons get no mark. The client's table has a row for them, but the game gave no appearance for the eight a vendor sold (Deck, 2026-12-17, build 44ecd77).
- Every item the log names since 2026-12-20, 56 in 431 readings, got a mark only if the client's table has an appearance for it (`ItemModifiedAppearance`, 1.60.1.71619).
- Tools such as Arclight Spanner get no mark (seen on the Deck, 2026-12-23, build adbade3, at All).
- A class-locked look is learned too: Red Defias Mask (item 7997, rogue only) read as collected on an account with no rogue. That druid is reported to have learned it. The log doesn't show how. Measured on the Deck, 2026-12-17, build 6b04e43. The same reading gave nothing from `GetAppearanceInfoBySource` for the sold sword while `PlayerHasTransmog` said had, so step 2 decides Have.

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

Draw the mark as five textures the item button itself draws, Blizzard's form for an item overlay (`Blizzard_ItemButton`, `IconOverlay`).

- Marks on the button hide, clip, fade and layer with it, so a surface needs no hide hook and no sweep.
- Smart navigation hooks `CreateFrame` only (`Blizzard_GamepadSmartNavigation/SmartNavigation.lua`), not `CreateTexture`.
  - Deck, 2026-12-18, build 227fe36: marks made and seen in the loot window, d-pad moves through its rows, no blocked action.
  - Bags, Deck, 2026-12-19, build a036037, only Transmogocle enabled: marks seen in the combined backpack, d-pad moves through it, marks shown with the bags opened in combat, and a sword looted in combat marked owned in its new slot. `tools/deck-smoke.sh` exit 0.
  - Merchant, mail, auction house and quest log, Deck, 2026-12-23, build adbade3: marks seen on the right items. A merchant's second page and a quest giver's rewards, Deck, 2026-12-24, build 45d6d2a.
- Never make a frame with a Blizzard parent. Smart navigation then refreshes the parent's gamepad panel from addon code (`SetupFrameHooks`, `UpdateParent`), the game refuses it, and the player sees "Interface action failed because of an AddOn".
- Mark a button whether or not it shows. A bank button and a send slot are set up while hidden.
- Remember that a mark is shown, and touch its textures only on a change.
- Ask by item ID where Blizzard gives one. Ask by link where the slot can hold a currency (a vendor's page, a letter's attachment), as a currency's ID could pass for an item's. Each item with a look has one look (client data 1.60.1.71619), and a link is a long string built again on each read. Check this again on a client update.
- Keep each button's mark and state in weak tables keyed by the button. Write no field on Blizzard's frames.
- Before marking a new surface, read its window's `frameStrata` and `toplevel` in Blizzard's XML.
- Give a mark no mouse script, so smart navigation never treats it as a button (`Blizzard_GamepadSmartNavigation/Utility.lua`, `SmartNavigation_CanFocusFrame`).

## Surfaces

Item icons only. Each surface is one hook and one item source on the same mark (`Marks.lua`). Test one surface a session on the Deck, in this order.

| # | Surface | Covers | Status |
|---|---|---|---|
| 1 | Bags | | done |
| 2 | Bank | | done |
| 3 | Loot window | mobs, containers, chests and other objects | done |
| 4 | Merchant and buyback | town vendors | done |
| 5 | Group loot rolls | mouse and keyboard frames, and the gamepad roll list | done on the gamepad list, the mouse and keyboard frames wait for a look in game |
| 6 | Quest rewards | quest giver and quest log | done |
| 7 | Mail | inbox items, an open letter's items and the send tab's items | done |
| 8 | Trade | both sides | waits for a group to test |
| 9 | Auction house | browse results, own auctions and bids, and the buy and sell item | done |
| 10 | Crafting | the selected recipe's product icon and each recipe row in the professions window | done, the mark left of the skill arrow waits for a look in game |
| 11 | Crafting orders | the customer orders window | later, careful |
| 12 | Guild bank | | if Forever has one in use |

### Hooks found so far

| Surface | Blizzard's frame | Mark on | Hide on | Source |
|---|---|---|---|---|
| Bags | `ContainerFrame1` to `ContainerFrame7`, `ContainerFrameCombinedBags` | each frame's `UpdateItems` | none, the mark is drawn on the button | `Mainline/ContainerFrame.lua`, `game.md`, "Bags" |
| Bank | `BankPanel` item buttons | `BankPanelItemButtonMixin` `Refresh`, which a page draw calls for each button and a changed slot for its own | none, the mark is drawn on the button | `Mainline/BankFrameTemplates.lua`, `BankPanelItemButtonMixin:Init`; `Camelot/BankFrame.lua` calls `Refresh` by table lookup |
| Loot window | `LootFrame.ScrollBox` rows' `Item` buttons | the scroll box's `OnDataRangeChanged` callback; `OnEvent` script hook for `LOOT_SLOT_CHANGED` | none, the mark is drawn on the button | `Mainline/LootFrame.lua` fills the scroll box before it shows the window, and hides a looted row in its `LOOT_SLOT_CLEARED` handler |
| Mail | `MailItem1Button`-`MailItem7Button` (first item), `OpenMailFrame.OpenMailAttachments`, `SendMailFrame.SendMailAttachments` | post-hook on `InboxFrame` and `OpenMailFrame` `Update`, and on `SendMailFrame_Update`, each for its own buttons; `InboxFrame` `OnShow`, since its tab shows it without a draw | none, the mark is drawn on the button | `Blizzard_MailFrame/MailFrame.lua` redraws the inbox and the letter on `MAIL_INBOX_UPDATE`, and the send tab on `MAIL_SEND_INFO_UPDATE` |
| Auction house | the item name cell of each row in Browse results, own auctions and bids; the item display of buy, sell and own auction | each list's scroll box `OnDataRangeChanged`, which each `RefreshScrollFrame` with results also fires; each display's `SetItemInternal` | none, the mark is drawn on the cell or the button | `Shared/Blizzard_AuctionHouseItemList.lua`, `Shared/Blizzard_AuctionHouseSharedTemplates.lua`, loaded on demand |
| Crafting | the recipe form's `OutputIcon` and the crafter order view's `ItemIcon` | post-hook on `Professions.SetupOutputIconCommon`, item ID or link from `itemIDOrLink` | none, the mark is drawn on the button; no product gives no mark | `Blizzard_ProfessionsTemplates/Blizzard_Professions.lua`, loaded on demand |
| Recipe rows | each recipe row of `ProfessionsFrame.CraftingPage.RecipeList.ScrollBox` | the scroll box's `OnInitializedFrame` callback and its `OnShow`; item ID from `C_TradeSkillUI.GetRecipeOutputItemData` for the highest learned rank | none, the mark is drawn on the row; no product gives no mark | `Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeList.lua`, `Blizzard_Professions/Blizzard_ProfessionsCrafting.lua`, loaded on demand |
| Loot rolls | `GroupLootFrame1` to `4` and the rows of `GamepadGroupLootRollFrame`, each `IconFrame` | post-hook on `GroupLootFrame_SetupItemDisplay`, which the mouse frames call from `OnShow` and the gamepad list as it sets up a row; the gamepad window's `OnShow`; link from `GetLootRollItemLink(frame.rollID)` | none, the mark is drawn on the button | `Mainline/GroupLootFrame.lua`, `GroupLootFrame.xml` |
| Quest rewards | `QuestInfoRewardsFrame` and `MapQuestInfoRewardsFrame` `RewardButtons` | post-hooks on `QuestInfo_Display` and `QuestInfo_ShowRewards`, and each frame's `OnShow`, link from `GetQuestItemLink` or `GetQuestLogItemLink` | none, the mark is drawn on the button and fades with the rewards | `Mainline/QuestInfo.lua`, `Mainline/QuestFrame.lua` |
| Merchant | `MerchantItem1` to `10`, buyback `MerchantItem1` to `12` and `MerchantBuyBackItem` | `MerchantFrame_UpdateMerchantInfo`, `MerchantFrame_UpdateBuybackInfo` | none, the mark is drawn on the button | `Mainline/MerchantFrame.lua` |

- The loot window's scroll box reports new rows through its own callback registry (`OnDataRangeChanged`), which fires after it sets the rows up (`Blizzard_SharedXML/Shared/Scroll/ScrollBox.lua`). A registered callback is a clean read (`game.md`, B10).
- A loot mark is drawn on the row's item button, so it hides, slides and fades with the row ("Frames"). A row whose slot type is `None` has no `Item` and gets no mark.
- Buyback items come from `C_MerchantFrame.GetBuybackItemID`. Never ask it for slot 0.
- An auction house row's 14 px icon gets the same mark at 9 px on its top-right corner, overhang 1. Chosen on the Mac over a mark at the row's end (2026-12-18, build 1275c05, captures WoWScrnShot_121826_144210 and 144220).
- A recipe item (plans, patterns) gets no mark. Its product is marked in the professions window, as a player may not have the profession.
- A recipe row has no item icon, so its mark sits in the gap left of the skill arrow. The arrow and the name stay where Blizzard puts them, in line with the rows above and below.
  - The gap is 15 px, from the list's edge 10 px left of the row to the arrow 5 px into it (`Blizzard_ProfessionsRecipeList.lua`, `indent`; `Blizzard_ProfessionsRecipeList.xml`, `SkillUps`; arrow art, client data 1.60.1.71619).
  - The 14 px mark starts 11 px left of the row. The icon's art is 1.2 to 12.8 px into that and the outline adds 1 px on each side. The list cuts none of the icon and 0.8 px of the outline's left edge, and 2 px are left between the outline and the arrow.
  - On a known row in Recipe Vacuum's list, the check's art starts 2.8 px into the row, where the outline ends.
  - Turned down on the Deck, 2026-12-25, build f26b68f: a mark in the arrow's place, with a marked row's arrow and name moved 17 px right. Marked rows stood out of line.
  - Known gap: the gamepad cursor points at the selected row from the same place and covers its mark. The recipe's own icon beside the list shows the same mark.
- Known gap: Blizzard writes a number left of the arrow on a recipe that gives more than one skill point (`ProfessionsRecipeListRecipeMixin:Init`). It would cover the mark. No recipe in the client's table gives more than one (`SkillLineAbility`, 1.60.1.71619).
- Recipe Vacuum's rows use the same row template and get the same mark. It triggers `RecipeVacuum.RowShown` on `EventRegistry` with the row and the item ID. Neither addon needs the other.
- Row marks read only the rows the scroll box has on screen, on Blizzard's own redraws, never a whole list and never every frame. Measure a long list's first open on the Deck before calling it done.
- Mark Blizzard's windows, and Recipe Vacuum's list. A window another addon draws in place of Blizzard's gets no marks.
- Under the Gamepad UI the roll frames hide (`GroupLootContainer_InitGamepad`). Rolls show instead in `GamepadGroupLootRollFrame`, a ScrollBox list toggled by `ToggleLootRollFrame` (`Mainline/GroupLootFrame.lua`).
  - Deck, 2026-12-20, build ba17846, Stormwind Stockade in a party: Boneslicer's row shows the tick. The roll link reads in the instance. Blizzard's row shows no transmog sign of its own.
  - A working-build layer probe (build 872cbe6) read the gamepad window as MEDIUM, level 1. A frame in MEDIUM at level 6 was covered. The roll mark is drawn on the button, so this does not apply to it.

## Updates

- Mark on the surface's own update and the events above only. No `OnUpdate`, no timer.
- Cache each item's appearance IDs for the session, so a bag update asks `GetItemInfo` once per item. They never change, so no event clears them. Clear a "no appearance" answer with the states, as the game may give nothing for an item it has not loaded fully.
- Cache a recipe's product by recipe ID. It never changes, and a new rank is another recipe.
- Cache step 3's answer by `itemAppearanceID`, so items that share a look ask once.
- A beta's log gets a `marks drawn` line for each window when its counts or Mark Appearances differ from its last line: the setting, the items drawn, the marks by state, and the items left without one because the setting hides it, the item has no look or its data is still loading. One line covers three seconds of draws.
- A bag's first open after login is a one-off within one display frame (16 ms, the toolkit's rules, "Performance"). The combined backpack, 78 buttons, 13 state reads and 14 marks made: 4.3 to 5.2 ms. Later opens average 1.3 ms. Deck, 2026-12-20, builds 872cbe6 and ba17846.
- Cache each state by `itemModifiedAppearanceID`. Whether a look is had from another item depends on the whole appearance, so `TRANSMOG_COLLECTION_SOURCE_ADDED` and `TRANSMOG_COLLECTION_SOURCE_REMOVED` wipe every state, step 3 answer and "no appearance" answer, and redraw the shown marks (`TransmogDocumentation.lua`).
- `TRANSMOG_COLLECTION_ITEM_UPDATE` and `TRANSMOG_SOURCE_COLLECTABILITY_UPDATE` wipe the same caches.
- Longest pass per surface with every mark drawn on its button, Deck, 2026-12-23, build adbade3: bags 3.2 ms, auction house 2.1, quest rewards 1.2, a recipe list 0.7, merchant 0.6, inbox 0.6. One recipe row takes 0.02 ms on average.
- Worst frame per surface on the Deck, builds from 2026-12-18 to 2026-12-20: quest rewards 5.4 ms, mail 2.4, merchant 2.0, auction house 1.5, loot window 3.6, a redraw from collection or item events 2.9. Bank, 2026-12-17: 4.8. Each is a one-off under one display frame (16 ms).

## Tooltip

- The game's tooltip already says "You haven't collected this appearance" on an uncollected item (`TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN`, Deck captures, 2026-12-20). Transmogocle adds no tooltip line.

## Departs from Blizzard

- The mark's 1-unit black outline, from four shifted copies, and its 14 px size are Transmogocle's own ("Marks").
