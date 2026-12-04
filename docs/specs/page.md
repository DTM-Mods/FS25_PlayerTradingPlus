# The Player Trading+ page (PAGE)
The page in the ESC menu where a farm sees its invoices and standing orders and acts on them. Tabs: INCOMING, OUTGOING
and STANDING ORDERS (sub-tabs MARKET, MY ORDERS, MY DEALS). The header shows the farm's depot status and balance, the
footer the buttons for the selected card. Every player sees the page; only the farm manager gets the trade buttons.

## Adding the page
- **PAGE-001** The page is added to the ESC menu once, right after the finances page (at the end when there is none),
  with the tab icon `gui/uwm_tabIcon.dds` (the whole 256 x 256 image); when the menu can't take new pages a warning is
  logged and no page is added.
- **PAGE-002** The tab shows only while a depot stands on the map.
- **PAGE-003** The depot's office door opens the ESC menu on this page.
- **PAGE-004** Tabs, sub-tabs, empty-list texts and the header icon get their texts and image when the page is set up.
- **PAGE-005** The page's layout, cards and colors look right and fit the screen. [manual]

## What goes in which list
- **PAGE-010** INCOMING lists the farm's invoices another farm sent, OUTGOING the ones it sent, MY DEALS its deals on
  standing orders (open deals: the running ones); invoices the farm deleted are left out.
- **PAGE-011** MARKET lists other farms' open standing orders, MY ORDERS all of the farm's own.
- **PAGE-012** Invoices sort waiting first, then running, then finished, newest first in each; standing orders open
  first, newest first.
- **PAGE-013** Opening a tab shows its list (MARKET: the market and the open deals; MY ORDERS and MY DEALS: the board
  list), clears the selection and selects the first card; after the lists change the same invoice or order stays
  selected when it is still there.
- **PAGE-014** The tab buttons read "<tab>  <count>": the number of incoming invoices, outgoing invoices and own
  standing orders.
- **PAGE-015** Each list that is empty shows its empty text (`uwm_empty_invoices`, `uwm_empty_market`,
  `uwm_empty_openDeals`, `uwm_empty_myOrders`, `uwm_empty_myDeals`).
- **PAGE-016** Picking a card in the list that is shown makes it the selection and sets the buttons for it (PAGE-050); a
  pick in a list that isn't shown changes nothing.

## Invoice texts
- **PAGE-020** Invoice numbers read "UWM-001", standing order numbers "SO-001", days "Day <n>".
- **PAGE-021** The price reads "<money> / 1,000 l", for electricity "<money> / 1,000 kWh"; the repeat reads
  "One-off", "Every day" or "Every week".
- **PAGE-022** The description reads "<good>, <amount> (you buy)" or "(you sell)", the amount "All in stock" for "all in
  stock" invoices, plus ", -<percent> %" with a discount.
- **PAGE-023** The amount is the price of the set amount; for "all in stock" what was paid so far, or "-" before
  anything was paid.
- **PAGE-024** The status reads "Waiting" (or "Waiting for you" for the farm that answers); running: "<amount>
  delivered" for electricity, "<amount> to collect" while more than 0.5 liters are owed, else "Active"; finished:
  "Done", "Declined" or "Ended" with the collected amount when there is one; followed by "reserved" (unless done),
  "<money> refunded" and the problem text of a running invoice, joined by ", ".
- **PAGE-025** The status color of an invoice's table row (the page's older layout: the script still builds the rows,
  the page draws cards, PAGE-029): orange when waiting for this farm (none when it sent it); running: orange with a
  problem or liters to collect, else green; finished: gray.
- **PAGE-026** An invoice card has the good's icon, the title "<good>  -  <amount>" ("... on pallets" for pallet
  goods), a line with the number, "from <farm>" / "to <farm>", the day, the repeat, "<percent> % off" with a discount
  and the pickup point for depot goods, the status and the amount.
- **PAGE-027** The card's status color: light green when waiting for this farm, gray when this farm sent it; running:
  orange with a problem or liters to collect, else blue; finished: dim.
- **PAGE-028** The goods icons are power (electricity), slurry, manure, pallet (pallet goods) and bulk (everything
  else), cells of the mod's image sheet `gui/uwm_ui.dds` (64 x 64 cells, 8 per row).
- **PAGE-029** The lists draw cards: INCOMING, OUTGOING, MY DEALS and the open deals invoice cards (PAGE-026), MARKET
  and MY ORDERS standing order cards (PAGE-043); a card gets its icon, title, line, status in its status color and
  amount.

## Summary cards
- **PAGE-030** The four summary cards show: invoices waiting for this farm's answer, this farm's running invoices, the
  liters at the depot for this farm to collect, and the liters in the depot for this farm's sales (its invoices as the
  seller and its standing orders: for sale, or sold and not collected yet); with their texts.

## Standing order texts
The rows of PAGE-040 to PAGE-042 are the table layout the page had before its cards: the script still builds them, the
page draws cards (PAGE-029).

- **PAGE-040** A market row reads farm, "For sale" / "Wanted", good, left, of, price and what is held ("Stock" /
  "Money"); green for sell orders, orange for buy orders.
- **PAGE-041** A MY ORDERS row reads number, kind, good, left ("-" when finished), of, deals, price and "Open",
  "Complete" or "Withdrawn"; green when open, gray when complete, orange when withdrawn.
- **PAGE-042** A MY DEALS row reads number, day, other farm, good, liters, amount, "Bought" / "Sold" and the status; an
  open deal row reads other farm, good, liters, amount and the liters to collect ("(buyer)" added for the seller, "-"
  for electricity).
- **PAGE-043** A standing order card shows the good's icon, the title "<good>  -  <left> of <total> left" (0 left when
  finished), a line with the number and, for the farm's own order, the kind and "<n> deals", for another farm's order
  the farm and what is held, then the discount and pickup point; the price as the amount.
- **PAGE-044** The card's status: own order "Open" (light green), "Complete" (dim), "Withdrawn" (orange); another farm's
  order "For sale" (light green) or "Wanted" (blue).

## Buttons
- **PAGE-050** The buttons for a selected card (farm manager only): an invoice waiting for this farm: "Accept and pay"
  (buyer) or "Accept", and "Decline"; one it sent: "Withdraw"; running: "End and refund"; finished: "Delete". Another
  farm's open order: "Buy" or "Sell to them"; own open order: "Withdraw"; own finished order: "Delete".
- **PAGE-051** The footer always has Back; "New" for the farm manager; with a selection the main action, "Details" (for
  everyone) and the second action; "Depot" when it has options; "Delete finished" for the farm manager on INCOMING and
  OUTGOING when the farm has finished invoices or orders.
- **PAGE-052** The "Delete finished" box shows the number of finished invoices and orders on INCOMING and OUTGOING for
  the farm manager, dimmed when there are none.
- **PAGE-053** "New" opens the PT+ CO-OP window; the main action opens the trade on a standing order (FORM-060) or the
  accept steps for an invoice (FORM-040).
- **PAGE-054** Decline, Withdraw and End ask first (`uwm_confirm_decline`, `uwm_confirm_withdraw`, `uwm_confirm_end`,
  for electricity `uwm_confirm_endContract`) and then send the request; withdrawing a standing order asks with the
  money held (buy order) or the offer text (sell order).
- **PAGE-055** Delete asks "Just this one" or "Everything finished (<n>)"; the second asks once more and clears the
  history (INV-046). "Delete finished" asks with the number and clears the history.
- **PAGE-056** Every callback named in the page's and dialogs' GUI XML exists in their scripts.
- **PAGE-057** That question names both kinds it clears: "Delete all <n> finished invoices and standing orders from your
  history?", where n counts the farm's finished invoices and its own finished standing orders (PAGE-052).

## Details
- **PAGE-060** An invoice's Details list: number and good, seller, buyer, the standing order it came from; ordered,
  price, discount and what is paid, repeat, reserved; delivered (electricity) or paid for, collected, still to collect
  and not collected, refunded; what the buyer paid, the refund and what the seller got; a note when the seller had less
  electricity than ordered; status, day sent and day finished.
- **PAGE-061** The discount lines read, for the seller, "Discount: <percent> % (-<money>)" and "Buyer pays: <money>",
  for the buyer "Discount: <percent> % (you save <money>)" and "You pay: <money>"; for a set amount from its price,
  for "all in stock" from what was paid.
- **PAGE-062** A standing order's Details list: number and good, who sells or wants it, total, price, discount, left,
  traded amount and deals, money, the stock or money held while open, status, day posted and day finished.
- **PAGE-063** Details shows the selected invoice's or standing order's Details text in the game's info box.

## Depot header and button
- **PAGE-070** The header shows the farm's depot status: no depot; nothing for the spectators; owner with the share;
  offer on its way; offered with the share; left with the months to wait; declined; suspended with the debt; member
  with the share and the debt; member with the share.
- **PAGE-071** The Depot button of a farm manager whose farm owns no depot offers: join (with the share) and don't join
  for an open offer; ask to join after declining when there is no wait; leave (with the 6 months) for a member; pay
  what it owes when it owes 0.50 or more. The server admin also gets the "more than one depot" switch.
- **PAGE-072** Leaving asks first with the 6 months; every other Depot option sends its request at once.
- **PAGE-073** The player is the admin in singleplayer, on the server, or as the master user.
- **PAGE-074** The header shows the farm's balance (updated when money changes) and whether the player is the farm
  manager.
- **PAGE-075** While the page is open it redraws whenever the invoices, standing orders or memberships change and
  updates the balance when money changes; closing the page stops both.
