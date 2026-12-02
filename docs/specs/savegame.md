# Savegame (SAVE)
Invoices, standing orders, memberships, the depot setting and goods waiting to go home are saved in the savegame
folder as `playerTradingPlus.xml`. Only the server reads and writes it.

## Saving
- **SAVE-001** When the game saves, the server writes `playerTradingPlus.xml` into the folder it is writing items.xml
  to (root element `playerTradingPlus`); a client writes nothing.
- **SAVE-002** The file holds the next invoice number, the depot mark `depotStock="1"`, every goods return (farm, fill
  type name, liters, pallet flag, pallet size), every invoice, the "more than one depot" setting, every membership
  (farm, state, debt, missed months, suspended, rejoin wait), the next order number and every standing order.
- **SAVE-003** An invoice is saved with all its fields (NET-013), its good by fill type name, and its productions as
  `target` entries; a standing order likewise (NET-014).
- **SAVE-004** When the file can't be written, a warning is logged.

## Loading
- **SAVE-010** On load the server reads `playerTradingPlus.xml` from the savegame folder; when there is none, the old
  `utilitiesWasteManagement.xml` (root `utilitiesWasteManagement`) of Utilities & Waste Management is read; a new game
  reads nothing.
- **SAVE-011** An invoice or standing order whose good the game doesn't know, or that has no number (a standing order:
  or no farm), is skipped with a warning.
- **SAVE-012** Missing values load as: discount 0, pallet flag off, pallet size 1,000, state waiting (standing order:
  open), amount mode set, repeat one-off, hidden flags off, prepaid off, no problem text; refunded liters of older
  saves are worked out from the refund and the price paid.
- **SAVE-013** The next numbers are never below a loaded invoice's or order's number plus one.
- **SAVE-014** Goods returns with an unknown good or no liters are skipped; membership entries without a farm are
  skipped.
- **SAVE-015** A save without the depot mark has its open sales moved into the depot on the first update (GOODS-044).
- **SAVE-016** Loading writes one log line with the number of invoices and standing orders.

## History
- **SAVE-020** Only the newest 100 finished invoices and the newest 100 finished standing orders are kept, on every
  save and every sync; waiting and running ones are always kept.
