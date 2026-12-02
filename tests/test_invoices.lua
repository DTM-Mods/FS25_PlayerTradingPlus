-- Invoices: who may act, sending, accepting, paying, ending, contracts (docs/specs/invoices.md)
local ok, key, i

-- INV-001 / INV-002: the acting farm
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
ok, key = send(77, {})
check("INV-001 a player without a farm: uwm_error_noFarm", not ok and key == "uwm_error_noFarm", key)
farms[0] = {farmId = 0, name = "Spectators", money = 0, managers = {[5] = true}}
ok, key = send(5, {seller = 0, buyer = 2})
farms[0] = nil
check("INV-001 the spectator farm: uwm_error_noFarm", not ok and key == "uwm_error_noFarm", key)
farms[1].members = {[11] = true}
ok, key = send(11, {})
check("INV-002 multiplayer: a farm member who isn't the manager is refused", not ok and key == "uwm_error_notManager", key)
world({singleplayer = true})
silo(1, {[FT.LIQUIDMANURE] = 50000})
farms[1].members = {[11] = true}
ok, key = send(11, {})
check("INV-002 singleplayer: the player always may", ok and key == "uwm_result_billSent", key)

-- INV-003 / INV-004
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
LOG = {}
ok, key, i = send(10, {liters = 100})
check("INV-004 every request is logged", logHas("[PlayerTradingPlus] request 1 by user 10 (invoice new, 0 target(s)): OK uwm_result_billSent"),
    table.concat(LOG, " | "))
ok, key = req(20, A.ACCEPT, {invoiceId = 999})
check("INV-003 unknown invoice", not ok and key == "uwm_error_unknownInvoice", key)
check("INV-004 a refused request is logged with its key", logHas("request 2 by user 20 (invoice 999, 0 target(s)): REFUSED uwm_error_unknownInvoice"))
ok, key = req(30, A.DECLINE, {invoiceId = i.id})
check("INV-003 another farm's invoice: uwm_error_notYours", not ok and key == "uwm_error_notYours", key)
ok, key = req(20, 99, {invoiceId = i.id})
check("INV-003 unknown action: uwm_error_unknownAction", not ok and key == "uwm_error_unknownAction", key)

-- INV-010 .. INV-013: what may be sent
ok, key = send(10, {seller = 2, buyer = 3})
check("INV-010 neither seller nor buyer: uwm_error_badFarm", not ok and key == "uwm_error_badFarm", key)
ok, key = send(10, {seller = 1, buyer = 1})
check("INV-010 both: uwm_error_badFarm", not ok and key == "uwm_error_badFarm", key)
ok, key = send(10, {seller = 1, buyer = 9})
check("INV-010 a farm that doesn't exist: uwm_error_badFarm", not ok and key == "uwm_error_badFarm", key)
ok, key = send(20, {seller = 0, buyer = 2})
check("INV-010 the spectators: uwm_error_badFarm", not ok and key == "uwm_error_badFarm", key)
ok, key = send(10, {ft = FT.GOATMILK})
check("INV-011 a good that can't be traded: uwm_error_badGood", not ok and key == "uwm_error_badGood", key)
ok, key = send(10, {ft = FT.UNKNOWN})
check("INV-011 the unknown fill type: uwm_error_badGood", not ok and key == "uwm_error_badGood", key)
ok, key = send(10, {liters = 0})
check("INV-012 a set amount of 0: uwm_error_badAmount", not ok and key == "uwm_error_badAmount", key)
ok, key = send(10, {price = -1})
check("INV-012 a price below 0: uwm_error_badPrice", not ok and key == "uwm_error_badPrice", key)
ok, key = send(10, {price = 0 / 0})
check("INV-012 a price that is no number: uwm_error_badPrice", not ok and key == "uwm_error_badPrice", key)
ok, key = send(10, {rep = 3})
check("INV-012 a repeat of 3 days: uwm_error_badRepeat", not ok and key == "uwm_error_badRepeat", key)
ok, key = send(10, {price = 0, rep = UWMInvoice.REPEAT_WEEKLY})
check("INV-012 price 0 and weekly are fine", ok, key)
ok, key = send(10, {discount = 100})
check("INV-013 a discount of 100: uwm_error_badDiscount", not ok and key == "uwm_error_badDiscount", key)
ok, key = send(10, {discount = -1})
check("INV-013 a discount below 0: uwm_error_badDiscount", not ok and key == "uwm_error_badDiscount", key)
ok, key, i = send(10, {discount = 99.5})
check("INV-013 a bill with 99.5 %", ok and i.discountPercent == 99.5, key)

-- INV-014
M.members[2].state = UWMManager.MEMBER.DECLINED
ok, key = send(10, {})
check("INV-014 the other farm must take part", not ok and key == "uwm_error_otherNotMember", key)
M.members[2].state = UWMManager.MEMBER.MEMBER
M.members[2].suspended = true
ok, key = send(20, {seller = 1, buyer = 2})
check("INV-014 a suspended farm can't send", not ok and key == "uwm_error_suspended", key)
M.members[2].suspended = false

-- INV-015 / INV-016: the new invoice
world({day = 17})
silo(1, {[FT.LIQUIDMANURE] = 50000})
M.nextId = 41
ok, key, i = send(20, {all = true, liters = 500, reserve = true, size = 3000}, {"p9"})
check("INV-015 the next free number, waiting, sent today", ok and i.id == 41 and i.state == S.PENDING and i.createdDay == 17 and M.nextId == 42)
check("INV-015 'all in stock' stores 0 liters, pallet size 3000 -> 1000", i.liters == 0 and i.palletSize == 1000 and i.creatorFarmId == 2)
check("INV-016 a request stores the buyer's reserve and productions", i.reserve == true and #i.targets == 1 and i.targets[1] == "p9")
ok, key, i = send(20, {ft = FT.ELECTRICCHARGE, reserve = true}, {"p9"})
check("INV-016 never reserve on electricity", ok and i.reserve == false and i.targets[1] == "p9", key)
ok, key, i = send(10, {reserve = true}, {"p9"})
check("INV-016 a bill stores no buyer's choices", ok and i.reserve == false and #i.targets == 0, key)

-- INV-017 / INV-018
world()
local s1 = silo(1, {[FT.LIQUIDMANURE] = 50000})
UWMManager.DEPOT_CAPACITY = 1000
ok, key = send(10, {liters = 2000})
UWMManager.DEPOT_CAPACITY = 100000000
check("INV-017 the depot is full: nothing sent, nothing moved", not ok and key == "uwm_error_depotFull" and #M.invoices == 0
    and near(s1:getFillLevel(FT.LIQUIDMANURE), 50000), key)
ok, key, i = send(10, {all = true})
check("INV-017 'all in stock' bills move nothing yet", ok and i.depotLiters == 0 and near(s1:getFillLevel(FT.LIQUIDMANURE), 50000))
clearEvents()
ok, key, i = send(10, {liters = 100})
check("INV-018 a bill: the buyer is told, the seller gets uwm_result_billSent", ok and key == "uwm_result_billSent"
    and notes(2, "uwm_notify_newBill")[1] ~= nil and notes(2, "uwm_notify_newBill")[1].farmName == "Farm1")
ok, key, i = send(20, {liters = 100})
check("INV-018 a request: the seller is told, uwm_result_orderSent", ok and key == "uwm_result_orderSent" and notes(1, "uwm_notify_newOrder")[1] ~= nil)

-- INV-020 .. INV-026: accepting
world({day = 5})
local store = silo(1, {[FT.LIQUIDMANURE] = 50000})
ok, key, i = send(20, {liters = 1000, price = 100, rep = UWMInvoice.REPEAT_WEEKLY})
M.members[2].state = UWMManager.MEMBER.DECLINED
ok, key = req(10, A.ACCEPT, {invoiceId = i.id})
check("INV-021 accepting needs both farms to take part", not ok and key == "uwm_error_otherNotMember" and i.state == S.PENDING, key)
M.members[2].state = UWMManager.MEMBER.MEMBER
clearEvents()
ok, key = req(10, A.ACCEPT, {invoiceId = i.id})
check("INV-026 accepted: running, result uwm_result_accepted", ok and key == "uwm_result_accepted" and i.state == S.ACTIVE, key)
check("INV-026 the next period is today + 7", i.nextPeriodDay == 12, i.nextPeriodDay)
check("INV-026 the sender (the buyer) is told uwm_notify_accepted", notes(2, "uwm_notify_accepted")[1] ~= nil and #notes(1, "uwm_notify_accepted") == 0)
ok, key = req(10, A.ACCEPT, {invoiceId = i.id})
check("INV-020 a running invoice can't be accepted again", not ok and key == "uwm_error_notPending", key)
ok, key, i = send(20, {liters = 1000, price = 10})
ok, key = req(10, A.ACCEPT, {invoiceId = i.id, discountPercent = nil})
check("INV-022 no discount given keeps the invoice's (0)", ok and i.discountPercent == 0, key)
-- the buyer accepting a bill
ok, key, i = send(10, {liters = 1000, price = 10})
ok, key = req(20, A.ACCEPT, {invoiceId = i.id, reserve = true, targets = {"x"}, discountPercent = 50})
check("INV-023 the buyer sets reserve and productions; a buyer's discount is ignored", ok and i.reserve == true and i.targets[1] == "x"
    and i.discountPercent == 0, key)
ok, key, i = send(10, {liters = 1000, price = 10})
local before = i.targets
ok = req(20, A.ACCEPT, {invoiceId = i.id, reserve = false})
check("INV-023 no productions given keeps the invoice's", ok and i.targets == before and i.reserve == false)
-- INV-024 / INV-025
world()
powerPlant(1, 5000)
local user = powerUser(2, 0, 10000)
ok, key, i = send(10, {ft = FT.ELECTRICCHARGE, liters = 1000, price = 100})
ok, key = req(20, A.ACCEPT, {invoiceId = i.id, targets = {"nothing"}})
check("INV-024 electricity without a production found: uwm_error_noTargets", not ok and key == "uwm_error_noTargets" and i.state == S.PENDING, key)
check("INV-025 ... and the buyer's choices are not kept", #i.targets == 0)
world()
silo(1, {[FT.LIQUIDMANURE] = 500})
ok, key, i = send(20, {liters = 1000, price = 10})
clearEvents()
ok, key = req(10, A.ACCEPT, {invoiceId = i.id, discountPercent = 20})
check("INV-025 a failed first period: still waiting, old discount, no money, the reason as result", not ok and key == "uwm_error_noStock"
    and i.state == S.PENDING and i.discountPercent == 0 and #MONEY == 0 and #notes(2, "uwm_notify_accepted") == 0, key)

-- INV-030: electricity
world()
local plant = powerPlant(1, 5000)
user = powerUser(2, 0, 3000)
local user2 = powerUser(2, 0, 3000, "Mill")
farms[2].money = 400
ok, key, i = send(20, {ft = FT.ELECTRICCHARGE, all = true, price = 100}, {user2.uid, user.uid})
ok, key = req(10, A.ACCEPT, {invoiceId = i.id})
check("INV-030 cut to what the buyer's balance pays for: 400 / 100 * 1000 = 4000", ok and near(i.totalLiters, 4000) and near(farms[2].money, 0), i.totalLiters)
check("INV-030 the productions fill in the order chosen", near(storeOf(user2):getFillLevel(FT.ELECTRICCHARGE), 3000)
    and near(storeOf(user):getFillLevel(FT.ELECTRICCHARGE), 1000) and near(storeOf(plant):getFillLevel(FT.ELECTRICCHARGE), 1000))
check("INV-035 one-off electricity is done at once", i.state == S.DONE and i.finishedDay == 1)
ok, key, i = send(20, {ft = FT.ELECTRICCHARGE, liters = 100, price = 100}, {user.uid})
ok, key = req(10, A.ACCEPT, {invoiceId = i.id})
check("INV-030 no money left: uwm_error_noMoney", not ok and key == "uwm_error_noMoney", key)
farms[2].money = 10000
storeOf(plant).fillLevels[FT.ELECTRICCHARGE] = 0
ok, key = req(10, A.ACCEPT, {invoiceId = i.id})
check("INV-030 no stock: uwm_error_noStock", not ok and key == "uwm_error_noStock", key)
storeOf(plant).fillLevels[FT.ELECTRICCHARGE] = 5000
storeOf(user).fillLevels[FT.ELECTRICCHARGE] = 3000
ok, key = req(10, A.ACCEPT, {invoiceId = i.id})
check("INV-030 no room: uwm_error_noSpace", not ok and key == "uwm_error_noSpace", key)
-- what didn't fit goes back to the seller
world()
plant = powerPlant(1, 5000)
user = powerUser(2, 0, 3000)
ok, key, i = send(20, {ft = FT.ELECTRICCHARGE, liters = 2000, price = 100}, {user.uid})
local putElectricity = UWMStock.putElectricity
UWMStock.putElectricity = function(invoice, liters) return putElectricity(invoice, liters / 2) end
ok, key = req(10, A.ACCEPT, {invoiceId = i.id})
UWMStock.putElectricity = putElectricity
check("INV-030 only 1000 of 2000 arrived: 1000 back to the seller, 1000 paid", ok and near(storeOf(plant):getFillLevel(FT.ELECTRICCHARGE), 4000)
    and near(i.totalLiters, 1000) and near(farms[2].money, 9900), storeOf(plant):getFillLevel(FT.ELECTRICCHARGE))

-- INV-031: the storage gives less than it showed
world()
local stingy = newStorage({[FT.LIQUIDMANURE] = 1000})
function stingy:setFillLevel(l, ft) self.fillLevels[ft] = math.max(l, self.fillLevels[ft] - 600) end
add(newPlaceable(1, "spec_silo", {storages = {stingy}}))
ok, key, i = send(20, {liters = 1000, price = 100})
ok, key = req(10, A.ACCEPT, {invoiceId = i.id})
check("INV-031 only what arrived is billed: 600 l, 60", ok and near(i.owedLiters, 600) and near(i.depotLiters, 600)
    and near(farms[2].money, 9940), i.owedLiters)
-- pallets: "all in stock" counts the seller's pallets
world()
UWMDepot.getPalletSpawner = function() return nil end
newPallet(1, FT.HONEY, 700)
newPallet(1, FT.HONEY, 300)
ok, key, i = send(20, {ft = FT.HONEY, all = true, pallet = true, price = 1000})
ok, key = req(10, A.ACCEPT, {invoiceId = i.id})
check("INV-031 pallet goods 'all in stock' = the seller's pallets (1000 l)", ok and near(i.owedLiters, 1000) and near(farms[2].money, 9000), i.owedLiters)
check("INV-031 the paid pallet goods are queued for the pad", near(UWMPallets.getQueued(i), 1000))

-- INV-032 / INV-033: price and money
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
ok, key, i = send(10, {liters = 2000, price = 40, discount = 12.5})
check("INV-032 2000 l at 40 less 12.5 % = 70", near(i:getPrice(2000), 70) and near(i:getFullPrice(2000), 80) and near(i:getDiscount(2000), 10))
clearEvents()
req(20, A.ACCEPT, {invoiceId = i.id})
check("INV-033 the buyer pays 70 as trade purchases, the seller gets 70 as trade sales", #MONEY == 2 and near(MONEY[1].amount, -70)
    and MONEY[1].farmId == 2 and MONEY[1].moneyType == MoneyType.UWM_EXPENSE and near(MONEY[2].amount, 70) and MONEY[2].farmId == 1
    and MONEY[2].moneyType == MoneyType.UWM_INCOME and near(i.totalMoney, 70))
clearEvents()
req(10, A.CANCEL, {invoiceId = i.id})
check("INV-033 a refund goes the other way round", #MONEY == 2 and near(MONEY[1].amount, 70) and MONEY[1].farmId == 2
    and MONEY[1].moneyType == MoneyType.UWM_INCOME and near(MONEY[2].amount, -70) and MONEY[2].moneyType == MoneyType.UWM_EXPENSE
    and near(i.totalMoney, 0) and near(i.totalRefund, 70))
ok, key, i = send(10, {liters = 1, price = 0.001})
clearEvents()
req(20, A.ACCEPT, {invoiceId = i.id})
check("INV-033 under half a cent is not booked", i.state == S.ACTIVE and #MONEY == 0)
ok, key, i = send(10, {liters = 1, price = 10})
clearEvents()
req(20, A.ACCEPT, {invoiceId = i.id})
check("INV-033 one cent is booked", #MONEY == 2 and near(MONEY[2].amount, 0.01, 0.0001) and near(i.totalMoney, 0.01, 0.0001))
i = UWMInvoice.new()
i.sellerFarmId, i.buyerFarmId, i.prepaid = 1, 2, true
clearEvents()
M:transferMoney(i, 50)
check("INV-033 prepaid: only the seller is booked", #MONEY == 1 and MONEY[1].farmId == 1 and near(MONEY[1].amount, 50))
M:transferMoney(i, -20)
check("INV-033 a prepaid refund still charges the seller and pays the buyer", #MONEY == 3 and MONEY[2].farmId == 2 and near(MONEY[2].amount, 20)
    and near(i.totalMoney, 30))

-- INV-034: a successful period clears the problem text
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
ok, key, i = send(20, {liters = 100, price = 1, rep = UWMInvoice.REPEAT_DAILY})
req(10, A.ACCEPT, {invoiceId = i.id})
i.statusKey = "uwm_error_noMoney"
g_currentMission.environment.currentMonotonicDay = 2
M:onDayChanged()
check("INV-034 the next good period clears the problem text", i.statusKey == "", i.statusKey)

-- INV-040 .. INV-043
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
ok, key, i = send(10, {liters = 100})
ok, key = req(10, A.DECLINE, {invoiceId = i.id})
check("INV-040 the sender can't decline its own", not ok and key == "uwm_error_notPending", key)
clearEvents()
ok, key = req(20, A.DECLINE, {invoiceId = i.id})
check("INV-040 declined, the sender told uwm_notify_declined, uwm_result_declined", ok and key == "uwm_result_declined"
    and i.state == S.DECLINED and notes(1, "uwm_notify_declined")[1] ~= nil, key)
ok, key = req(20, A.DECLINE, {invoiceId = i.id})
check("INV-040 declining again: uwm_error_notPending", not ok and key == "uwm_error_notPending", key)
ok, key, i = send(10, {liters = 100})
ok, key = req(20, A.CANCEL, {invoiceId = i.id})
check("INV-041 only the sender withdraws", not ok and key == "uwm_error_ownInvoiceOnly", key)
clearEvents()
ok, key = req(10, A.CANCEL, {invoiceId = i.id})
check("INV-041 withdrawn: ended, the other farm told uwm_notify_withdrawn, no receipt", ok and key == "uwm_result_cancelled"
    and i.state == S.CANCELLED and notes(2, "uwm_notify_withdrawn")[1] ~= nil and #notes(2, "uwm_notify_receipt") == 0, key)
ok, key = req(10, A.CANCEL, {invoiceId = i.id})
check("INV-043 a finished invoice can't be ended", not ok and key == "uwm_error_finished", key)
ok, key, i = send(10, {liters = 100})
req(20, A.ACCEPT, {invoiceId = i.id})
clearEvents()
ok, key = req(20, A.CANCEL, {invoiceId = i.id})
check("INV-042 the buyer ends it: the seller is told uwm_notify_ended, both get a receipt", ok and key == "uwm_result_cancelled"
    and notes(1, "uwm_notify_ended")[1] ~= nil and #notes(1, "uwm_notify_receipt") == 1 and #notes(2, "uwm_notify_receipt") == 1, key)
check("INV-042 the refunded liters are recorded", near(i.refundedLiters, 100) and i.owedLiters == 0)
-- INV-044: a finished pallet invoice drops its waiting pallets
world()
UWMDepot.getPalletSpawner = function() return nil end
newPallet(1, FT.HONEY, 1000)
ok, key, i = send(10, {ft = FT.HONEY, pallet = true, liters = 1000, price = 1})
req(20, A.ACCEPT, {invoiceId = i.id})
local queuedBefore = UWMPallets.getQueued(i)
g_currentMission.environment.currentMonotonicDay = 9
req(20, A.CANCEL, {invoiceId = i.id})
check("INV-044 ending: its waiting pallets are dropped, the liters go home as pallets", queuedBefore == 1000 and UWMPallets.getQueued(i) == 0
    and #M.depotReturns == 1 and M.depotReturns[1].isPallet and near(M.depotReturns[1].liters, 1000) and i.depotLiters == 0)
check("INV-044 the finish day is recorded", i.finishedDay == 9)

-- INV-046: clear history keeps running ones and other farms' orders
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
silo(2, {[FT.LIQUIDMANURE] = 50000})
ok, key, i = send(10, {liters = 100})
req(20, A.ACCEPT, {invoiceId = i.id})
local running = i
ok, key, i = send(10, {liters = 100})
local waiting = i
local _, _, mine = post(10, {liters = 100})
local _, _, theirs = post(20, {liters = 100})
req(10, A.WITHDRAW_LISTING, {listingId = mine.id})
req(20, A.WITHDRAW_LISTING, {listingId = theirs.id})
ok, key = req(10, A.CLEAR_HISTORY)
check("INV-046 running and waiting stay, own finished orders go, others' stay", ok and key == "uwm_result_historyCleared"
    and M:getInvoice(running.id) ~= nil and M:getInvoice(waiting.id) ~= nil and M:getListing(mine.id) == nil and M:getListing(theirs.id) ~= nil, key)

-- INV-050 .. INV-053: contracts
world({day = 1})
silo(1, {[FT.LIQUIDMANURE] = 50000})
ok, key, i = send(20, {liters = 100, price = 100, rep = UWMInvoice.REPEAT_WEEKLY, discount = 0})
req(10, A.ACCEPT, {invoiceId = i.id})
clearEvents()
g_currentMission.environment.currentMonotonicDay = 7
M:onDayChanged()
check("INV-050 not due yet: nothing runs", #MONEY == 0 and i.nextPeriodDay == 8)
g_currentMission.environment.currentMonotonicDay = 10
M:onDayChanged()
check("INV-050 due (overdue): runs, next period = today + 7", #MONEY == 2 and i.nextPeriodDay == 17 and near(i.owedLiters, 200))
local run1, run2 = notes(1, "uwm_notify_contractRun")[1], notes(2, "uwm_notify_contractRun")[1]
check("INV-052 both farms told '<amount> paid for (<money>)'", run1 ~= nil and run2 ~= nil and run2.detail == "100 paid for (10)", run2 and run2.detail)
-- electricity and a discount
world()
powerPlant(1, 50000)
user = powerUser(2, 0, 100000)
ok, key, i = send(10, {ft = FT.ELECTRICCHARGE, liters = 1000, price = 100, rep = UWMInvoice.REPEAT_DAILY, discount = 10})
req(20, A.ACCEPT, {invoiceId = i.id, targets = {user.uid}})
clearEvents()
g_currentMission.environment.currentMonotonicDay = 2
M:onDayChanged()
check("INV-052 electricity: '<amount> delivered for <money>' plus the discount", notes(2, "uwm_notify_contractRun")[1].detail == "1000 delivered for 90, 10 % off (10)",
    notes(2, "uwm_notify_contractRun")[1].detail)
-- INV-051: a farm that can't trade
M.members[2].suspended = true
clearEvents()
g_currentMission.environment.currentMonotonicDay = 3
M:onDayChanged()
check("INV-051 suspended buyer: skipped, problem text, both told uwm_notify_contractFailed", #MONEY == 0 and i.statusKey == "uwm_error_otherNotMember"
    and #notes(1, "uwm_notify_contractFailed") == 1 and #notes(2, "uwm_notify_contractFailed") == 1 and i.nextPeriodDay == 4, i.statusKey)
-- INV-053: order of the day's work, clients do nothing
world()
local order = {}
M.chargeDepotShares = function() table.insert(order, "shares") end
M.retryDepotReturns = function() table.insert(order, "returns") end
local due = UWMInvoice.new()
due.id, due.sellerFarmId, due.buyerFarmId, due.state, due.repeatDays, due.nextPeriodDay = 5, 1, 2, S.ACTIVE, 1, 1
M:addInvoice(due)
M.runPeriod = function() table.insert(order, "contract") return true, nil, 0, 0 end
M:onDayChanged()
check("INV-053 shares, then returns, then contracts", table.concat(order, ",") == "shares,returns,contract", table.concat(order, ","))
order = {}
M.isServer = false
M:onDayChanged()
check("INV-053 a client runs none of it", #order == 0)

return done()
