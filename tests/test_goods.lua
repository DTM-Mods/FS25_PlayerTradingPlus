-- Tradable goods, storages, held stock, goods in the depot (docs/specs/goods.md)
local UWM = PlayerTradingPlus
world()

-- GOODS-001 .. GOODS-003
local tradable = {}
for _, ft in ipairs({FT.ELECTRICCHARGE, FT.LIQUIDMANURE, FT.MANURE, FT.WHEAT, FT.BARLEY, FT.HONEY}) do tradable[#tradable + 1] = UWM.getIsTradable(ft) end
check("GOODS-001 our goods, bulk goods and pallet goods are tradable", not table.concat({tostring(tradable[1]), tostring(tradable[2]),
    tostring(tradable[3]), tostring(tradable[4]), tostring(tradable[5]), tostring(tradable[6])}, ","):find("false"))
check("GOODS-001 goat milk (neither), the unknown fill type and nil are not", not UWM.getIsTradable(FT.GOATMILK)
    and not UWM.getIsTradable(FT.UNKNOWN) and not UWM.getIsTradable(nil))
check("GOODS-001 manure is the game's BULK but keeps its own row", not UWM.getIsBulk(FT.MANURE) and UWM.getIsBulk(FT.WHEAT)
    and not UWM.getIsBulk(nil) and not UWM.getIsBulk(FT.UNKNOWN))
check("GOODS-002 everything but electricity uses the depot", UWMManager.getUsesDepot(FT.LIQUIDMANURE) and UWMManager.getUsesDepot(FT.MANURE)
    and UWMManager.getUsesDepot(FT.WHEAT) and UWMManager.getUsesDepot(FT.HONEY) and not UWMManager.getUsesDepot(FT.ELECTRICCHARGE))
check("GOODS-003 the depot parts", UWMManager.getDepotPart(FT.HONEY, true) == "pallets" and UWMManager.getDepotPart(FT.WHEAT, true) == "pallets"
    and UWMManager.getDepotPart(FT.LIQUIDMANURE, false) == "tank" and UWMManager.getDepotPart(FT.MANURE) == "pit"
    and UWMManager.getDepotPart(FT.WHEAT, false) == "silo")
check("GOODS-004 the capacity of a depot part", UWMManager.DEPOT_CAPACITY == 100000000)

-- GOODS-010: storages of a farm, in order, each once
world()
local prod = production(1, {[FT.LIQUIDMANURE] = 1}, nil, {}, {}, "Plant")
local s = silo(1, {[FT.LIQUIDMANURE] = 2})
local ext = add(newPlaceable(1, "spec_siloExtension", {storage = newStorage({[FT.LIQUIDMANURE] = 3})})).spec_siloExtension.storage
local p = pen(1, {[FT.LIQUIDMANURE] = 4})
local h = heap(1, {[FT.MANURE] = 5})
add(newPlaceable(1, "spec_silo", {storages = {s}}))           -- the same storage on a second placeable
add(newPlaceable(1, "spec_silo", {storages = {{fillLevels = {}}}}))  -- no fill level functions
silo(2, {[FT.LIQUIDMANURE] = 99})
local entries = UWMStock.getStorages(1)
local kinds = {}
for _, e in ipairs(entries) do kinds[#kinds + 1] = e.kind end
check("GOODS-010 pens and heaps, then silos and extensions, then productions; each once; other farms' left out", #entries == 5
    and table.concat(kinds, "") == "11223", table.concat(kinds, ""))
check("GOODS-010 every storage of the farm is there", (function()
    local seen = {}
    for _, e in ipairs(entries) do seen[e.storage] = true end
    return seen[s] and seen[ext] and seen[p] and seen[h] and seen[storeOf(prod)] end)())
g_currentMission.placeableSystem = nil
check("GOODS-010 no placeable system: no storages", #UWMStock.getStorages(1) == 0)
g_currentMission.placeableSystem = {placeables = {}, getPlaceableByUniqueId = function(self, id) for _, q in ipairs(self.placeables) do if q.uid == id then return q end end end}

-- GOODS-011 / GOODS-012: sources
world()
local maker = powerPlant(1, 1000)
local userP = powerUser(1, 2000)
check("GOODS-011 electricity only from productions that make it", near(UWMStock.getStock(1, FT.ELECTRICCHARGE), 1000))
pen(1, {[FT.LIQUIDMANURE] = 10})
production(1, {[FT.LIQUIDMANURE] = 20}, nil, {}, {FT.LIQUIDMANURE}, "Biogas input")
silo(1, {[FT.LIQUIDMANURE] = 30, [FT.WHEAT] = 5})
check("GOODS-011 slurry from any storage: pen, production, silo", near(UWMStock.getStock(1, FT.LIQUIDMANURE), 60))
add(newPlaceable(1, "spec_siloExtension", {storage = newStorage({[FT.WHEAT] = 7})}))
pen(1, {[FT.WHEAT] = 1000})
production(1, {[FT.WHEAT] = 11}, nil, {FT.WHEAT}, {}, "Wheat maker")
production(1, {[FT.WHEAT] = 13}, nil, {}, {FT.WHEAT}, "Wheat user")
check("GOODS-011 bulk from silos, extensions and production outputs only", near(UWMStock.getStock(1, FT.WHEAT), 5 + 7 + 11))
local listPoint = {productions = {{inputs = {{type = FT.BARLEY}}, outputs = {{type = FT.WHEAT}}}},
    storage = newStorage({[FT.WHEAT] = 0, [FT.BARLEY] = 0})}
check("GOODS-012 without fill type sets, the productions' input / output lists decide (not the storage)",
    UWMStock.getProductionMakesOutput(listPoint, FT.WHEAT) and not UWMStock.getProductionMakesOutput(listPoint, FT.BARLEY)
    and UWMStock.getProductionUsesInput(listPoint, FT.BARLEY) and not UWMStock.getProductionUsesInput(listPoint, FT.WHEAT))
local barePoint = {storage = newStorage({[FT.WHEAT] = 0})}
check("GOODS-012 with neither, a storage that can hold it", UWMStock.getProductionMakesOutput(barePoint, FT.WHEAT)
    and not UWMStock.getProductionMakesOutput(barePoint, FT.BARLEY) and UWMStock.getProductionUsesInput(barePoint, FT.WHEAT))
local setPoint = {inputFillTypeIds = {[FT.BARLEY] = true}, outputFillTypeIds = {}, storage = newStorage({[FT.WHEAT] = 0})}
check("GOODS-012 with sets, the sets decide (not the storage)", not UWMStock.getProductionMakesOutput(setPoint, FT.WHEAT)
    and UWMStock.getProductionUsesInput(setPoint, FT.BARLEY))

-- GOODS-013 .. GOODS-015
world()
local plant = powerPlant(1, 1000)
local l = select(3, post(10, {ft = FT.ELECTRICCHARGE, liters = 600}))
check("GOODS-013 free stock = stock less what is held", near(UWMStock.getAvailable(1, FT.ELECTRICCHARGE), 400))
storeOf(plant).fillLevels[FT.ELECTRICCHARGE] = 100
check("GOODS-013 never below 0", UWMStock.getAvailable(1, FT.ELECTRICCHARGE) == 0)
local old = UWMInvoice.new()
old.id, old.sellerFarmId, old.buyerFarmId, old.fillTypeIndex, old.state, old.reserve, old.owedLiters = 50, 1, 2, FT.ELECTRICCHARGE, S.ACTIVE, true, 300
M:addInvoice(old)
storeOf(plant).fillLevels[FT.ELECTRICCHARGE] = 1000
check("GOODS-030 an old reserved electricity invoice holds its owed liters too", near(M:getReservedLiters(1, FT.ELECTRICCHARGE), 900))
check("GOODS-013 an invoice's own hold doesn't count against itself", near(UWMStock.getAvailable(1, FT.ELECTRICCHARGE, old), 400))
old.state = S.DONE
check("GOODS-030 a finished one holds nothing", near(M:getReservedLiters(1, FT.ELECTRICCHARGE), 600))
world()
local a1 = pen(1, {[FT.LIQUIDMANURE] = 300})
local a2 = silo(1, {[FT.LIQUIDMANURE] = 500})
local taken = UWMStock.take(1, FT.LIQUIDMANURE, 400)
check("GOODS-014 taking empties the storages in order", near(taken, 400) and a1:getFillLevel(FT.LIQUIDMANURE) == 0 and near(a2:getFillLevel(FT.LIQUIDMANURE), 400))
check("GOODS-014 never more than there is", near(UWMStock.take(1, FT.LIQUIDMANURE, 9999), 400) and a2:getFillLevel(FT.LIQUIDMANURE) == 0)
local over = newStorage({[FT.MANURE] = 500}, 300)    -- over its capacity: setting clamps lower
add(newPlaceable(1, "spec_silo", {storages = {over}}))
check("GOODS-014 a storage over capacity counts only what was asked", near(UWMStock.take(1, FT.MANURE, 100), 100))
world()
local g1 = pen(1, {[FT.LIQUIDMANURE] = 900}, 1000)
local g2 = silo(1, {[FT.LIQUIDMANURE] = 0}, 500)
silo(1, {[FT.WHEAT] = 0}, 99999)
local left = UWMStock.giveBack(1, FT.LIQUIDMANURE, 800)
check("GOODS-015 giving back fills in order, returns what didn't fit", near(g1:getFillLevel(FT.LIQUIDMANURE), 1000)
    and near(g2:getFillLevel(FT.LIQUIDMANURE), 500) and near(left, 200), left)

-- GOODS-016 / GOODS-017
world()
local names = g_fillTypeManager.getFillTypeByIndex
g_fillTypeManager.getFillTypeByIndex = function(self, i)
    local t = names(self, i)
    if t and i == FT.BARLEY then t.title = "barley" end
    if t and i == FT.WHEAT then t.title = "Wheat" end
    return t
end
silo(1, {[FT.WHEAT] = 10, [FT.BARLEY] = 0.5})
check("GOODS-016 under 1 liter free is not listed", #UWMStock.getBulkGoods(1) == 1 and UWMStock.getBulkGoods(1)[1].fillTypeIndex == FT.WHEAT)
silo(1, {[FT.BARLEY] = 5})
local goods = UWMStock.getBulkGoods(1)
check("GOODS-016 A to Z with case ignored, with the free amount", #goods == 2 and goods[1].name == "barley" and goods[2].name == "Wheat"
    and near(goods[1].liters, 5.5) and near(goods[2].liters, 10))
local all = UWMStock.getAllBulkGoods()
check("GOODS-016 every bulk good in the game, A to Z", #all == 2 and all[1].fillTypeIndex == FT.BARLEY and all[2].fillTypeIndex == FT.WHEAT)
g_fillTypeManager.getFillTypeByIndex = names
world()
local u = powerUser(2, 0, 100, "Bakery")
production(2, {}, nil, {FT.ELECTRICCHARGE}, {}, "Generator")
powerUser(3, 0, 100, "Other farm")
local targets = UWMStock.getElectricityTargets(2)
check("GOODS-017 a farm's electricity users with names", #targets == 1 and targets[1].name == "Bakery" and targets[1].placeable == u)

-- GOODS-018
world()
local t1 = powerUser(2, 900, 1000, "T1")
local t2 = powerUser(2, 0, 500, "T2")
local foreign = powerUser(3, 0, 1000, "Foreign")
local notProduction = add(newPlaceable(2, "spec_silo", {storages = {}}))
local fake = {targets = {"missing", foreign.uid, notProduction.uid, t2.uid, t1.uid}, buyerFarmId = 2}
local resolved = UWMStock.resolveTargets(fake)
check("GOODS-018 only existing productions of the buyer, in the order chosen", #resolved == 2 and resolved[1] == storeOf(t2) and resolved[2] == storeOf(t1))
check("GOODS-018 their free room", near(UWMStock.getElectricitySpace(fake), 600))
local put = UWMStock.putElectricity(fake, 550)
check("GOODS-018 electricity fills them in that order", near(put, 550) and near(storeOf(t2):getFillLevel(FT.ELECTRICCHARGE), 500)
    and near(storeOf(t1):getFillLevel(FT.ELECTRICCHARGE), 950))

-- GOODS-031: the hold at the farm's own stations
world()
local pp = powerPlant(1, 1000)
post(10, {ft = FT.ELECTRICCHARGE, liters = 700})
local station = {isServer = true, owningPlaceable = pp}
local function super(_, _, _, _, delta) return delta end
check("GOODS-031 the farm's own vehicle gets only the free 300", near(UWMStock.addFillLevelToFillableObject(station, super, newTanker(1, 9999), 1, FT.ELECTRICCHARGE, 500), 300))
check("GOODS-031 another farm's vehicle is not cut", near(UWMStock.addFillLevelToFillableObject(station, super, newTanker(2, 9999), 1, FT.ELECTRICCHARGE, 500), 500))
UWMStock.isMovingGoods = true
check("GOODS-031 the mod's own moves are not cut", near(UWMStock.addFillLevelToFillableObject(station, super, newTanker(1, 9999), 1, FT.ELECTRICCHARGE, 500), 500))
UWMStock.isMovingGoods = false
storeOf(pp).fillLevels[FT.ELECTRICCHARGE] = 700
check("GOODS-031 nothing free: nothing loads", UWMStock.addFillLevelToFillableObject(station, super, newTanker(1, 9999), 1, FT.ELECTRICCHARGE, 500) == 0)
station.isServer = false
check("GOODS-031 only the server cuts", near(UWMStock.addFillLevelToFillableObject(station, super, newTanker(1, 9999), 1, FT.ELECTRICCHARGE, 500), 500))
check("GOODS-031 a good with nothing held is not cut", near(UWMStock.addFillLevelToFillableObject({isServer = true, owningPlaceable = pp}, super,
    newTanker(1, 9999), 1, FT.LIQUIDMANURE, 500), 500))

-- GOODS-033 / GOODS-034
local chainCalls = 0
local function autoSell(c, x) chainCalls = chainCalls + 1 return "r", x end
local r1, r2 = UWMStock.updateProductionSales({isServer = false, productionPoints = {}}, autoSell, 5)
check("GOODS-033 on a client the update is the game's own", r1 == "r" and r2 == 5 and chainCalls == 1)
local saved = UWM.manager
UWM.manager = nil
r1, r2 = UWMStock.updateProductionSales({isServer = true, productionPoints = {}}, autoSell, 6)
UWM.manager = saved
check("GOODS-033 without a manager too", r1 == "r" and r2 == 6 and chainCalls == 2)
local gameUpdate = function(chain, dt) return "game", dt end
ProductionChainManager = {update = gameUpdate}
UWMStock.installProductionHooks()
local hooked = ProductionChainManager.update
UWMStock.installProductionHooks()
check("GOODS-034 installed once", ProductionChainManager.update == hooked and hooked ~= gameUpdate and ProductionChainManager.uwmSalesHooked)
ProductionChainManager.uwmSalesHandler = function(chain, superFunc, dt) return "handler", superFunc(chain, dt) end
local x, y, z = ProductionChainManager.update({}, 7)
check("GOODS-034 the update calls the latest handler, which can call the game's", x == "handler" and y == "game" and z == 7)
ProductionChainManager = nil
UWMStock.installProductionHooks()
check("GOODS-034 no production chain: nothing installed", ProductionChainManager == nil)

-- GOODS-040 .. GOODS-043
world()
UWMDepot.getPalletSpawner = function() return nil end
newPallet(1, FT.HONEY, 500)
local okMove, keyMove = M:getCanMoveToDepot(1, FT.HONEY, 600, true)
check("GOODS-040 pallet goods must be free on the farm's pallets", not okMove and keyMove == "uwm_error_noStock")
check("GOODS-040 ... and come off them", near(M:moveToDepot(1, FT.HONEY, 300, true), 300) and near(UWMPallets.getStock(1, FT.HONEY), 200))
check("GOODS-040 nothing to move: 0", M:moveToDepot(1, FT.HONEY, 0.005, true) == 0)
M.depotReturns = {{farmId = 1, fillTypeIndex = FT.HONEY, liters = 100, isPallet = true}, {farmId = 1, fillTypeIndex = FT.HONEY, liters = 40}}
check("GOODS-041 a farm's goods in the depot: pallets, loose, both", near(M:getDepotLitersOf(1, FT.HONEY, true), 100)
    and near(M:getDepotLitersOf(1, FT.HONEY, false), 40) and near(M:getDepotLitersOf(1, FT.HONEY), 140) and M:getDepotLitersOf(2, FT.HONEY) == 0)
world()
local home = silo(1, {[FT.MANURE] = 900}, 1000)
M:returnFromDepot(1, FT.MANURE, 300)
check("GOODS-042 what doesn't fit waits in the depot", near(home:getFillLevel(FT.MANURE), 1000) and #M.depotReturns == 1
    and near(M.depotReturns[1].liters, 200) and M.depotReturns[1].isPallet == nil)
M:returnFromDepot(1, FT.HONEY, 1500, true, 5000)
check("GOODS-042 pallet goods go home as pallets of their size", #M.depotReturns == 2 and M.depotReturns[2].isPallet
    and M.depotReturns[2].palletSize == 5000 and near(UWMPallets.getQueued(M.depotReturns[2]), 1500))
home.fillLevels[FT.MANURE] = 500
UWMPallets.reset()
M:onDayChanged()
check("GOODS-043 next day: the loose goods go home, the pallet return stays and is queued again", #M.depotReturns == 1
    and M.depotReturns[1].isPallet and near(home:getFillLevel(FT.MANURE), 700) and near(UWMPallets.getQueued(M.depotReturns[1]), 1500))

-- GOODS-044: an offer whose seller has less than is left
world()
local st = silo(1, {[FT.LIQUIDMANURE] = 4000})
local oldOffer = UWMListing.new()
oldOffer.id, oldOffer.farmId, oldOffer.fillTypeIndex, oldOffer.liters, oldOffer.remaining = 3, 1, FT.LIQUIDMANURE, 10000, 10000
M:addListing(oldOffer)
local pallet = UWMListing.new()
pallet.id, pallet.farmId, pallet.fillTypeIndex, pallet.liters, pallet.remaining, pallet.isPallet = 4, 1, FT.HONEY, 100, 100, true
M:addListing(pallet)
M.needsDepotMove = true
M:update(0)
check("GOODS-044 a sell order keeps only what really moved", near(oldOffer.depotLiters, 4000) and near(oldOffer.remaining, 4000)
    and st:getFillLevel(FT.LIQUIDMANURE) == 0 and not M.needsDepotMove)
check("GOODS-044 pallet orders are not moved", pallet.depotLiters == 0 and pallet.remaining == 100)

return done()
