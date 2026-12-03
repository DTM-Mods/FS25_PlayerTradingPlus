# Goods and storages (GOODS)
What can be traded, where a farm's stock is counted, how goods for sale leave the seller's farm and wait in the depot,
and how stock held for buyers is protected from the seller's own vehicles and the game's automatic sales.

## What can be traded
- **GOODS-001** Tradable goods are the mod's three goods (electricity, slurry, manure), bulk goods (the game's BULK
  category, apart from those three) and pallet goods (PAL-001); nothing else, never the unknown fill type.
- **GOODS-002** Electricity never goes through the depot; everything else does.
- **GOODS-003** The depot has four parts: pallet goods go on the pallet pad, slurry in the tank, manure in the pit,
  everything else in the silo.
- **GOODS-004** Each depot part holds 100,000,000 liters for all farms together (goods for sale, sold and waiting to
  go home); more is refused with `uwm_error_depotFull`.

## A farm's storages
- **GOODS-010** A farm's storages are those of every placeable it owns: animal pens and manure heaps first, then silos
  and silo extensions, then production points; each storage counts once.
- **GOODS-011** Electricity comes only out of production points that make it. Bulk goods come only out of silos and out
  of what production points make (not animal pens, not production inputs). Slurry and manure come out of any storage.
- **GOODS-012** A production point makes or uses a fill type when its output or input list says so; when it has no such
  lists, when its productions' outputs or inputs name it; when it has neither, when its storage can hold it.
- **GOODS-013** A farm's stock of a good is the sum over those storages; its free stock is the stock less what is held
  for buyers (GOODS-030), never below 0. An invoice's own hold doesn't count against itself.
- **GOODS-014** Taking goods empties the storages in that order and returns what really came out, never more than
  asked.
- **GOODS-015** Giving goods back fills the farm's storages that can hold the good, in order, and returns what didn't fit.
- **GOODS-016** The seller's bulk list shows the bulk goods it can sell now with at least 1 liter free, with the free
  amount, A to Z (case ignored); a buy order lists every bulk good in the game, A to Z.
- **GOODS-017** A farm's electricity users are its production points that use electricity, with their names.
- **GOODS-018** The productions chosen for electricity count only when they still exist, belong to the buyer and are
  production points, in the order chosen; their free room is the sum of their free capacity, and electricity fills
  them in that order.

## Stock held for buyers
- **GOODS-030** Stock held for buyers: what is left of the farm's open electricity sell orders, plus the owed liters of
  running electricity invoices marked reserve (only older saves can have that, INV-016).
- **GOODS-031** At an ordinary loading station of the farm (server), the farm's own vehicles can't load held stock:
  the amount is cut to the free stock, and nothing loads when none is free. Other farms' vehicles, and the mod's own
  moves, are not cut.
- **GOODS-032** While the game's production chain sells or distributes output automatically, the held stock of each of
  the mod's three goods (GOODS-030) is counted against the farm's storages it comes out of (GOODS-011), in order, and
  each production point whose storage holds some of it shows the game only the free part (fill level and capacity less
  what is held); what the game sets is written back with the held part added, so held electricity is neither sold nor
  paid for.
- **GOODS-033** After that update every production point has its real storage again and the update's results are
  returned unchanged; on a client or without a manager the update runs as the game's own.
- **GOODS-034** The production sale hook is installed once per game run and calls the latest handler.
- **GOODS-035** When the production update stops with an error, the next frame gives every production point its real
  storage back (MOD-016).

## Goods waiting in the depot
- **GOODS-040** Goods put up for sale leave the seller's storages (pallet goods: its pallets) for the depot; they need to
  be free at home (`uwm_error_noStock`) and fit in the depot part (GOODS-004).
- **GOODS-041** A farm's goods in the depot (for sale, sold but not collected, or waiting to go home) are counted per
  good, for pallets or loose goods or both.
- **GOODS-042** Goods that go home are given back to the farm's storages; what doesn't fit waits in the depot. Pallet
  goods go home as new pallets on the pad for the seller (PAL-040).
- **GOODS-043** Every in-game day the goods waiting to go home are tried again; pallet returns stay queued for the pad.
- **GOODS-044** A save from before goods waited in the depot moves, on the first server update, the paid liters of
  running invoices and what is left of open sell orders into the depot, as much as the seller still has; a sell order
  then has only what really is in the depot left.
