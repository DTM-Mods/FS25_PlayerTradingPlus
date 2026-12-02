# Multiplayer (NET)
The server keeps every invoice, standing order and membership and runs every rule; players send requests and get the
answer, and every client gets a copy of the whole state after each change.

## Requests and answers
- **NET-001** On a client a request goes to the server as a request event; on the server (host, dedicated server or
  singleplayer) it runs at once for the local player and the answer shows right away.
- **NET-002** A request event carries the action, the invoice id, the invoice (when one is sent), reserve, the admin
  flag, the standing order id, the amount, the discount (-1 on the wire for none, read back as none), the standing
  order (when one is sent) and up to 32 chosen productions as network objects; reading it back gives the same data.
- **NET-003** The server turns the chosen productions into its own unique ids (a client's ids differ from the
  server's); productions that can't give one are left out.
- **NET-004** The server runs a request for the user behind the connection and answers that connection with a result
  event (OK or not, and the result key). A request event that reaches a client, or a server without a manager, does
  nothing.
- **NET-005** A result event carries OK and the key; a client shows it (MSG-030) when it comes from the server.
- **NET-006** On a client the manager refuses to run requests (`uwm_error_notServer`) and doesn't run days, months,
  offers, pallets or syncs.

## The state on clients
- **NET-010** The sync sends the next invoice number, every invoice, the "more than one depot" setting, every membership
  (farm, state, debt, missed months, suspended, rejoin wait), the next order number and every standing order; a client
  replaces its copy with it and redraws the page.
- **NET-011** A joining player gets the whole state when the game sends it its first state.
- **NET-012** A client that has no manager yet still reads the whole sync, so the stream stays intact.
- **NET-013** An invoice travels with all its fields (numbers, farms, good, amount mode, liters, price, discount,
  reserve, repeat, up to 32 productions, state, days, owed, depot, collected and refunded liters, money, refund,
  hidden flags, problem text, order number, prepaid, pallet flag and size), in a fixed order.
- **NET-014** A standing order travels with all its fields (number, farm, kind, good, liters, left, depot liters,
  pallet flag and size, price, discount, productions, state, days, deals, traded liters, money).

## When the sync goes out
- **NET-020** After a change the server syncs on its next update. Liters collected at the depot (PICK-014) sync at
  most once a second: they go out when 1 second has passed since the last sync.
- **NET-021** Before each sync the history is trimmed (SAVE-020), and the page on the server redraws too.

## Notifications
- **NET-030** A message for a farm goes from the server to every client (farm, text key, farm name, detail, good); the
  host or singleplayer player also sees it locally; a client never sends one.
- **NET-031** A depot placed or removed on a client redraws the page; on the server it starts a sync.
