# Collecting at the depot (PICK)
Buyers collect paid slurry, manure and bulk goods at the depot's load triggers. The depot's loading station holds
nothing itself: the mod answers the questions the game's load trigger asks (may this farm load, what is in the list,
load this much) from the farm's paid invoices. Every other loading station stays the game's own.

## What a farm may load
- **PICK-001** At a depot station a farm may load only while it has paid, uncollected liters of a good the station
  takes, from any seller; a farm without them is not allowed to load there.
- **PICK-002** A farm's collectable liters of a good are, over its running invoices as the buyer (not pallet goods),
  the smaller of the liters owed and the liters in the depot for each; a good shows only with more than 0.5 liters.
- **PICK-003** The depot station's fill list shows only those goods with the liters left to collect, nothing else.

## Loading (server)
- **PICK-010** A vehicle loads for its active farm, or for its owner farm when it has none.
- **PICK-011** Loading at a depot station takes at most what the trigger delivers and what the vehicle has room for,
  from the farm's invoices of that good, oldest invoice first, and puts it into the vehicle.
- **PICK-012** Liters the vehicle didn't take go back to the farm's newest invoice of that good that had collected
  liters; an invoice that was done by the load is running again.
- **PICK-013** Nothing loads on a client, for a vehicle without a farm, without collectable liters, or for an amount of
  0 or less.
- **PICK-014** Collecting lowers the invoice's owed and depot liters and raises its collected liters; a one-off that is
  fully collected is done, the seller is told `uwm_notify_collected` and both farms get a receipt.
- **PICK-015** Pallet goods are never loaded at the triggers; they come out on the pallet pad (PAL-030).

## Other stations and the hooks
- **PICK-020** At every other loading station the game decides as before, plus the hold on held stock (GOODS-031).
- **PICK-021** The hooks on the game's loading station (may load, fill list, load) are installed once per game run and
  call the current savegame's handler; after unloading, every station is the game's own again.
- **PICK-022** When the game has no loading station class, or one of the three functions is missing, a line in the log
  says that collecting at the depot may not work.
- **PICK-023** The game's load trigger shows the depot's list, fill dialog and loading effects as for any silo. [manual]
