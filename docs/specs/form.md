# The CO-OP window and the form (FORM)
"New" on the page opens the PT+ CO-OP window with four choices. Each opens the one-screen form (one item per invoice
or standing order), which hands its choices to the confirm steps that send the request. The same steps accept an
invoice, approve a request (the Approve window) and trade on a standing order.

## PT+ CO-OP window
- **FORM-001** The window has four cards: "Invoice a farm", "Request an invoice", "Create a standing buy order", "Create
  a standing sell order"; each opens the form in its mode, and Back closes the window.
- **FORM-002** On opening, "Invoice a farm" is focused and highlighted; one card is highlighted at a time (green outline,
  green tile, dark icon, light arrow), and when the mouse leaves a card the keyboard-focused card lights up again.

## The form
- **FORM-010** The form of an invoice or request opens only when there is another farm to trade with; otherwise the
  player is told `uwm_wizard_noFarms`.
- **FORM-011** Title, farm column and send button by mode: "New invoice" / "Customer" / "Send invoice", "Request an
  invoice" / "Seller" / "Send request", "Standing buy order" or "Standing sell order" / "Market" / "Post order".
- **FORM-012** The farm list holds every other farm (not the spectators), by farm id; a standing order shows the market
  note instead.
- **FORM-013** The goods list holds the mod's three goods, then "Bulk" and "Pallet" rows; picking Bulk or Pallet the
  first time (or clicking it again) opens the list of goods (GOODS-016, PAL-004) of the seller: this farm on a bill or
  sell order, the chosen farm on a request, every good on a buy order. An empty list tells the player so (a request:
  that the other farm has none).
- **FORM-014** The price starts at the game's price for 1,000 liters, rounded, and starts again when the goods change;
  the hint shows the game's price.
- **FORM-015** Only a bill and a sell order have a discount box; on a request it reads "Seller sets it" and is off.
- **FORM-016** A standing order has a set amount and no repeat: its amount and repeat buttons are off. On an invoice the
  amount button switches between a set amount and "All in stock" and the repeat button between one-off, every day and
  every week. For pallet goods (invoice or standing order) the pallet size switches between 1,000 and 5,000 liters.
- **FORM-017** The pickup box shows the first depot's name (else "Player Trading+ Depot"), owner "Community" and the
  pickup point: pallet pad, delivered directly (electricity), manure pit entrance, Farma silo pipe (bulk) or slurry
  lane. With a seller it adds the seller's stock, the goods at the depot for sale (depot goods) or already reserved
  (electricity), and the free amount; then a note for the buyer.
- **FORM-018** The total is liters x price / 1000 less the discount; "all in stock" has no total yet.
- **FORM-019** The invoice line and total show the good, icon, pickup, amount ("All in stock"), unit (l or kWh),
  price, discount, repeat and money; "Due per delivery" for contracts, with the subtotal and discount when there is one.
- **FORM-020** The form is refused with a message for: no farm on an invoice (`uwm_error_formNoFarm`), goods that can't
  be traded or pallets of a good without pallets (`uwm_error_formNoGood`), no amount above 0 unless "all in stock" on an
  invoice (`uwm_error_badAmount`), no price of 0 or more (`uwm_error_badPrice`), a discount outside 0 to under 100 or
  no number (`uwm_error_badDiscount`, FORM-024). Numbers may have spaces, commas and apostrophes (read as FORM-023
  says).
- **FORM-021** Send closes the form and starts the confirm steps; a refused form stays open and sends nothing.
- **FORM-022** A farm row shows the farm's name with the farm icon. A goods row shows the good's name, its icon and the
  game's price per 1,000; the Bulk and Pallet rows show "Bulk" / "Pallet", the good picked (or "Choose...") and an
  arrow.
- **FORM-023** A number typed into the form, the Approve window or the trade and wizard boxes is read the same way
  everywhere: spaces and apostrophes are dropped; a comma followed by exactly three digits separates thousands
  ("2,500" is 2500, "1,234,567" is 1234567, "1,234.5" is 1234.5); a comma followed by any other number of digits is a
  decimal comma ("1,5" is 1.5, "12,25" is 12.25); anything else that isn't a number (a second decimal point or comma,
  a comma with no digit after it, letters) is no number.
- **FORM-024** The form's discount box is read like the Approve window's (FORM-052): empty is 0, and besides what
  FORM-023 allows it may have a percent sign ("5 %" and "5%" are 5). A discount that is no number is refused with
  `uwm_error_badDiscount` (FORM-020); it is never read as 0.

## Confirm steps
- **FORM-030** A bill goes straight to the confirm box; a request first asks for the buyer's electricity productions;
  a sell order goes to its confirm box; a buy order of electricity first asks for the productions.
- **FORM-031** The confirm box of an invoice lists: buy from / sell to, the amount and total (or "All in stock when
  paid"), the price, the discount lines, the repeat, reserved, the number of productions, then "Send this bill?" or
  "Send this order?".
- **FORM-032** Yes sends the invoice (seller, buyer, good, amount mode, liters, price, discount, pallet flag and size,
  repeat) and the chosen productions; No sends nothing.
- **FORM-033** The confirm box of a standing order lists the kind and good, amount and total, price, discount, number
  of productions, what is held, then "Post this standing order?"; Yes posts it with kind, good, liters, price, discount
  and pallet flag and size.
- **FORM-034** The productions list shows "Done (<n> picked)" and every electricity user of the farm marked with its
  place in the order picked ("[1] ", "[  ] " when not picked); picking toggles it (at most 32); Done with none picked
  says `uwm_error_noTargets`, and a farm without such productions is told so at once.
- ~~**FORM-035**~~ Retired in 1.0.0.4: the question whether to reserve goods that use neither electricity nor the
  depot is gone (every good the mod trades is electricity or uses the depot, so it never came up). The buyer of depot
  goods goes straight on to the confirm box; the buyer of electricity picks the productions (FORM-034).

## Accepting
- **FORM-040** Accept on an invoice the farm buys asks for its productions (electricity) and shows the confirm box with
  "Accept and pay?"; the seller approving a request gets the Approve window; any other accept shows "Accept this
  order?". Yes sends the accept with the buyer's reserve and productions.

## Approve window
- **FORM-050** The Approve window shows who asked, the goods with amount and repeat, the pickup point, the price and
  "<buyer> pays you"; the discount box starts with the request's discount (empty without).
- **FORM-051** The totals show the subtotal "<amount> at <price>", "Your discount <percent> %" with the money off, the
  total, and the note that the buyer sees "<percent> % off"; "all in stock" shows no total; an invalid discount shows
  `uwm_error_badDiscount`.
- **FORM-052** The discount may be empty (0), and may have spaces, commas, apostrophes (FORM-023: "1,5" is 1.5 %) and a
  percent sign; it must be from 0 to under 100. The form's discount box reads it the same way (FORM-024).
- **FORM-053** Approve with a valid discount closes the window and accepts with that discount; an invalid one shows a
  message. Decline closes the window and declines; Back only closes.

## Trading on a standing order
- ~~**FORM-060**~~ Retired in 1.0.0.3, replaced by FORM-063 and FORM-064 (selling suggested storage stock for a
  pallet buy order, and the prompt showed the suggestion instead of the free stock).
- **FORM-061** An amount of 0 or less, or more than is left, is refused with a message; buying electricity then asks for
  the productions.
- **FORM-062** The confirm box reads "Buy <amount> of <good> from <farm> for <money>" or "Sell ... to ...", then the
  confirm text for depot goods or electricity; Yes sends the trade with the amount (and the productions when buying).
- **FORM-063** The amount box suggests the most the farm can trade, rounded down: what is left (buying), or the smaller
  of what is left and the farm's free stock for the order (selling). That free stock is what the server checks
  (ORD-013): on a pallet buy order the farm's pallet stock of the good (PAL-003), otherwise its free stock in storage
  (GOODS-013), rounded down.
- **FORM-064** The prompt shows what is left and the price; when selling, it adds "You have <amount> free in stock"
  with the farm's whole free stock for the order (FORM-063), even when that is more than is left.

## The older step-by-step wizard
- **FORM-070** The step-by-step wizard (sell or buy, farm, good, amount, price, repeat, buyer's choices, confirm) and its
  standing order version (kind, good, amount with the free stock suggested for a sell order, price) still build the
  same requests; the page no longer opens them.
