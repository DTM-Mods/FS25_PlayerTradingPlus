-- Standing orders and deals (docs/specs/standing.md)
local ok, key, l, i

-- ORD-001 .. ORD-003: what may be posted
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
ok, key = post(10, {ft = FT.GOATMILK})
check("ORD-001 a good that can't be traded: uwm_error_badGood", not ok and key == "uwm_error_badGood", key)
ok, key = post(10, {kind = 3})
check("ORD-001 a kind that is neither: uwm_error_unknownAction", not ok and key == "uwm_error_unknownAction", key)
ok, key = post(10, {liters = 0})
check("ORD-001 an amount of 0: uwm_error_badAmount", not ok and key == "uwm_error_badAmount", key)
ok, key = post(10, {price = -5})
check("ORD-001 a price below 0: uwm_error_badPrice", not ok and key == "uwm_error_badPrice", key)
ok, key = post(10, {pallet = true})
check("ORD-001 slurry on pallets: uwm_error_badGood", not ok and key == "uwm_error_badGood", key)
ok, key = post(10, {discount = 100})
check("ORD-002 a sell order's discount must be under 100", not ok and key == "uwm_error_badDiscount", key)
M.members[2].suspended = true
ok, key = post(20, {wanted = true})
check("ORD-003 a suspended farm can't post", not ok and key == "uwm_error_suspended", key)
check("ORD-003 nothing posted so far", #M.listings == 0)

-- ORD-004: the new order
world({day = 23})
silo(1, {[FT.LIQUIDMANURE] = 50000})
M.nextListingId = 8
ok, key, l = post(10, {liters = 3000, price = 7, size = 777})
check("ORD-004 number, open, posted today, all left, pallet size normalized", ok and l.id == 8 and M.nextListingId == 9
    and l.state == LS.OPEN and l.createdDay == 23 and near(l.remaining, 3000) and l.palletSize == 1000 and l.farmId == 1)

-- ORD-005: sell orders
UWMManager.DEPOT_CAPACITY = 3500
ok, key = post(10, {liters = 1000})
UWMManager.DEPOT_CAPACITY = 100000000
check("ORD-005 the depot is full: uwm_error_depotFull", not ok and key == "uwm_error_depotFull", key)
world()
local plant = powerPlant(1, 8000)
ok, key, l = post(10, {ft = FT.ELECTRICCHARGE, liters = 5000})
check("ORD-005 electricity stays in the poster's production, held", ok and l.depotLiters == 0
    and near(storeOf(plant):getFillLevel(FT.ELECTRICCHARGE), 8000) and near(UWMStock.getAvailable(1, FT.ELECTRICCHARGE), 3000))
ok, key = post(10, {ft = FT.ELECTRICCHARGE, liters = 3500})
check("ORD-005 held electricity isn't free for a second order", not ok and key == "uwm_error_listingNoStock", key)

-- ORD-006: buy orders
world()
ok, key = post(20, {wanted = true, ft = FT.ELECTRICCHARGE}, {"nothing"})
check("ORD-006 electricity without a production of the poster: uwm_error_noTargets", not ok and key == "uwm_error_noTargets", key)
local other = powerUser(3, 0)
ok, key = post(20, {wanted = true, ft = FT.ELECTRICCHARGE}, {other.uid})
check("ORD-006 another farm's production doesn't count", not ok and key == "uwm_error_noTargets", key)
clearEvents()
ok, key, l = post(20, {wanted = true, liters = 2000, price = 50})
check("ORD-006 the whole price (100) is taken now as trade purchases", ok and near(farms[2].money, 9900) and #MONEY == 1
    and MONEY[1].moneyType == MoneyType.UWM_EXPENSE and near(l:getHeldMoney(), 100))
ok, key, l = post(20, {wanted = true, liters = 2000, price = 0})
check("ORD-006 a price of 0 books nothing", ok and #MONEY == 1)

-- ORD-007: everyone else is told
world()
powerPlant(1, 8000)
silo(1, {[FT.LIQUIDMANURE] = 50000})
clearEvents()
ok, key = post(10, {liters = 3000, price = 7})
local n2, n3 = notes(2, "uwm_notify_listingOffer")[1], notes(3, "uwm_notify_listingOffer")[1]
check("ORD-007 farms 2 and 3 told, the poster not", n2 ~= nil and n3 ~= nil and #notes(1, "uwm_notify_listingOffer") == 0 and key == "uwm_result_listingPosted")
check("ORD-007 '<amount> at <price> per 1,000 liters', from the poster", n2.detail == "3000 at 7 per 1,000 liters" and n2.farmName == "Farm1"
    and n2.fillTypeIndex == FT.LIQUIDMANURE, n2.detail)
clearEvents()
post(20, {wanted = true, ft = FT.ELECTRICCHARGE, liters = 400, price = 9}, {powerUser(2, 0).uid})
check("ORD-007 electricity in kWh, buy order text", notes(1, "uwm_notify_listingWanted")[1].detail == "400 at 9 per 1,000 kWh")

-- ORD-010: deals
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
ok, key, l = post(10, {liters = 1000, price = 10})
ok, key = req(20, A.TRADE_LISTING, {listingId = l.id, liters = 0})
check("ORD-010 an amount of 0: uwm_error_badAmount", not ok and key == "uwm_error_badAmount", key)
ok, key = req(20, A.TRADE_LISTING, {listingId = l.id})
check("ORD-010 no amount: uwm_error_badAmount", not ok and key == "uwm_error_badAmount", key)
M.members[2].state = UWMManager.MEMBER.DECLINED
ok, key = req(20, A.TRADE_LISTING, {listingId = l.id, liters = 10})
check("ORD-010 a farm that doesn't take part can't trade", not ok and key == "uwm_error_notMember", key)
M.members[2].state = UWMManager.MEMBER.MEMBER
ok, key = req(20, A.TRADE_LISTING, {listingId = l.id, liters = 1000.005})
check("ORD-010 up to 0.01 over is all that is left", ok and l.state == LS.DONE and near(lastInvoice().liters, 1000), key)

-- ORD-011: the deal invoice
world({day = 4})
silo(1, {[FT.MANURE] = 50000})
ok, key, l = post(10, {ft = FT.MANURE, liters = 1000, price = 10, discount = 5})
ok, key = req(30, A.TRADE_LISTING, {listingId = l.id, liters = 400})
i = lastInvoice()
check("ORD-011 the deal: from the poster, seller 1, buyer 3, set amount, price, discount, one-off, running, reserved, names the order",
    ok and i.creatorFarmId == 1 and i.sellerFarmId == 1 and i.buyerFarmId == 3 and i.amountMode == UWMInvoice.AMOUNT.FIXED
    and near(i.liters, 400) and i.pricePer1000 == 10 and i.discountPercent == 5 and i.repeatDays == 0 and i.state == S.ACTIVE
    and i.reserve and i.listingId == l.id and not i.prepaid and i.createdDay == 4, key)
world()
silo(3, {[FT.MANURE] = 50000})
ok, key, l = post(20, {wanted = true, ft = FT.MANURE, liters = 1000, price = 10})
ok, key = req(30, A.TRADE_LISTING, {listingId = l.id, liters = 400})
i = lastInvoice()
check("ORD-011 on a buy order: seller 3, buyer 2, prepaid", ok and i.sellerFarmId == 3 and i.buyerFarmId == 2 and i.prepaid, key)
world()
UWMDepot.getPalletSpawner = function() return nil end
newPallet(1, FT.HONEY, 1000)
ok, key, l = post(10, {ft = FT.HONEY, pallet = true, size = 5000, liters = 1000, price = 1})
req(20, A.TRADE_LISTING, {listingId = l.id, liters = 100})
check("ORD-011 pallet goods with the order's pallet size", lastInvoice().isPallet and lastInvoice().palletSize == 5000)

-- ORD-012: electricity targets
world()
local plant1 = powerPlant(1, 10000)
local poster = powerUser(2, 0, 5000, "Poster")
ok, key, l = post(20, {wanted = true, ft = FT.ELECTRICCHARGE, liters = 3000, price = 100}, {poster.uid})
ok, key = req(10, A.TRADE_LISTING, {listingId = l.id, liters = 3000, targets = {"ignored"}})
check("ORD-012 a buy order's electricity goes into the poster's productions", ok and near(storeOf(poster):getFillLevel(FT.ELECTRICCHARGE), 3000)
    and lastInvoice().targets[1] == poster.uid, key)
ok, key, l = post(10, {ft = FT.ELECTRICCHARGE, liters = 1000, price = 100})
ok, key = req(30, A.TRADE_LISTING, {listingId = l.id, liters = 500})
check("ORD-012 a sell order with no production of the buyer: uwm_error_noTargets", not ok and key == "uwm_error_noTargets" and near(l.remaining, 1000), key)

-- ORD-013: stock of the seller on a sell order of electricity
world()
plant = powerPlant(1, 1000)
local u2 = powerUser(2, 0)
ok, key, l = post(10, {ft = FT.ELECTRICCHARGE, liters = 1000, price = 1})
storeOf(plant).fillLevels[FT.ELECTRICCHARGE] = 400       -- the poster used some
ok, key = req(20, A.TRADE_LISTING, {listingId = l.id, liters = 600, targets = {u2.uid}})
check("ORD-013 a sell order whose seller lacks the stock: uwm_error_noStock", not ok and key == "uwm_error_noStock" and near(l.remaining, 1000), key)

-- ORD-014: a failed payment leaves the order as it was
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
ok, key, l = post(10, {liters = 5000, price = 1000})
farms[2].money = 1
ok, key = req(20, A.TRADE_LISTING, {listingId = l.id, liters = 2000})
check("ORD-014 the buyer can't pay: the order keeps what it had", not ok and key == "uwm_error_noMoney" and near(l.remaining, 5000)
    and near(l.depotLiters, 5000) and l.trades == 0 and #M.invoices == 0, key)

-- ORD-015 .. ORD-017
world({day = 6})
silo(1, {[FT.LIQUIDMANURE] = 50000})
ok, key, l = post(10, {liters = 3000, price = 10})
clearEvents()
ok, key = req(20, A.TRADE_LISTING, {listingId = l.id, liters = 1000})
check("ORD-016 the buyer's result: uwm_result_listingBought", ok and key == "uwm_result_listingBought", key)
local bought = notes(1, "uwm_notify_listingBought")[1]
check("ORD-016 the poster told '<amount> for <money>' by the buyer", bought ~= nil and bought.detail == "1000 for 10" and bought.farmName == "Farm2")
check("ORD-015 left, deals, traded, money", near(l.remaining, 2000) and l.trades == 1 and near(l.tradedLiters, 1000) and near(l.totalMoney, 10))
l.depotLiters = l.depotLiters + 500     -- goods in the depot beyond what is left (an older save)
clearEvents()
g_currentMission.environment.currentMonotonicDay = 8
ok, key = req(30, A.TRADE_LISTING, {listingId = l.id, liters = 2000})
local complete = notes(1, "uwm_notify_listingComplete")[1]
check("ORD-017 complete: finish day, told with the totals", ok and l.state == LS.DONE and l.finishedDay == 8 and complete ~= nil
    and complete.detail == "3000 for 30", complete and complete.detail)
check("ORD-017 the 500 it still held went home (47,000 + 500)", l.depotLiters == 0 and near(UWMStock.getStock(1, FT.LIQUIDMANURE), 47500),
    UWMStock.getStock(1, FT.LIQUIDMANURE))
world()
silo(3, {[FT.MANURE] = 50000})
ok, key, l = post(20, {wanted = true, ft = FT.MANURE, liters = 1000, price = 10})
clearEvents()
ok, key = req(30, A.TRADE_LISTING, {listingId = l.id, liters = 100})
check("ORD-016 selling to a buy order: uwm_result_listingSold, poster told uwm_notify_listingSold", ok and key == "uwm_result_listingSold"
    and notes(2, "uwm_notify_listingSold")[1].detail == "100 for 1", key)

-- ORD-020 .. ORD-023
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
ok, key, l = post(20, {wanted = true, liters = 1000, price = 100})
clearEvents()
ok, key = req(20, A.WITHDRAW_LISTING, {listingId = l.id})
check("ORD-020 a buy order gives the held money back as trade sales", ok and key == "uwm_result_listingWithdrawn" and #MONEY == 1
    and near(MONEY[1].amount, 100) and MONEY[1].moneyType == MoneyType.UWM_INCOME and l.state == LS.CANCELLED, key)
ok, key = req(20, A.WITHDRAW_LISTING, {listingId = l.id})
check("ORD-020 a finished order can't be withdrawn", not ok and key == "uwm_error_listingClosed", key)
check("ORD-023 finished orders hold nothing", l:getHeldMoney() == 0 and l:getReservedLiters() == 0)
ok, key = req(10, A.DELETE_LISTING, {listingId = l.id})
check("ORD-021 only the poster deletes", not ok and key == "uwm_error_notYourListing", key)
ok, key, l = post(10, {liters = 100})
ok, key = req(10, A.DELETE_LISTING, {listingId = l.id})
check("ORD-021 an open order can't be deleted", not ok and key == "uwm_error_notFinished" and M:getListing(l.id) ~= nil, key)
ok, key = req(10, A.TRADE_LISTING, {listingId = 999, liters = 1})
check("ORD-022 an order that doesn't exist: uwm_error_unknownListing", not ok and key == "uwm_error_unknownListing", key)
ok, key = req(10, A.WITHDRAW_LISTING, {listingId = 999})
check("ORD-022 also for withdraw", not ok and key == "uwm_error_unknownListing", key)
check("ORD-023 an open slurry sell order holds no home stock, no money", l:getReservedLiters() == 0 and l:getHeldMoney() == 0)
world()
powerPlant(1, 5000)
ok, key, l = post(10, {ft = FT.ELECTRICCHARGE, liters = 2000})
check("ORD-023 an open electricity sell order holds what is left", l:getReservedLiters() == 2000 and M:getReservedLiters(1, FT.ELECTRICCHARGE) == 2000)

return done()
