# Specs

What Player Trading+ must do, as numbered requirements. The offline tests in `tests/` name the IDs they check;
`spec_coverage.py` lists the requirements no test covers (DTM-Mods/.github, `ci/README.md`, section "Specs"). Run
the tests with `python tests/run_all.py` and the check with `python ../.github/ci/spec_coverage.py --strict` from the
mod's folder; the CI build runs both (`spec-check: strict` in `.github/workflows/build.yml`).

New work starts here: change the spec first, then the code and the tests. A requirement that is dropped is
struck through and stays (`~~**INV-012**~~ Retired in 1.2.0.0, replaced by INV-031.`); its number is never used again.

| File | Area | IDs |
|------|------|-----|
| [package.md](package.md) | modDesc.xml, the files that ship, startup and the game hooks | `MOD-` |
| [depot.md](depot.md) | The Community Depot placeable: store data, model, placing rule, office door, pickups, pallet pad | `DEPOT-` |
| [membership.md](membership.md) | Depot membership, the shared upkeep, debts, suspension and who may trade | `MEMB-` |
| [invoices.md](invoices.md) | Invoices: who may act, bills and requests, accepting, paying, ending, deleting, standing contracts | `INV-` |
| [standing.md](standing.md) | Standing buy and sell orders on the market and the deals made on them | `ORD-` |
| [goods.md](goods.md) | What can be traded, the farms' storages, goods waiting in the depot, reservations | `GOODS-` |
| [pickup.md](pickup.md) | Collecting paid goods at the depot's load triggers | `PICK-` |
| [pallets.md](pallets.md) | Pallet goods: the seller's pallets and new pallets on the pallet pad | `PAL-` |
| [multiplayer.md](multiplayer.md) | Requests, answers, the sync to clients and the network streams | `NET-` |
| [savegame.md](savegame.md) | What is saved with the savegame and how it is read back | `SAVE-` |
| [messages.md](messages.md) | Notifications, request results, number formats and the finance page rows | `MSG-` |
| [page.md](page.md) | The Player Trading+ page in the ESC menu: tabs, cards, buttons, Details, the depot header | `PAGE-` |
| [form.md](form.md) | The PT+ CO-OP window, the form, the confirm steps, trading on a standing order, the Approve window | `FORM-` |

Tags at the end of a requirement: `[manual]` only checkable in the game (no test needed), `[todo]` planned, not built.

Written in American English, like everything the player reads (color, center, plow; cover crop, not `catch crop`):
the spec check reports British spellings and terms.
