# Invoices (INV)
One invoice is one item traded between two farms: a bill (the seller sends it) or a request (the buyer asks). The other
farm's manager accepts it, the buyer pays up front, and the goods are collected at the depot (electricity goes straight
into the buyer's productions). A one-off ends when everything is delivered; a contract repeats every day or week until
a farm ends it. All of this runs on the server.

## Who may act
- **INV-001** A request is made for the farm of the player who sends it; a player without a farm (or on the spectator
  farm) is refused with `uwm_error_noFarm`.
- **INV-002** In multiplayer only the farm's manager may send a request (`uwm_error_notManager` otherwise); in
  singleplayer the player always may.
- **INV-003** A request for an invoice that doesn't exist is refused with `uwm_error_unknownInvoice`, one for an invoice
  of other farms with `uwm_error_notYours`, and an unknown action with `uwm_error_unknownAction`.
- **INV-004** Every request is written to the log as one line with the action, the user, the invoice, the number of
  target productions, OK or REFUSED and the result key.

## Sending a bill or a request
- **INV-010** A farm sends a bill when it is the seller and a request when it is the buyer; an invoice where the farm is
  neither, or both, or the other farm is not a farm (or the spectators), is refused with `uwm_error_badFarm`.
- **INV-011** Only tradable goods (GOODS-001) can be invoiced (`uwm_error_badGood`); pallet goods only when the good
  has pallets (`uwm_error_badGood`).
- **INV-012** A set amount must be above 0 (`uwm_error_badAmount`), the price per 1,000 must be 0 or more
  (`uwm_error_badPrice`), and the repeat must be one-off, every day or every week (`uwm_error_badRepeat`).
- **INV-013** A discount must be from 0 to under 100 percent, and only a bill may carry one; a request with a discount
  is refused with `uwm_error_badDiscount` (the seller sets it when approving, INV-022).
- **INV-014** Both farms must be allowed to trade with each other (MEMB-001 to MEMB-004).
- **INV-015** A new invoice gets the next free number, waits for an answer, and records the day it was sent; "all in
  stock" invoices store 0 liters. The pallet size is one of the allowed sizes (PAL-020).
- **INV-016** On a request the buyer's choices are stored now: reserve (never for electricity) and the productions that
  get electricity; on a bill they are made when the buyer accepts.
- **INV-017** A bill for a set amount of goods that use the depot moves those liters from the seller's farm into the
  depot when it is sent (GOODS-040); when they aren't free at home (`uwm_error_noStock`) or the depot is full
  (`uwm_error_depotFull`) nothing is sent.
- **INV-018** The other farm is told `uwm_notify_newBill` or `uwm_notify_newOrder`; the sender gets
  `uwm_result_billSent` or `uwm_result_orderSent`.

## Accepting
- **INV-020** Only a waiting invoice can be accepted (`uwm_error_notPending`), and not by the farm that sent it
  (`uwm_error_ownInvoice`).
- **INV-021** Accepting needs both farms to be allowed to trade (MEMB-001 to MEMB-004).
- **INV-022** The seller approving a request may set the discount (0 to under 100 percent, else
  `uwm_error_badDiscount`); no discount given keeps the invoice's.
- **INV-023** The buyer accepting a bill sets reserve (never for electricity) and, when given, the productions that get
  electricity.
- **INV-024** Electricity is refused with `uwm_error_noTargets` when none of the chosen productions can be found.
- **INV-025** Accepting runs the first delivery period (INV-030, INV-031); when it fails the invoice stays waiting with
  its old discount and buyer's choices, no money moves, and the reason is the result.
- **INV-026** An accepted invoice runs; its next period is today plus the repeat days, its pallets are queued for the
  pad, the farm that sent it is told `uwm_notify_accepted`, and the result is `uwm_result_accepted`.

## Paying for a delivery period
- **INV-030** Electricity: the amount (a set amount, or no limit for "all in stock") is cut to the seller's free stock
  (`uwm_error_noStock` at 0), to the free room in the buyer's chosen productions (`uwm_error_noSpace` at 0) and, unless
  prepaid, to what the buyer's balance pays for (`uwm_error_noMoney` at 0). It is taken from the seller, put into the
  productions in the order chosen, what didn't fit goes back to the seller, and the buyer pays only what arrived.
- **INV-031** Goods that use the depot: "all in stock" is the unpaid liters already in the depot plus the seller's free
  stock at home (for pallet goods: the seller's pallets), `uwm_error_noStock` when that is 0; a set amount is the
  invoice's liters. Liters already in the depot count first; the rest moves from home now (GOODS-040). The buyer must
  have the whole price unless prepaid (`uwm_error_noMoney`), and when the storages gave less than they showed only what
  arrived is billed. The paid liters are owed to the buyer, and pallet goods are queued for the pad (PAL-030).
- **INV-032** The price of liters is liters x price per 1,000 x (1 - discount / 100) / 1000.
- **INV-033** Money moves from the buyer to the seller as "Player trade purchases" / "Player trade sales" and refunds
  the other way round; amounts under half a cent are not booked. On a prepaid invoice (a deal on a standing buy order)
  the seller is paid without charging the buyer again. The invoice keeps the money paid, less refunds.
- **INV-034** A successful period clears the invoice's problem text.
- **INV-035** A running one-off is done when it is electricity (delivered at once) or when nothing is owed any more; the
  finish day is recorded and both farms get a receipt (MSG-021).

## Declining, ending, deleting
- **INV-040** The farm that didn't send a waiting invoice declines it: it is declined, the sender is told
  `uwm_notify_declined`, and goods in the depot for it go home (GOODS-042). Anything else is `uwm_error_notPending`.
- **INV-041** Only the sender withdraws a waiting invoice (`uwm_error_ownInvoiceOnly`); it ends and the other farm is
  told `uwm_notify_withdrawn`.
- **INV-042** Either farm ends a running invoice: the paid liters not yet collected are refunded at the price paid, the
  invoice ends, the other farm is told `uwm_notify_ended` and both get a receipt; the result is `uwm_result_cancelled`.
- **INV-043** A finished invoice can't be ended again (`uwm_error_finished`).
- **INV-044** Whenever an invoice finishes, its finish day is recorded and the goods still in the depot for it go back to
  the seller (pallet goods: its waiting pallets are dropped and the liters go home as pallets, PAL-040).
- **INV-045** Only finished invoices can be deleted (`uwm_error_notFinished`); deleting hides it from that farm's lists,
  and it is gone once both farms deleted it.
- **INV-046** Clear history hides every finished invoice of the farm and removes its finished standing orders
  (`uwm_result_historyCleared`); running and waiting ones stay.

## Standing contracts
- **INV-050** Every in-game day the server runs each running contract whose next period is due: its next period moves to
  today plus its repeat days.
- **INV-051** When either farm can't trade (no depot, not a member, suspended) or the period fails, the reason becomes the
  invoice's problem text and both farms are told `uwm_notify_contractFailed`.
- **INV-052** After a period both farms are told `uwm_notify_contractRun` with "<amount> delivered for <money>"
  (electricity) or "<amount> paid for (<money>)", plus the discount when there is one.
- **INV-053** The day change charges the depot shares (MEMB-031) and retries the waiting returns (GOODS-043) before the
  contracts run; clients don't run any of it.
