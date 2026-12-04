# Standing orders (ORD)
A standing order is open to every farm: a sell order (offer) puts the poster's goods up for sale, a buy order (wanted)
holds the poster's money for the whole amount. Any other farm buys or sells any part of what is left; every deal is a
normal invoice, already paid. The order counts down to complete. All of this runs on the server.

## Posting
- **ORD-001** A standing order needs a tradable good (`uwm_error_badGood`), the kind sell or buy
  (`uwm_error_unknownAction`), an amount above 0 (`uwm_error_badAmount`) and a price of 0 or more
  (`uwm_error_badPrice`); pallet goods only when the good has pallets (`uwm_error_badGood`).
- **ORD-002** Only a sell order may carry a discount, from 0 to under 100 percent (`uwm_error_badDiscount`).
- **ORD-003** The poster must be allowed to trade (MEMB-001 to MEMB-003).
- **ORD-004** A new order gets the next free order number, is open, records the day it was posted, and has the whole
  amount left; its pallet size is one of the allowed sizes (PAL-020).
- **ORD-005** A sell order needs the whole amount free at home (`uwm_error_listingNoStock`). Goods that use the depot
  move into the depot now (`uwm_error_depotFull` when it is full) and only what really moved is for sale; electricity
  stays in the poster's productions, held for the buyers (GOODS-031).
- **ORD-006** A buy order of electricity needs at least one of the poster's productions that uses it
  (`uwm_error_noTargets`). The price of the whole amount must be in the poster's account (`uwm_error_listingNoMoney`)
  and is taken now as "Player trade purchases" and held.
- **ORD-007** Every other farm is told `uwm_notify_listingOffer` or `uwm_notify_listingWanted` with "<amount> at <price>
  per 1,000 liters" (kWh for electricity); the poster gets `uwm_result_listingPosted`.

## Deals
- **ORD-010** A deal needs an open order (`uwm_error_listingClosed`) of another farm (`uwm_error_ownListing`), both
  farms allowed to trade, an amount above 0 (`uwm_error_badAmount`) and no more than is left
  (`uwm_error_listingTooMuch`, up to 0.01 over is taken as all that is left).
- **ORD-011** The deal is an invoice from the poster: the seller and buyer follow the order's kind, the amount is set,
  at the order's price and discount, one-off, already running, reserved (not electricity), pallet goods with the
  order's pallet size, and it names the order. On a buy order it is prepaid from the held money.
- **ORD-012** Electricity goes into the buyer's chosen productions on a sell order and into the poster's on a buy
  order; with none of them found the deal is refused with `uwm_error_noTargets`.
- **ORD-013** On a sell order of depot goods the deal takes its liters from the goods the order holds in the depot. On a
  buy order (and electricity) the seller needs the amount free at home: `uwm_error_noStock` on a sell order,
  `uwm_error_listingNoStock` on a buy order.
- **ORD-014** The deal is paid like a delivery period (INV-030, INV-031); when that fails the order keeps what it had.
- **ORD-015** The order's amount left drops by what really moved (for electricity: what fit into the productions); its
  deals, traded amount and money count up.
- **ORD-016** The poster is told `uwm_notify_listingBought` or `uwm_notify_listingSold` with "<amount> for <money>"; the
  farm that traded gets `uwm_result_listingBought` or `uwm_result_listingSold`.
- **ORD-017** When nothing is left the order is complete, its finish day is recorded, goods it still holds in the depot
  go home, and the poster is told `uwm_notify_listingComplete` with the total amount and money.

## Withdrawing and deleting
- **ORD-020** Only the poster withdraws (`uwm_error_notYourListing`) an open order (`uwm_error_listingClosed`): a buy
  order gives back the money held for what is left (as "Player trade sales"), a sell order sends its unsold goods home
  (GOODS-042); deals already made stay. Result `uwm_result_listingWithdrawn`.
- **ORD-021** Only the poster deletes (`uwm_error_notYourListing`) a finished order (`uwm_error_notFinished`, whose
  text names invoices and standing orders: "Only finished invoices and standing orders can be deleted."); it is
  removed (`uwm_result_listingDeleted`).
- **ORD-022** A request for an order that doesn't exist is refused with `uwm_error_unknownListing`.
- **ORD-023** An open buy order holds the price of what is left; an open electricity sell order holds what is left of
  the poster's stock. Finished orders hold nothing.
