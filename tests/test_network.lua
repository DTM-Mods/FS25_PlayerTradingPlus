-- Requests, sync and streams (docs/specs/multiplayer.md) and the savegame (docs/specs/savegame.md)
local UWM = PlayerTradingPlus
local shown = {}
g_currentMission.addIngameNotification = function(_, kind, text) table.insert(shown, {kind = kind, text = text}) end

-- NET-001: on the server a request runs at once for the local player
world()
silo(1, {[FT.LIQUIDMANURE] = 5000})
g_currentMission.playerUserId = 10
UWMRequestEvent.sendRequest(A.CREATE, {invoice = inv({liters = 100})})
check("NET-001 on the server: run at once for the local player, the answer shown", #M.invoices == 1 and M.invoices[1].creatorFarmId == 1
    and shown[1] ~= nil and shown[1].text == T("uwm_result_billSent") and shown[1].kind == FSBaseMission.INGAME_NOTIFICATION_OK)
local u = powerUser(2, 0)
g_currentMission.playerUserId = 20
UWMRequestEvent.sendRequest(A.CREATE, {invoice = inv({ft = FT.ELECTRICCHARGE}), targetPlaceables = {u}})
check("NET-001 chosen productions become unique ids", #M.invoices == 2 and M.invoices[2].targets[1] == u.uid)
local serverSave = g_server
g_server = nil
local sentToServer = {}
g_client = {getServerConnection = function() return {sendEvent = function(_, ev) table.insert(sentToServer, ev) end} end}
UWMRequestEvent.sendRequest(A.DECLINE, {invoiceId = 1})
g_server = serverSave
check("NET-001 on a client it goes to the server as a request event", #sentToServer == 1 and sentToServer[1].action == A.DECLINE
    and sentToServer[1].data.invoiceId == 1 and #M.invoices == 2 and M.invoices[1].state == S.PENDING)

-- NET-002: everything a request carries
stream = {}
local listing = listingData({wanted = true, ft = FT.MANURE, liters = 777, price = 3})
listing.id = 12
local places = {}
for n = 1, 40 do places[n] = newPlaceable(2, "spec_productionPoint", {productionPoint = {}}, "P" .. n) end
UWMRequestEvent.new(A.TRADE_LISTING, {invoiceId = 9, invoice = inv({liters = 55}), reserve = true, flag = true, listingId = 4, liters = 321,
    discountPercent = 7.5, listing = listing, targetPlaceables = places}):writeStream(0, nil)
local back = UWMRequestEvent.emptyNew()
back.run = function() end
back:readStream(0, nil)
local d = back.data
check("NET-002 action, invoice id, invoice, reserve, flag, order id, amount, discount, order", back.action == A.TRADE_LISTING and d.invoiceId == 9
    and near(d.invoice.liters, 55) and d.reserve == true and d.flag == true and d.listingId == 4 and near(d.liters, 321)
    and near(d.discountPercent, 7.5) and d.listing.id == 12 and near(d.listing.liters, 777) and d.listing.kind == UWMListing.KIND.WANTED)
check("NET-002 up to 32 productions travel", #d.targets == 32 and d.targets[1] == places[1].uid and d.targets[32] == places[32].uid and #stream == 0)
stream = {}
UWMRequestEvent.new(A.ACCEPT, {invoiceId = 3}):writeStream(0, nil)
back = UWMRequestEvent.emptyNew()
back.run = function() end
back:readStream(0, nil)
check("NET-002 none given: discount -1 on the wire, none read back; no invoice, order or productions", back.data.discountPercent == nil
    and back.data.invoice == nil and back.data.listing == nil and back.data.targets == nil and back.data.reserve == false and #stream == 0)
stream = {}
UWMRequestEvent.new(A.ACCEPT, {invoiceId = 3, discountPercent = 0}):writeStream(0, nil)
back = UWMRequestEvent.emptyNew()
back.run = function() end
back:readStream(0, nil)
check("NET-002 a discount of 0 travels as 0, not as none", back.data.discountPercent == 0 and #stream == 0, tostring(back.data.discountPercent))
-- NET-003
local ids = UWMRequestEvent.getUniqueIds({places[1], {}, {getUniqueId = function() return nil end}, places[2]})
check("NET-003 objects that give no unique id are left out", #ids == 2 and ids[1] == places[1].uid and ids[2] == places[2].uid)

-- NET-004 / NET-005
world()
local answers = {}
local fromClient = {getIsServer = function() return false end, sendEvent = function(_, ev) table.insert(answers, ev) end}
g_currentMission.userManager = {getUserIdByConnection = function() return 20 end}
local ev = UWMRequestEvent.new(A.REQUEST_DEPOT, {})
ev:run(fromClient)
check("NET-004 the server answers the user's connection with OK / key", #answers == 1 and answers[1].ok == false
    and answers[1].key == "uwm_error_alreadyMember")
local atClient = {getIsServer = function() return true end, sendEvent = function(_, e) table.insert(answers, e) end}
ev:run(atClient)
check("NET-004 a request reaching a client does nothing", #answers == 1)
UWM.manager = nil
ev:run(fromClient)
UWM.manager = M
check("NET-004 a server without a manager does nothing", #answers == 1)
stream = {}
UWMResultEvent.new(true, nil):writeStream(0, nil)
local res = UWMResultEvent.emptyNew()
res.run = function() end
res:readStream(0, nil)
check("NET-005 a result carries OK and the key ('' for none)", res.ok == true and res.key == "" and #stream == 0)
shown = {}
UWMResultEvent.new(false, "uwm_error_noMoney"):run(fromClient)
check("NET-005 a result from a client is not shown", #shown == 0)
UWMResultEvent.new(false, "uwm_error_noMoney"):run(atClient)
check("NET-005 a result from the server is shown", #shown == 1 and shown[1].text == T("uwm_error_noMoney"))

-- NET-006: a client's manager runs nothing
world()
M.isServer = false
local ok, key = req(10, A.CREATE, {invoice = inv({})})
check("NET-006 requests refused on a client", not ok and key == "uwm_error_notServer", key)
M.members = {}
M.syncDirty, M.needsDepotMove = true, true
UWMPallets.deliver(1, FT.HONEY, 100, 1000, nil, "x")
UWMDepot.getPalletSpawner = function() return fakeSpawner end
fakeSpawner.spawned = {}
clearEvents()
M:update(5000)
check("NET-006 no offers, pallets, moves or syncs on a client", next(M.members) == nil and #fakeSpawner.spawned == 0 and M.needsDepotMove
    and #EVENTS == 0)

-- NET-010 .. NET-014: the sync
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
local i = inv({})
local full = UWMInvoice.new()
full.id, full.creatorFarmId, full.sellerFarmId, full.buyerFarmId, full.fillTypeIndex = 31, 2, 3, 2, FT.MANURE
full.amountMode, full.liters, full.pricePer1000, full.discountPercent, full.reserve = UWMInvoice.AMOUNT.ALL, 11, 12, 13, true
full.repeatDays, full.state, full.createdDay, full.nextPeriodDay = 7, S.ACTIVE, 14, 21
full.owedLiters, full.depotLiters, full.totalLiters, full.totalMoney, full.totalRefund, full.refundedLiters = 15, 16, 17, 18, 19, 20
full.finishedDay, full.hiddenBySeller, full.hiddenByBuyer, full.statusKey = 22, true, false, "uwm_error_noSpace"
full.listingId, full.prepaid, full.isPallet, full.palletSize = 23, true, true, 5000
for n = 1, 33 do full.targets[n] = "t" .. n end
M:addInvoice(full)
local lst = UWMListing.new()
lst.id, lst.farmId, lst.kind, lst.fillTypeIndex, lst.liters, lst.remaining, lst.depotLiters = 41, 3, UWMListing.KIND.WANTED, FT.WHEAT, 42, 43, 44
lst.isPallet, lst.palletSize, lst.pricePer1000, lst.discountPercent, lst.targets = true, 5000, 45, 46, {"a", "b"}
lst.state, lst.createdDay, lst.finishedDay, lst.trades, lst.tradedLiters, lst.totalMoney = LS.DONE, 47, 48, 49, 50, 51
M:addListing(lst)
M.members[3].arrears, M.members[3].missedMonths, M.members[3].suspended, M.members[3].rejoinWait = 5.5, 2, true, 4
M.allowMultipleDepots = true
stream = {}
UWMSyncEvent.new(M):writeStream(0, nil)
local client = UWMManager.new(false)
local redraws = 0
client:addChangeListener(function() redraws = redraws + 1 end, "page")
client.invoices = {UWMInvoice.new()}
UWM.manager = client
UWMSyncEvent.emptyNew():readStream(0, nil)
UWM.manager = M
local c = client:getInvoice(31)
check("NET-010 the client's copy is replaced and the page redraws", #client.invoices == 1 and c ~= nil and redraws == 1 and #stream == 0)
check("NET-010 next numbers, setting, memberships", client.nextId == M.nextId and client.nextListingId == M.nextListingId and client.allowMultipleDepots
    and client.members[3].suspended and near(client.members[3].arrears, 5.5) and client.members[3].missedMonths == 2 and client.members[3].rejoinWait == 4
    and client.members[2].state == UWMManager.MEMBER.MEMBER)
check("NET-013 every invoice field travels", c.creatorFarmId == 2 and c.sellerFarmId == 3 and c.buyerFarmId == 2 and c.fillTypeIndex == FT.MANURE
    and c.amountMode == UWMInvoice.AMOUNT.ALL and c.liters == 11 and c.pricePer1000 == 12 and c.discountPercent == 13 and c.reserve
    and c.repeatDays == 7 and c.state == S.ACTIVE and c.createdDay == 14 and c.nextPeriodDay == 21 and c.owedLiters == 15 and c.depotLiters == 16
    and c.totalLiters == 17 and c.totalMoney == 18 and c.totalRefund == 19 and c.refundedLiters == 20 and c.finishedDay == 22
    and c.hiddenBySeller and not c.hiddenByBuyer and c.statusKey == "uwm_error_noSpace" and c.listingId == 23 and c.prepaid and c.isPallet
    and c.palletSize == 5000)
check("NET-013 at most 32 productions", #c.targets == 32 and c.targets[32] == "t32")
local cl = client:getListing(41)
check("NET-014 every standing order field travels", cl ~= nil and cl.farmId == 3 and cl.kind == UWMListing.KIND.WANTED and cl.fillTypeIndex == FT.WHEAT
    and cl.liters == 42 and cl.remaining == 43 and cl.depotLiters == 44 and cl.isPallet and cl.palletSize == 5000 and cl.pricePer1000 == 45
    and cl.discountPercent == 46 and cl.targets[2] == "b" and cl.state == LS.DONE and cl.createdDay == 47 and cl.finishedDay == 48
    and cl.trades == 49 and cl.tradedLiters == 50 and cl.totalMoney == 51)
stream = {}
full:writeStream(0)
check("NET-013 the fixed order: id, creator, seller, buyer, good first; pallet size last", stream[1] == 31 and stream[2] == 2 and stream[3] == 3
    and stream[4] == 2 and stream[5] == FT.MANURE and stream[#stream] == 5000 and stream[#stream - 1] == true)
-- NET-012
stream = {}
UWMSyncEvent.new(M):writeStream(0, nil)
UWM.manager = nil
UWMSyncEvent.emptyNew():readStream(0, nil)
UWM.manager = M
check("NET-012 without a manager the whole sync is still read", #stream == 0)

-- NET-020 / NET-021
world()
clearEvents()
M:setDirty()
M:update(16)
local syncs = 0
for _, e in ipairs(EVENTS) do if e.manager ~= nil then syncs = syncs + 1 end end
check("NET-020 after a change the next update syncs", syncs == 1 and not M.syncDirty and M.syncTimer == 1000)
M.syncDirty = true          -- as collecting does
M:update(500)
check("NET-020 collected liters wait for the second", M.syncDirty and #EVENTS == 1)
M:update(500)
check("NET-020 ... and go out when it has passed", not M.syncDirty and #EVENTS == 2)
for n = 1, 102 do
    local f = UWMInvoice.new()
    f.id, f.state = 1000 + n, S.DONE
    M:addInvoice(f)
end
local raised = 0
M:addChangeListener(function() raised = raised + 1 end, "serverPage")
M:setDirty()
M:update(0)
check("NET-021 the history is trimmed before the sync, the server's page redraws", #M.invoices == 100 and M:getInvoice(1001) == nil
    and M:getInvoice(1102) ~= nil and raised == 1)

-- NET-030 / NET-031: notifications and depot changes
world()
stream = {}
UWMNotifyEvent.new(2, "uwm_notify_newBill", "Farm1", FT.MANURE, "d"):writeStream(0, nil)
local note = UWMNotifyEvent.emptyNew()
note.run = function() end
note:readStream(0, nil)
check("NET-030 a message carries farm, key, farm name, detail, good", note.farmId == 2 and note.key == "uwm_notify_newBill" and note.farmName == "Farm1"
    and note.detail == "d" and note.fillTypeIndex == FT.MANURE and #stream == 0)
check("NET-030 defaults: no detail, no name, unknown good", UWMNotifyEvent.new(2, "k").detail == "" and UWMNotifyEvent.new(2, "k").farmName == ""
    and UWMNotifyEvent.new(2, "k").fillTypeIndex == FT.UNKNOWN)
shown = {}
g_currentMission.getFarmId = function() return 2 end
g_currentMission.getIsClient = function() return true end
clearEvents()
UWMNotifyEvent.sendEvent(2, "uwm_notify_newBill", "Farm1", FT.MANURE, "")
check("NET-030 the server broadcasts it and a host also sees it", #EVENTS == 1 and #shown == 1)
g_currentMission.getIsClient = function() return false end
UWMNotifyEvent.sendEvent(2, "uwm_notify_newBill", "Farm1", FT.MANURE, "")
check("NET-030 a dedicated server only broadcasts", #EVENTS == 2 and #shown == 1)
local savedServer = g_server
g_server = nil
UWMNotifyEvent.sendEvent(2, "uwm_notify_newBill", "Farm1", FT.MANURE, "")
g_server = savedServer
check("NET-030 a client never sends one", #EVENTS == 2)
g_currentMission.getIsClient = function() return true end
UWMNotifyEvent.new(2, "uwm_notify_newBill", "Farm1", FT.MANURE, ""):run(nil)
check("NET-030 a received message is shown", #shown == 2)
g_currentMission.getFarmId = function() return 1 end
g_currentMission.getIsClient = function() return false end
local clientM = UWMManager.new(false)
local drawn = 0
clientM:addChangeListener(function() drawn = drawn + 1 end, "p")
clientM:onDepotsChanged()
check("NET-031 a depot change on a client redraws the page", drawn == 1 and not clientM.syncDirty)
M.membershipTimer, M.syncDirty = 1500, false
M:onDepotsChanged()
check("NET-031 on the server it starts a sync (and an offer check)", M.syncDirty and M.syncTimer == 0 and M.membershipTimer == 0)

-- SAVE-002 / SAVE-003: the file
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
M:addInvoice(full)
M:addListing(lst)
M.depotReturns = {{farmId = 3, fillTypeIndex = FT.MANURE, liters = 70}, {farmId = 2, fillTypeIndex = FT.HONEY, liters = 80, isPallet = true, palletSize = 5000}}
M.allowMultipleDepots = true
M.members[3].rejoinWait = 4
M:saveToXMLFile("save/a.xml")
local data = XMLFile.files["save/a.xml"]
check("SAVE-002 next number and the depot mark", data["playerTradingPlus#nextId"] == 32 and data["playerTradingPlus#depotStock"] == 1)
check("SAVE-002 goods returns", data["playerTradingPlus.depotReturns.return(0)#fillType"] == "MANURE" and data["playerTradingPlus.depotReturns.return(0)#liters"] == 70
    and data["playerTradingPlus.depotReturns.return(0)#isPallet"] == false and data["playerTradingPlus.depotReturns.return(0)#palletSize"] == 1000
    and data["playerTradingPlus.depotReturns.return(1)#isPallet"] == true and data["playerTradingPlus.depotReturns.return(1)#palletSize"] == 5000)
check("SAVE-002 the setting, memberships, the next order number", data["playerTradingPlus.depot#allowMultiple"] == true
    and data["playerTradingPlus.depot.member(0)#farmId"] == 2 and data["playerTradingPlus.depot.member(1)#farmId"] == 3
    and data["playerTradingPlus.listings#nextId"] == 42)
check("SAVE-003 an invoice by fill type name, its productions as target entries", data["playerTradingPlus.invoices.invoice(0)#fillType"] == "MANURE"
    and data["playerTradingPlus.invoices.invoice(0)#statusKey"] == "uwm_error_noSpace" and data["playerTradingPlus.invoices.invoice(0).target(32)#uniqueId"] == "t33")
local loaded = UWMManager.new(true)
loaded:loadFromXMLFile("save/a.xml")
c, cl = loaded:getInvoice(31), loaded:getListing(41)
check("SAVE-003 an invoice loads with every field", c.amountMode == UWMInvoice.AMOUNT.ALL and c.reserve and c.repeatDays == 7 and c.state == S.ACTIVE
    and c.nextPeriodDay == 21 and c.owedLiters == 15 and c.depotLiters == 16 and c.totalRefund == 19 and c.refundedLiters == 20
    and c.finishedDay == 22 and c.hiddenBySeller and c.listingId == 23 and c.prepaid and c.isPallet and c.palletSize == 5000 and #c.targets == 33)
check("SAVE-003 a standing order loads with every field", cl.kind == UWMListing.KIND.WANTED and cl.remaining == 43 and cl.depotLiters == 44
    and cl.isPallet and cl.palletSize == 5000 and cl.discountPercent == 46 and cl.targets[1] == "a" and cl.state == LS.DONE and cl.trades == 49
    and cl.totalMoney == 51)
check("SAVE-002 returns and the setting load", #loaded.depotReturns == 2 and loaded.depotReturns[2].isPallet and loaded.depotReturns[2].palletSize == 5000
    and loaded.depotReturns[1].isPallet == nil and loaded.allowMultipleDepots and loaded.members[3].rejoinWait == 4)
-- SAVE-004
local create = XMLFile.create
XMLFile.create = function() return nil end
LOG = {}
M:saveToXMLFile("save/b.xml")
XMLFile.create = create
check("SAVE-004 a file that can't be written: a warning", logHas("could not write save/b.xml") and XMLFile.files["save/b.xml"] == nil)

-- SAVE-010: which file is read
local existing = {}
fileExists = function(f) return existing[f] == true end
XMLFile.files["dir/playerTradingPlus.xml"] = {["playerTradingPlus#nextId"] = 5, ["playerTradingPlus.invoices.invoice(0)#id"] = 4,
    ["playerTradingPlus.invoices.invoice(0)#fillType"] = "MANURE"}
XMLFile.files["dir/utilitiesWasteManagement.xml"] = {["utilitiesWasteManagement#nextId"] = 9, ["utilitiesWasteManagement.invoices.invoice(0)#id"] = 8,
    ["utilitiesWasteManagement.invoices.invoice(0)#fillType"] = "LIQUIDMANURE"}
g_currentMission.missionInfo.savegameDirectory = "dir"
existing["dir/playerTradingPlus.xml"] = true
UWM:loadMap("")
check("SAVE-010 playerTradingPlus.xml is read", UWM.manager:getInvoice(4) ~= nil and UWM.manager.nextId == 5)
existing["dir/playerTradingPlus.xml"] = nil
UWM:loadMap("")
check("SAVE-010 without it the old Utilities & Waste Management file", UWM.manager:getInvoice(8) ~= nil and UWM.manager.nextId == 9
    and UWM.manager:getInvoice(8).fillTypeIndex == FT.LIQUIDMANURE)
g_currentMission.missionInfo.savegameDirectory = nil
UWM:loadMap("")
check("SAVE-010 a new game reads nothing", #UWM.manager.invoices == 0)
g_currentMission.getIsServer = function() return false end
g_currentMission.missionInfo.savegameDirectory = "dir"
UWM:loadMap("")
g_currentMission.getIsServer = function() return true end
g_currentMission.missionInfo.savegameDirectory = nil
check("SAVE-010 a client reads nothing", #UWM.manager.invoices == 0)

-- SAVE-011 .. SAVE-016
XMLFile.files["c.xml"] = {
    ["playerTradingPlus#nextId"] = 2,
    ["playerTradingPlus.invoices.invoice(0)#id"] = 1, ["playerTradingPlus.invoices.invoice(0)#fillType"] = "BANANAS",
    ["playerTradingPlus.invoices.invoice(1)#id"] = 0, ["playerTradingPlus.invoices.invoice(1)#fillType"] = "MANURE",
    ["playerTradingPlus.invoices.invoice(2)#id"] = 7, ["playerTradingPlus.invoices.invoice(2)#fillType"] = "MANURE",
    ["playerTradingPlus.invoices.invoice(2)#pricePer1000"] = 10, ["playerTradingPlus.invoices.invoice(2)#totalRefund"] = 30,
    ["playerTradingPlus.listings#nextId"] = 1,
    ["playerTradingPlus.listings.listing(0)#id"] = 3, ["playerTradingPlus.listings.listing(0)#fillType"] = "MANURE",
    ["playerTradingPlus.listings.listing(1)#id"] = 4, ["playerTradingPlus.listings.listing(1)#fillType"] = "MANURE", ["playerTradingPlus.listings.listing(1)#farmId"] = 2,
    ["playerTradingPlus.listings.listing(2)#id"] = 5, ["playerTradingPlus.listings.listing(2)#fillType"] = "KIWI", ["playerTradingPlus.listings.listing(2)#farmId"] = 2,
    ["playerTradingPlus.depotReturns.return(0)#farmId"] = 1, ["playerTradingPlus.depotReturns.return(0)#fillType"] = "KIWI", ["playerTradingPlus.depotReturns.return(0)#liters"] = 5,
    ["playerTradingPlus.depotReturns.return(1)#farmId"] = 1, ["playerTradingPlus.depotReturns.return(1)#fillType"] = "MANURE", ["playerTradingPlus.depotReturns.return(1)#liters"] = 0,
    ["playerTradingPlus.depotReturns.return(2)#farmId"] = 1, ["playerTradingPlus.depotReturns.return(2)#fillType"] = "MANURE", ["playerTradingPlus.depotReturns.return(2)#liters"] = 6,
    ["playerTradingPlus.depot.member(0)#farmId"] = 0, ["playerTradingPlus.depot.member(0)#state"] = 2,
    ["playerTradingPlus.depot.member(1)#farmId"] = 3,
}
LOG = {}
loaded = UWMManager.new(true)
loaded:loadFromXMLFile("c.xml")
check("SAVE-011 unknown good or no number: skipped with a warning", #loaded.invoices == 1 and loaded:getInvoice(7) ~= nil
    and logHas("skipped invoice playerTradingPlus.invoices.invoice(0)") and logHas("skipped invoice playerTradingPlus.invoices.invoice(1)"))
check("SAVE-011 a standing order without a farm or with an unknown good: skipped", #loaded.listings == 1 and loaded:getListing(4) ~= nil
    and logHas("skipped standing order playerTradingPlus.listings.listing(0)") and logHas("skipped standing order playerTradingPlus.listings.listing(2)"))
c = loaded:getInvoice(7)
check("SAVE-012 defaults of an invoice", c.discountPercent == 0 and not c.isPallet and c.palletSize == 1000 and c.state == S.PENDING
    and c.amountMode == UWMInvoice.AMOUNT.FIXED and c.repeatDays == 0 and not c.hiddenBySeller and not c.hiddenByBuyer and not c.prepaid
    and c.statusKey == "" and c.listingId == 0 and #c.targets == 0)
check("SAVE-012 refunded liters of an older save: 30 refunded at 10 = 3000 l", near(c.refundedLiters, 3000))
cl = loaded:getListing(4)
check("SAVE-012 defaults of a standing order", cl.state == LS.OPEN and cl.kind == UWMListing.KIND.OFFER and not cl.isPallet and cl.palletSize == 1000
    and cl.discountPercent == 0)
check("SAVE-013 the next numbers stay above the loaded ones", loaded.nextId == 8 and loaded.nextListingId == 5)
check("SAVE-014 returns with an unknown good or no liters are skipped", #loaded.depotReturns == 1 and loaded.depotReturns[1].liters == 6)
check("SAVE-014 membership entries without a farm are skipped; a missing state is an offer", loaded.members[0] == nil
    and loaded.members[3].state == UWMManager.MEMBER.OFFERED)
check("SAVE-016 loading logs the numbers", logHas("[PlayerTradingPlus] loaded 1 invoice(s), 1 standing order(s)"))
check("SAVE-015 this file has no depot mark: its sales move on the first update", loaded.needsDepotMove)

-- SAVE-020: history on save
world()
for n = 1, 103 do
    local f = UWMInvoice.new()
    f.id, f.state, f.fillTypeIndex = n, (n == 1) and S.ACTIVE or S.CANCELLED, FT.MANURE
    M:addInvoice(f)
    local l2 = UWMListing.new()
    l2.id, l2.farmId, l2.fillTypeIndex, l2.state = n, 1, FT.MANURE, (n == 2) and LS.OPEN or LS.DONE
    M:addListing(l2)
end
M:saveToXMLFile("save/h.xml")
check("SAVE-020 the newest 100 finished invoices are kept, running ones always", #M.invoices == 101 and M:getInvoice(1) ~= nil
    and M:getInvoice(2) == nil and M:getInvoice(3) == nil and M:getInvoice(4) ~= nil and M:getInvoice(103) ~= nil)
check("SAVE-020 the newest 100 finished standing orders, open ones always", #M.listings == 101 and M:getListing(2) ~= nil
    and M:getListing(1) == nil and M:getListing(3) == nil and M:getListing(4) ~= nil)
loaded = UWMManager.new(true)
loaded:loadFromXMLFile("save/h.xml")
check("SAVE-020 ... in the file too", #loaded.invoices == 101 and #loaded.listings == 101)

return done()
