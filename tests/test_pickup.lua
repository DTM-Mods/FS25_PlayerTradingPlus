-- Collecting at the depot's load triggers (docs/specs/pickup.md)
local ok, key, i

-- PICK-001 / PICK-002: what a farm may load
world()
silo(1, {[FT.LIQUIDMANURE] = 50000, [FT.MANURE] = 50000})
ok, key, i = send(10, {ft = FT.MANURE, liters = 2000, price = 1})
req(20, A.ACCEPT, {invoiceId = i.id})
local slurryOnly = newDepotStation(DEPOT)
slurryOnly.storage = newStorage({[FT.LIQUIDMANURE] = 0})
check("PICK-001 paid manure doesn't open a slurry-only station", not slurryOnly:getIsFillAllowedToFarm(2))
local both = newDepotStation(DEPOT)
check("PICK-001 ... but the station that takes manure", both:getIsFillAllowedToFarm(2))
i.depotLiters = 1500
check("PICK-002 collectable = the smaller of owed and in the depot", near(M:getCollectableLiters(2, FT.MANURE), 1500))
i.owedLiters, i.depotLiters = 0.4, 0.4
check("PICK-002 0.5 liters or less doesn't show", both:getAllFillLevels(2)[FT.MANURE] == nil and not both:getIsFillAllowedToFarm(2))
i.owedLiters, i.depotLiters = 2000, 2000
i.state = S.PENDING
check("PICK-002 only running invoices count", M:getCollectableLiters(2, FT.MANURE) == 0)
i.state = S.ACTIVE
check("PICK-002 only as the buyer", M:getCollectableLiters(1, FT.MANURE) == 0)
check("PICK-002 a seller filter counts only that seller", M:getCollectableLiters(2, FT.MANURE, 1) == 2000 and M:getCollectableLiters(2, FT.MANURE, 3) == 0)
i.isPallet = true
check("PICK-002 pallet invoices never count", M:getCollectableLiters(2, FT.MANURE) == 0)
i.isPallet = false
check("PICK-001 no farm: not allowed", not both:getIsFillAllowedToFarm(nil))
local saved = PlayerTradingPlus.manager
PlayerTradingPlus.manager = nil
check("PICK-001 no manager: not allowed, empty list", not both:getIsFillAllowedToFarm(2) and next((both:getAllFillLevels(2))) == nil)
PlayerTradingPlus.manager = saved

-- PICK-010 / PICK-011: loading for the vehicle's farm, oldest invoice first
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
local _, _, first = send(10, {liters = 1000, price = 1})
req(20, A.ACCEPT, {invoiceId = first.id})
local _, _, second = send(10, {liters = 1000, price = 1})
req(20, A.ACCEPT, {invoiceId = second.id})
local station = newDepotStation(DEPOT)
local owned = newTanker(2, 1500)
owned.getActiveFarm = nil
owned.getOwnerFarmId = function() return 2 end
local got = station:addFillLevelToFillableObject(owned, 1, FT.LIQUIDMANURE, 1200, nil, nil)
check("PICK-010 a vehicle without an active farm loads for its owner farm", near(got, 1200), got)
check("PICK-011 oldest invoice first", first.owedLiters == 0 and near(second.owedLiters, 800) and first.state == S.DONE)
got = station:addFillLevelToFillableObject(owned, 1, FT.LIQUIDMANURE, 1200, nil, nil)
check("PICK-011 no more than the vehicle has room for", near(got, 300) and near(second.owedLiters, 500))
check("PICK-010 the farm of an object: active farm, owner, or none", UWMPickup.getFarmIdForObject(nil) == nil
    and UWMPickup.getFarmIdForObject({}) == nil and UWMPickup.getFarmIdForObject({getActiveFarm = function() return 3 end}) == 3)

-- PICK-012: what the vehicle didn't take goes back into the newest invoice
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
_, _, first = send(10, {liters = 1000, price = 1})
req(20, A.ACCEPT, {invoiceId = first.id})
station = newDepotStation(DEPOT)
local leaky = newTanker(2, 5000)
leaky.addFillUnitFillLevel = function(self, _, _, delta) self.level = self.level + delta / 2 return delta / 2 end
got = station:addFillLevelToFillableObject(leaky, 1, FT.LIQUIDMANURE, 1000, nil, nil)
check("PICK-012 half taken: 500 back, the invoice is running again", near(got, 500) and first.state == S.ACTIVE and first.finishedDay == 0
    and near(first.owedLiters, 500) and near(first.depotLiters, 500) and near(first.totalLiters, 500))

-- PICK-013: nothing loads
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
_, _, first = send(10, {liters = 1000, price = 1})
req(20, A.ACCEPT, {invoiceId = first.id})
station = newDepotStation(DEPOT)
station.isServer = false
check("PICK-013 on a client nothing loads", station:addFillLevelToFillableObject(newTanker(2, 999), 1, FT.LIQUIDMANURE, 500) == 0)
station.isServer = true
check("PICK-013 an amount of 0 or less", station:addFillLevelToFillableObject(newTanker(2, 999), 1, FT.LIQUIDMANURE, 0) == 0
    and station:addFillLevelToFillableObject(newTanker(2, 999), 1, FT.LIQUIDMANURE, nil) == 0)
check("PICK-013 a vehicle without a farm", station:addFillLevelToFillableObject({getFillUnitFreeCapacity = function() return 999 end}, 1, FT.LIQUIDMANURE, 500) == 0)
local full = newTanker(2, 0)
check("PICK-013 a full vehicle", station:addFillLevelToFillableObject(full, 1, FT.LIQUIDMANURE, 500) == 0 and near(first.owedLiters, 1000))

-- PICK-014: fully collected
clearEvents()
M.syncDirty, M.syncTimer = false, 500
got = station:addFillLevelToFillableObject(newTanker(2, 5000), 1, FT.LIQUIDMANURE, 5000)
check("PICK-014 done, the seller told uwm_notify_collected, both get a receipt", near(got, 1000) and first.state == S.DONE
    and notes(1, "uwm_notify_collected")[1] ~= nil and #notes(1, "uwm_notify_receipt") == 1 and #notes(2, "uwm_notify_receipt") == 1)
check("NET-020 collecting marks the state changed without restarting the second", M.syncDirty == true and M.syncTimer == 500)

-- PICK-020: an ordinary station keeps the game's rules
world()
local p = add(newPlaceable(1, "spec_silo", {storages = {newStorage({[FT.WHEAT] = 1000})}}))
local own = newStation(p, p.spec_silo.storages[1])
check("PICK-020 the game decides who may load at an ordinary station", own:getIsFillAllowedToFarm(1) and not own:getIsFillAllowedToFarm(2))
check("PICK-020 and what its list shows", near(own:getAllFillLevels(1)[FT.WHEAT], 1000))

-- PICK-021 / PICK-022: the hooks
check("PICK-021 installed once per game run", LoadingStation.uwmPickupHooked == true)
local hooked = LoadingStation.getIsFillAllowedToFarm
UWMPickup.installHooks()
check("PICK-021 a second install wraps nothing again", LoadingStation.getIsFillAllowedToFarm == hooked)
UWMPickup.removeHooks()
local depotStation = newDepotStation(DEPOT)
check("PICK-021 after unloading even a depot station is the game's own (owner rule)", depotStation:getIsFillAllowedToFarm(1)
    and not depotStation:getIsFillAllowedToFarm(2))
UWMPickup.installHooks()
local savedLS = LoadingStation
LoadingStation = nil
LOG = {}
UWMPickup.installHooks()
check("PICK-022 no loading station class: logged", logHas("LoadingStation not found"))
LoadingStation = {getIsFillAllowedToFarm = function() return true end}
LOG = {}
UWMPickup.installHooks()
check("PICK-022 a missing function is logged", logHas("LoadingStation.getAllFillLevels not found")
    and logHas("LoadingStation.addFillLevelToFillableObject not found"))
LoadingStation = savedLS

return done()
