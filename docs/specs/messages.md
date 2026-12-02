# Messages and formats (MSG)
The texts the player reads outside the page: notifications for a farm, the answer to the player's own request, the
names and number formats every text uses, and the mod's rows on the game's finance page.

## Names and numbers
- **MSG-001** The mod's texts come from its own l10n in modDesc.xml.
- **MSG-002** The mod's three goods are named by their texts ("Electricity", "Slurry", "Manure"); any other good by the
  game's fill type title, and "?" when the game doesn't know it.
- **MSG-003** Electricity amounts show as a whole number with the fill type's short unit (e.g. "4,123 kWh") when it has
  one; every other amount, and electricity without a unit, uses the game's volume format with no decimals.
- **MSG-004** Money uses the game's money format, no decimals, with the currency.
- **MSG-005** Percentages show without decimals when whole ("10"), else with one ("12.5").

## Notifications
- **MSG-010** A notification shows only on a client whose player is on the farm it is for.
- **MSG-011** Depot messages (keys starting `uwm_notify_depot`) show the depot owners and then the detail (an amount
  or a farm name); every other message shows the other farm, the good and then the detail.
- **MSG-012** `uwm_notify_contractFailed`, `uwm_notify_depotUnpaid`, `uwm_notify_depotSuspended` and
  `uwm_notify_depotArrears` show as critical (red) notifications; all others as info.
- **MSG-013** A notification about an invoice names the other farm and the invoice's good; one for no farm or the
  spectators is not sent.
- **MSG-014** On an invoice with a discount, "new bill", "new order" and "accepted" use their `...Discount` texts with
  "<percent> % off" as the detail.

## Receipts
- **MSG-020** A receipt reads "<amount> delivered or collected, <money> paid, <refund> refunded" for the whole invoice;
  with a discount it adds ", <percent> % off (<money the discount took off what was paid>)".
- **MSG-021** When an invoice ends after it ran, both farms get `uwm_notify_receipt` with that line.

## Results of the player's own requests
- **MSG-030** The answer to the player's own request shows its text as an OK notification when it went through and as a
  critical one when it was refused; an answer without a text shows nothing.

## Finance page
- **MSG-040** Trade payments show on the finance page as "Player trade sales" / "Player trade purchases", depot upkeep
  as "Depot upkeep shares" / "Depot upkeep share": when the game asks for these finance texts without a mod, it gets
  the mod's; every other text lookup is unchanged.
