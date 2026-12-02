# Pallet goods (PAL)
Pallet goods are sold by the liter. Selling takes the liters off the seller's own pallets on the map; the buyer gets
new pallets on the depot's pallet pad, filled to the chosen pallet size. Unsold pallet goods go home the same way.

## The seller's pallets
- **PAL-001** A pallet good is a fill type the game has a pallet file for, apart from the mod's three goods and the
  unknown fill type.
- **PAL-002** A farm's pallets of a good are its pallet vehicles on the map (not deleted) whose pallet fill unit holds
  that good, more than 0 liters; the emptiest come first.
- **PAL-003** A farm's pallet stock of a good is the sum of those pallets.
- **PAL-004** The seller's pallet list shows each good it has on pallets with the total liters and the number of
  pallets, A to Z (case ignored); a buy order lists every pallet good in the game, A to Z.
- **PAL-005** Taking pallet goods empties the farm's pallets in that order and returns what really came off; a pallet
  left with under 0.5 liters is removed from the map.
- **PAL-006** Pallets inside a logistics building are not counted. The first time the form opens, the fields of one
  object stored in a logistics building are written to the log, once per game run.

## Pallet sizes
- **PAL-020** New pallets hold 1,000 or 5,000 liters; any other size counts as 1,000.
- **PAL-021** One new pallet never holds more than the game's pallet for that good (as the server's pallet pad read
  it); without that the chosen size is shown.

## New pallets on the pad (server)
- **PAL-030** Liters handed out as pallets wait in a queue (0.5 liters or more) and come out one pallet at a time on
  the pad of the first depot, for the receiving farm: each new pallet is emptied and filled with up to the pallet size,
  and the liters are counted off when it is filled; an entry is done when under 0.5 liters are left.
- **PAL-031** When there is no pad, the pad is full or the pallet limit is reached, the entry waits 30 seconds and is
  tried again; other entries that are due go first.
- **PAL-032** When the game has no pallet for the good, or a new pallet takes none of it, a warning is logged and the
  entry is dropped (that pallet is removed).
- **PAL-033** For a paid invoice each pallet lowers the liters in the depot and owed and raises the collected liters;
  when a one-off is fully handed out it is done, the seller is told `uwm_notify_collected` and both farms get a receipt.
- **PAL-034** A paid pallet invoice queues only what is owed, in the depot and not already queued; every 5 seconds the
  server queues again what is owed or going home and not queued (after loading, a new depot or a missed call).
- **PAL-035** A finished invoice's waiting pallets are dropped from the queue.

## Unsold pallet goods
- **PAL-040** Unsold pallet goods going home are queued as pallets for the seller; the waiting amount shrinks with
  every pallet and is gone at 0.
