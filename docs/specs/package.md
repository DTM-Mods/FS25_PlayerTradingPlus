# Package and startup (MOD)
What modDesc.xml declares, which files ship, and what the mod does when a savegame loads and unloads: the traded
goods, the money types, the game hooks and the dialogs it registers.

## modDesc.xml
- **MOD-001** modDesc.xml has descVersion 116, the author "DTM Mods, PropaineX", the English title "Player Trading+ Pro
  Edition", the icon `icon_PlayerTradingPlus.dds` (a file in the mod) and declares multiplayer support.
- **MOD-002** The scripts load from extraSourceFiles in this order: UWMInvoice, UWMListing, UWMStock, UWMPallets,
  UWMManager, UWMEvents, UWMPickup, gui/UWMGui, gui/UWMWizard, gui/UWMOrderDialog, gui/UWMCoopDialog,
  gui/UWMApproveDialog, gui/UWMFrame, PlayerTradingPlus; every listed file exists.
- **MOD-003** The placeable specialization `uwmDepot` (class UWMDepot, `scripts/UWMDepot.lua`) and the placeable type
  `uwmDepot` (parent `simplePlaceable`, with that specialization) are declared, and the one store item is
  `placeables/depot/depot.xml`.
- **MOD-004** Every text key the scripts and the shipped XML files use (`"uwm_..."` in Lua, `$l10n_uwm_...` in XML) has
  an English text in modDesc.xml.
- **MOD-005** Every Lua file of the mod parses as Lua 5.1 and every XML file of the mod parses.
- **MOD-006** The numbers in the English description match the mod: the price $268,000 and the upkeep $268 are the
  depot's `price` and `dailyUpkeep` in depot.xml, "can't rejoin for 6 months" is `REJOIN_WAIT_MONTHS`, and "two months
  in a row" is the suspension after the second month that ends in debt (MEMB-031).
- **MOD-007** The pallet sizes the README names (1,000 or 5,000 l) are the mod's pallet sizes (PAL-020).
- **MOD-008** README.md ("Version <version>.") and modhub/README.md (its Version row) name the version in modDesc.xml.

## Loading a savegame
- **MOD-010** On load the traded goods are, in this order: ELECTRICCHARGE ("Electricity"), LIQUIDMANURE ("Slurry"),
  MANURE ("Manure"); a fill type the game doesn't have is left out and named in the log.
- **MOD-011** The money types `uwmIncome` / `uwmExpense` (titles `uwm_finance_income` / `uwm_finance_expense`) and
  `uwmDepotIncome` / `uwmDepotExpense` (titles `uwm_finance_depotIncome` / `uwm_finance_depotExpense`) are registered
  once per game run; a second savegame in the same run reuses them.
- **MOD-012** When the game can't register money types, trade money falls back to the game's Sold Products / Bought
  Materials and depot money to Property Income / Property Maintenance.
- **MOD-013** The four finance statistics `uwmIncome`, `uwmExpense`, `uwmDepotIncome`, `uwmDepotExpense` are added to the
  game's finance statistics when the script loads, each once.
- **MOD-014** On load a manager is made that runs the trading rules when the mission is the server; on a server the
  savegame's trades are read (SAVE-010).
- **MOD-015** On load the mod subscribes to the game's day change (contracts, upkeep shares, returns) and, when the game
  has it, the period change (debts, rejoin wait), and installs the depot pickup and production sale hooks.
- **MOD-016** Every frame the mod first gives production points back any storage a failed production update left
  swapped (GOODS-035), then runs the manager's update.
- **MOD-017** On unload the mod restores the production storages, unsubscribes from all messages, removes the depot
  pickup handler, deletes the manager and forgets the page.
- **MOD-018** The game hooks (saving through ItemSystem.save, sending the state to a joining player, the end of mission
  loading, the text lookup) are installed once per game run and call the handlers set by the latest load of the
  script, so a second savegame neither hooks twice nor runs old code.
- **MOD-019** When the mission has finished loading, the ESC page, the form, the PT+ CO-OP window and the Approve window
  are registered with the game's GUI.
