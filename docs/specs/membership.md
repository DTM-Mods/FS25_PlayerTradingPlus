# Depot membership (MEMB)
Who may trade: every farm that doesn't own a depot is offered membership; members and the depot owners share the
depots' upkeep equally, taken every day. A member that can't pay builds up a debt and is suspended after two months
that end in debt. Everything here runs on the server; the state is synced to clients (NET-030).

## Who may trade
- **MEMB-001** With no depot on the map nobody can trade: requests are refused with `uwm_error_noDepot`.
- **MEMB-002** A farm takes part when it owns a placed depot or is a member; a farm that does neither is refused with
  `uwm_error_notMember`.
- **MEMB-003** A suspended member is refused with `uwm_error_suspended`; a farm that owns a depot is never suspended.
- **MEMB-004** A trade with another farm that doesn't take part or is suspended is refused with
  `uwm_error_otherNotMember`.

## Offers
- **MEMB-010** Every 2 seconds, while a depot stands on the map, every farm (not the spectators) that owns no depot and
  has no membership entry gets an offer and the message `uwm_notify_depotOffer` with its daily share after joining.
- **MEMB-011** Membership entries of farms that no longer exist are dropped.
- **MEMB-012** After a depot is placed or removed, the next server update checks the offers at once.
- **MEMB-013** The farm manager answers an offer: Yes makes the farm a member and tells every depot owner
  `uwm_notify_depotJoined` with the farm's name; No marks it as declined. Results `uwm_result_joined` /
  `uwm_result_notJoined`; without an open offer `uwm_error_noOffer`, without a depot `uwm_error_noDepot`.
- **MEMB-014** A farm that declined (or left and waited) asks again and gets a new offer with the message
  `uwm_notify_depotOffer` (`uwm_result_requested`). Refused without a depot (`uwm_error_noDepot`), when it already takes
  part (`uwm_error_alreadyMember`), when an offer is open (`uwm_error_offerOpen`) or while it waits to rejoin
  (`uwm_error_rejoinWait`).

## Leaving
- **MEMB-020** A member that owns no depot can leave (`uwm_result_left`); anyone else is refused with
  `uwm_error_notMember`.
- **MEMB-021** On leaving, a debt of 0.50 or more is taken from the farm's account at once, even into the red, paid to
  the depot owners, and the farm is told `uwm_notify_depotDebtTaken` with the amount.
- **MEMB-022** After leaving the farm owes nothing, is not suspended, counts as declined and can't ask to rejoin for 6
  months; every depot owner is told `uwm_notify_depotLeft` with the farm's name.

## Upkeep shares and debts
- **MEMB-030** The daily share is the daily upkeep of all depots owned by farms (not spectators) divided by the number
  of farms taking part (each owner once, plus every member); for a farm not taking part it is what the share would be
  after it joins; 0 when nobody takes part.
- **MEMB-031** Every in-game day each member that owns no depot pays the share to the depot owners, split by each
  owner's part of the upkeep, as depot upkeep expense and income. A member whose balance is below the share pays
  nothing: the share is added to its debt and it is told `uwm_notify_depotUnpaid` with the whole debt. With no upkeep
  nothing is charged.
- **MEMB-032** At every month's end each member with a debt of 0.50 or more counts one more missed month: on the second
  in a row it is suspended and told `uwm_notify_depotSuspended`, otherwise `uwm_notify_depotArrears`, each with the debt.
  A member without debt starts counting again from 0.
- **MEMB-033** At every month's end the rejoin wait of every farm that left counts down by one.
- **MEMB-034** The farm manager pays the debt in full (`uwm_result_arrearsPaid`): it goes to the depot owners, the
  missed months reset and the suspension lifts. Refused with no debt (`uwm_error_noArrears`) or not enough money
  (`uwm_error_noMoney`). With no depot left the debt is just cleared.

## Messages and the admin setting
- **MEMB-040** Depot messages name the depot owners: their farm names, sorted by farm id, joined with ", ". Messages
  for no farm or the spectators are not sent.
- **MEMB-050** Only the server admin (the master user; in singleplayer the player) switches "more than one depot on the
  map" on or off (`uwm_result_multipleOn` / `uwm_result_multipleOff`); others get `uwm_error_notAdmin`.
