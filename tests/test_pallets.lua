-- Pallet goods (docs/specs/pallets.md)
world()
UWMDepot.getPalletSpawner = function() return fakeSpawner end
fakeSpawner.spawned, fakeSpawner.full, fakeSpawner.capacity, fakeSpawner.fillTypeIdToPallet = {}, false, 1000, {}

-- PAL-001
check("PAL-001 our goods, unknown and nil are no pallet goods", not UWMPallets.getIsPalletGood(FT.MANURE)
    and not UWMPallets.getIsPalletGood(FT.UNKNOWN) and not UWMPallets.getIsPalletGood(nil) and not UWMPallets.getIsPalletGood(FT.BARLEY))
check("PAL-001 a fill type with a pallet file is", UWMPallets.getIsPalletGood(FT.HONEY))

-- PAL-002 .. PAL-005
local big = newPallet(1, FT.HONEY, 900)
local small = newPallet(1, FT.HONEY, 100)
local gone = newPallet(1, FT.HONEY, 500)
gone.isDeleted = true
newPallet(2, FT.HONEY, 700)
newPallet(1, FT.WHEAT, 300)
local odd = newPallet(1, FT.HONEY, 50)
odd.spec_pallet = {fillUnitIndex = 2}
odd.getFillUnitFillType = function(self, unit) return unit == 2 and FT.HONEY or FT.UNKNOWN end
table.insert(g_currentMission.vehicleSystem.vehicles, {isPallet = false, getOwnerFarmId = function() return 1 end})
local pallets = UWMPallets.getPallets(1, FT.HONEY)
check("PAL-002 the farm's pallets of the good, emptiest first (deleted, other farms', other goods left out)", #pallets == 3
    and pallets[1].vehicle == odd and pallets[1].fillUnitIndex == 2 and pallets[2].vehicle == small and pallets[3].vehicle == big)
check("PAL-003 the pallet stock", near(UWMPallets.getStock(1, FT.HONEY), 1050))
local goods = UWMPallets.getGoods(1)
check("PAL-004 per good: liters and number of pallets (the third honey pallet uses fill unit 2)", #goods == 2 and goods[1].fillTypeIndex == FT.HONEY and near(goods[1].liters, 1050)
    and goods[1].count == 3 and goods[2].fillTypeIndex == FT.WHEAT and goods[2].count == 1)
local allGoods = UWMPallets.getAllGoods()
check("PAL-004 every pallet good in the game, A to Z", #allGoods == 2 and allGoods[1].fillTypeIndex == FT.HONEY and allGoods[2].fillTypeIndex == FT.WHEAT)
small.addFillUnitFillLevel = function(self, _, _, delta) self.level = self.level + delta + 0.6 return delta + 0.6 end
local taken = UWMPallets.take(1, FT.HONEY, 200)
check("PAL-005 off the emptiest first; a pallet with 0.5 l or more stays", near(taken, 200) and odd.isDeleted and not small.isDeleted
    and near(small.level, 0.6) and near(big.level, 849.4), taken)
small.level = 0.4
small.addFillUnitFillLevel = function() return 0 end
UWMPallets.take(1, FT.HONEY, 1)
check("PAL-005 a pallet under 0.5 l is removed", small.isDeleted)

-- PAL-006: the logistics probe, once
LOG = {}
local stored = setmetatable({fillType = 7, amount = 1000}, {__index = {getFillLevel = function() end}})
add(newPlaceable(1, "spec_objectStorage", {storedObjects = {stored}}, "Warehouse"))
UWMPallets.probed = nil
UWMPallets.probeObjectStorages(1)
check("PAL-006 one stored object's fields go to the log", logHas("PROBE object storage 'Warehouse' farm 1: 1 stored objects")
    and logHas("PROBE   amount = 1000") and logHas("PROBE   method getFillLevel"))
LOG = {}
UWMPallets.probeObjectStorages(1)
check("PAL-006 ... once per game run", #LOG == 0)

-- PAL-020 / PAL-021
check("PAL-020 1,000 and 5,000; anything else is 1,000", UWMManager.getPalletSize(1000) == 1000 and UWMManager.getPalletSize(5000) == 5000
    and UWMManager.getPalletSize(3000) == 1000 and UWMManager.getPalletSize(nil) == 1000 and #UWMPallets.SIZES == 2)
fakeSpawner.fillTypeIdToPallet = {[FT.HONEY] = {capacity = 2000}}
check("PAL-021 capped by the game's pallet", UWMPallets.getPalletLiters(FT.HONEY, 5000) == 2000 and UWMPallets.getPalletLiters(FT.HONEY, 1000) == 1000)
check("PAL-021 without the pad's data: the chosen size", UWMPallets.getPalletLiters(FT.WHEAT, 5000) == 5000 and UWMPallets.getPalletLiters(FT.WHEAT, nil) == 1000)
UWMDepot.getPalletSpawner = function() return nil end
check("PAL-021 no pad: the chosen size", UWMPallets.getPalletLiters(FT.HONEY, 5000) == 5000)
UWMDepot.getPalletSpawner = function() return fakeSpawner end
fakeSpawner.fillTypeIdToPallet = {}

-- PAL-030: the queue
UWMPallets.reset()
local got = {}
UWMPallets.deliver(3, FT.HONEY, 0.4, 1000, function(d) table.insert(got, d) end, "tiny")
check("PAL-030 under 0.5 l is not queued", #UWMPallets.queue == 0)
UWMPallets.deliver(3, FT.HONEY, 2500, 1000, function(d) table.insert(got, d) end, "t")
local busySpawner = {spawned = {}, spawnPallet = function(self, farmId, ft, cb) table.insert(self.spawned, farmId) self.cb = cb end}
UWMDepot.getPalletSpawner = function() return busySpawner end
UWMPallets.update(0)
UWMPallets.update(0)
check("PAL-030 one pallet at a time", #busySpawner.spawned == 1 and busySpawner.spawned[1] == 3 and UWMPallets.busy)
local p = newPallet(3, FT.WHEAT, 300, 1000)
busySpawner.cb(nil, p, PalletSpawner.RESULT_SUCCESS)
check("PAL-030 a new pallet is emptied and filled with up to the size", p.ft == FT.HONEY and near(p.level, 1000) and got[1] == 1000
    and near(UWMPallets.getQueued("t"), 1500) and not UWMPallets.busy)
UWMDepot.getPalletSpawner = function() return fakeSpawner end
fakeSpawner.spawned = {}
UWMPallets.update(0)
UWMPallets.update(0)
check("PAL-030 the entry is done when under 0.5 l is left", #fakeSpawner.spawned == 2 and near(fakeSpawner.spawned[2].level, 500)
    and #UWMPallets.queue == 0 and got[3] == 500)

-- PAL-031 / PAL-032
UWMPallets.reset()
g_time = 1000
UWMDepot.getPalletSpawner = function() return nil end
UWMPallets.deliver(1, FT.HONEY, 100, 1000, nil, "a")
UWMPallets.update(0)
check("PAL-031 no pad: wait 30 seconds", UWMPallets.queue[1].waitUntil == 31000 and not UWMPallets.busy)
UWMDepot.getPalletSpawner = function() return fakeSpawner end
UWMPallets.deliver(2, FT.HONEY, 100, 1000, nil, "b")
fakeSpawner.spawned = {}
UWMPallets.update(0)
check("PAL-031 an entry that is due goes first", #fakeSpawner.spawned == 1 and fakeSpawner.spawned[1].farmId == 2 and #UWMPallets.queue == 1)
g_time = 31000
fakeSpawner.full = true
UWMPallets.update(0)
check("PAL-031 pad full: wait 30 seconds again", UWMPallets.queue[1].waitUntil == 61000 and not UWMPallets.busy)
fakeSpawner.full = false
UWMPallets.reset()
LOG = {}
local noPalletSpawner = {spawnPallet = function(_, _, ft, cb) cb(nil, nil, PalletSpawner.NO_PALLET_FOR_FILLTYPE, ft) end}
UWMDepot.getPalletSpawner = function() return noPalletSpawner end
UWMPallets.deliver(1, FT.HONEY, 100, 1000, nil, "c")
UWMPallets.update(0)
check("PAL-032 no pallet for the good: warned and dropped", #UWMPallets.queue == 0 and logHas("no pallet for fill type HONEY, 100 l not handed out"))
local stubborn = newPallet(1, FT.WHEAT, 0)
stubborn.addFillUnitFillLevel = function() return 0 end
local stubbornSpawner = {spawnPallet = function(_, _, _, cb) cb(nil, stubborn, PalletSpawner.RESULT_SUCCESS) end}
UWMDepot.getPalletSpawner = function() return stubbornSpawner end
LOG = {}
UWMPallets.deliver(1, FT.HONEY, 100, 1000, nil, "d")
UWMPallets.update(0)
check("PAL-032 a pallet that takes nothing: removed, warned, dropped", stubborn.isDeleted and #UWMPallets.queue == 0
    and logHas("the pallet took no HONEY"))
UWMDepot.getPalletSpawner = function() return fakeSpawner end

-- PAL-033: handing out a paid invoice
world()
g_time = 0
UWMDepot.getPalletSpawner = function() return fakeSpawner end
fakeSpawner.spawned, fakeSpawner.full, fakeSpawner.capacity = {}, false, 1000
newPallet(1, FT.HONEY, 1500)
local _, _, paid = send(10, {ft = FT.HONEY, pallet = true, liters = 1500, price = 1})
req(20, A.ACCEPT, {invoiceId = paid.id})
clearEvents()
UWMPallets.update(0)
check("PAL-033 each pallet lowers depot and owed liters and raises the collected", near(paid.depotLiters, 500) and near(paid.owedLiters, 500)
    and near(paid.totalLiters, 1000) and paid.state == S.ACTIVE and #notes(1, "uwm_notify_collected") == 0)
UWMPallets.update(0)
check("PAL-033 fully handed out: done, the seller told uwm_notify_collected, both get a receipt", paid.state == S.DONE
    and #notes(1, "uwm_notify_collected") == 1 and #notes(1, "uwm_notify_receipt") == 1 and #notes(2, "uwm_notify_receipt") == 1
    and fakeSpawner.spawned[2].farmId == 2)

-- PAL-034 / PAL-035 / PAL-040
world()
g_time = 0
UWMDepot.getPalletSpawner = function() return nil end
newPallet(1, FT.HONEY, 3000)
local _, _, i = send(10, {ft = FT.HONEY, pallet = true, liters = 3000, price = 1})
req(20, A.ACCEPT, {invoiceId = i.id})
check("PAL-034 a paid invoice queues what is owed", near(UWMPallets.getQueued(i), 3000))
M:queuePalletDelivery(i)
check("PAL-034 nothing is queued twice", near(UWMPallets.getQueued(i), 3000) and #UWMPallets.queue == 1)
UWMPallets.reset()
M.palletCheckTimer = 5000
M:update(4999)
check("PAL-034 not re-queued before 5 seconds", UWMPallets.getQueued(i) == 0)
M:update(1)
check("PAL-034 every 5 seconds what is owed and not queued is queued again", near(UWMPallets.getQueued(i), 3000))
M.isServer = false
UWMPallets.reset()
M:queuePalletDelivery(i)
check("PAL-034 clients queue nothing", UWMPallets.getQueued(i) == 0)
M.isServer = true
M:queuePalletDelivery(i)
req(20, A.CANCEL, {invoiceId = i.id})
check("PAL-035 a finished invoice's pallets leave the queue", UWMPallets.getQueued(i) == 0)
local entry = M.depotReturns[1]
check("PAL-040 its liters go home as pallets for the seller", entry ~= nil and entry.isPallet and entry.farmId == 1 and near(UWMPallets.getQueued(entry), 3000))
UWMDepot.getPalletSpawner = function() return fakeSpawner end
fakeSpawner.spawned = {}
UWMPallets.update(0)
check("PAL-040 the waiting amount shrinks with each pallet", near(entry.liters, 2000) and fakeSpawner.spawned[1].farmId == 1)
UWMPallets.update(0)
UWMPallets.update(0)
check("PAL-040 ... and is gone at 0", #M.depotReturns == 0 and #fakeSpawner.spawned == 3)

return done()
