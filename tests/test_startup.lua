-- Startup and the game hooks (docs/specs/package.md, messages.md MSG-001 / MSG-040, multiplayer NET-011, savegame SAVE-001)
local UWM = PlayerTradingPlus

-- MOD-013: the finance statistics were added when the script loaded
local names = {}
for i, n in ipairs(FinanceStats.statNames) do names[n] = (names[n] or 0) + 1; check("MOD-013 stat index " .. n, FinanceStats.statNameToIndex[n] == i) end
check("MOD-013 four finance statistics, each once", #FinanceStats.statNames == 4 and names.uwmIncome == 1 and names.uwmExpense == 1
    and names.uwmDepotIncome == 1 and names.uwmDepotExpense == 1, #FinanceStats.statNames)

-- MOD-011: money types registered once per game run
local registered = {}
MoneyType.register = function(name, title) table.insert(registered, name .. "=" .. title) return "MT_" .. name end
local subscribed = {}
g_messageCenter.subscribe = function(_, msg, fn, target) table.insert(subscribed, {msg = msg, fn = fn, target = target}) end
ProductionChainManager = {update = function() return "chain" end}
UWM:loadMap("")
check("MOD-011 the four money types with their titles", #registered == 4 and registered[1] == "uwmIncome=uwm_finance_income"
    and registered[2] == "uwmExpense=uwm_finance_expense" and registered[3] == "uwmDepotIncome=uwm_finance_depotIncome"
    and registered[4] == "uwmDepotExpense=uwm_finance_depotExpense", table.concat(registered, " "))
check("MOD-011 trade money uses them", MoneyType.UWM_INCOME == "MT_uwmIncome" and MoneyType.UWM_EXPENSE == "MT_uwmExpense"
    and MoneyType.UWM_DEPOT_INCOME == "MT_uwmDepotIncome" and MoneyType.UWM_DEPOT_EXPENSE == "MT_uwmDepotExpense")
UWM:loadMap("")
check("MOD-011 a second savegame in the same run registers nothing again", #registered == 4 and MoneyType.UWM_INCOME == "MT_uwmIncome")

-- MOD-012: no MoneyType.register in the game
MoneyType.UWM_INCOME, MoneyType.UWM_EXPENSE, MoneyType.UWM_DEPOT_INCOME, MoneyType.UWM_DEPOT_EXPENSE = nil, nil, nil, nil
MoneyType.register = nil
MoneyType.SOLD_PRODUCTS, MoneyType.BOUGHT_MATERIALS, MoneyType.PROPERTY_INCOME, MoneyType.PROPERTY_MAINTENANCE = "SP", "BM", "PI", "PM"
UWM:loadMap("")
check("MOD-012 fallbacks: sold products / bought materials / property income / property maintenance",
    MoneyType.UWM_INCOME == "SP" and MoneyType.UWM_EXPENSE == "BM" and MoneyType.UWM_DEPOT_INCOME == "PI" and MoneyType.UWM_DEPOT_EXPENSE == "PM")

-- MOD-010: the goods in menu order, a missing fill type left out and logged
check("MOD-010 goods: electricity, slurry, manure", #UWM.goods == 3 and UWM.goods[1].fillTypeIndex == FillType.ELECTRICCHARGE
    and UWM.goods[1].textKey == "uwm_good_electricity" and UWM.goods[2].fillTypeIndex == FillType.LIQUIDMANURE
    and UWM.goods[2].textKey == "uwm_good_slurry" and UWM.goods[3].fillTypeIndex == FillType.MANURE and UWM.goods[3].textKey == "uwm_good_manure")
check("MOD-010 the goods' names", T("uwm_good_electricity") == "Electricity" and T("uwm_good_slurry") == "Slurry" and T("uwm_good_manure") == "Manure")
local byName = g_fillTypeManager.getFillTypeIndexByName
g_fillTypeManager.getFillTypeIndexByName = function(self, n) if n == "MANURE" then return nil end return byName(self, n) end
LOG = {}
UWM:loadMap("")
g_fillTypeManager.getFillTypeIndexByName = byName
check("MOD-010 a fill type the game lacks is left out", #UWM.goods == 2 and UWM.getGood(FillType.MANURE) == nil)
check("MOD-010 ... and named in the log", logHas("fill type MANURE not in this game"), table.concat(LOG, " | "))

-- MOD-014: server or client manager
g_currentMission.getIsServer = function() return false end
UWM:loadMap("")
check("MOD-014 a client's manager doesn't run the rules", UWM.manager ~= nil and UWM.manager.isServer == false)
g_currentMission.getIsServer = function() return true end
subscribed = {}
UWM:loadMap("")
check("MOD-014 the server's manager runs them", UWM.manager.isServer == true)

-- MOD-015: subscriptions and hooks
local day, period
for _, s in ipairs(subscribed) do
    if s.msg == MessageType.DAY_CHANGED then day = s end
    if s.msg == MessageType.PERIOD_CHANGED then period = s end
end
local ran = {}
UWM.manager.onDayChanged = function() table.insert(ran, "day") end
UWM.manager.onPeriodChanged = function() table.insert(ran, "period") end
day.fn(day.target)
period.fn(period.target)
check("MOD-015 day and period changes reach the manager", day ~= nil and period ~= nil and ran[1] == "day" and ran[2] == "period")
check("MOD-015 pickup and production sale hooks installed", LoadingStation.uwmPickupHandler == UWMPickup
    and ProductionChainManager.uwmSalesHandler == UWMStock.updateProductionSales and ProductionChainManager.uwmSalesHooked == true)
local savedPeriod = MessageType.PERIOD_CHANGED
MessageType.PERIOD_CHANGED = nil
subscribed = {}
UWM:loadMap("")
MessageType.PERIOD_CHANGED = savedPeriod
check("MOD-015 a game without period changes: only the day change", #subscribed == 1 and subscribed[1].msg == MessageType.DAY_CHANGED)

-- MOD-016: every frame: restore swapped storages first, then the manager's update
local real = newStorage({})
local point = {storage = {}}
table.insert(UWMStock.swappedStorages, {point = point, storage = real})
local sawSwapped, gotDt = nil, nil
UWM.manager.update = function(self, dt) sawSwapped = #UWMStock.swappedStorages gotDt = dt end
UWM:update(16)
check("MOD-016 storages restored before the manager's update", point.storage == real and sawSwapped == 0 and gotDt == 16)

-- MOD-017: unload
local unsubscribed, deleted, manager = nil, false, UWM.manager
g_messageCenter.unsubscribeAll = function(_, target) unsubscribed = target end
manager.delete = function() deleted = true end
UWMFrame.instance = {}
table.insert(UWMStock.swappedStorages, {point = point, storage = real})
point.storage = {}
UWM:deleteMap()
check("MOD-017 unload: storages back, unsubscribed, handler gone, manager deleted, page forgotten", point.storage == real
    and unsubscribed == UWM and LoadingStation.uwmPickupHandler == nil and deleted and UWM.manager == nil and UWMFrame.instance == nil)

-- MOD-019: after mission loading the four GUIs are registered
local regs = {}
UWMFrame.register = function() table.insert(regs, "frame") end
UWMOrderDialog.register = function() table.insert(regs, "form") end
UWMCoopDialog.register = function() table.insert(regs, "coop") end
UWMApproveDialog.register = function() table.insert(regs, "approve") end
Mission00.loadMission00Finished({})
check("MOD-019 page, form, CO-OP and Approve registered", table.concat(regs, ",") == "frame,form,coop,approve", table.concat(regs, ","))

-- NET-011: a joining player gets the whole state
UWM:loadMap("")
local sentTo = {}
local conn = {sendEvent = function(_, ev) table.insert(sentTo, ev) end}
FSBaseMission.sendInitialClientState({}, conn, {}, {})
check("NET-011 a joining player gets a sync of the manager", #sentTo == 1 and sentTo[1].manager == UWM.manager
    and getmetatable(sentTo[1]).__index == UWMSyncEvent)

-- SAVE-001: saving next to items.xml, server only
local savedTo = nil
UWM.manager.saveToXMLFile = function(_, f) savedTo = f end
ItemSystem.save({}, "C:/games/savegame3/items.xml")
check("SAVE-001 the server writes playerTradingPlus.xml next to items.xml", savedTo == "C:/games/savegame3/playerTradingPlus.xml", savedTo)
savedTo = nil
ItemSystem.save({}, "C:\\tmp\\save_tmp\\items.xml")
check("SAVE-001 also with backslashes", savedTo == "C:\\tmp\\save_tmp/playerTradingPlus.xml", savedTo)
savedTo = nil
UWM.manager.isServer = false
ItemSystem.save({}, "C:/games/savegame3/items.xml")
check("SAVE-001 a client writes nothing", savedTo == nil)
UWM.manager.isServer = true

-- MSG-001: the mod's own texts
local asked = {}
local i18nGet = g_i18n.getText
g_i18n.getText = function(self, key, modName) table.insert(asked, tostring(key) .. "@" .. tostring(modName)) return i18nGet(self, key) end
local text = UWM.getText("uwm_good_slurry")
g_i18n.getText = i18nGet
check("MSG-001 texts are read from the mod's l10n", text == "Slurry" and asked[1] == "uwm_good_slurry@FS25_PlayerTradingPlus", asked[1])

-- MSG-040: finance texts without a mod environment are answered from the mod's texts
local superArgs = {}
local function super(_, t, env) table.insert(superArgs, tostring(t) .. "@" .. tostring(env)) return "x" end
for _, key in ipairs({"finance_uwmIncome", "finance_uwmExpense", "finance_uwmDepotIncome", "finance_uwmDepotExpense",
    "uwm_finance_income", "uwm_finance_expense", "uwm_finance_depotIncome", "uwm_finance_depotExpense"}) do
    I18N.uwmTextHandler({}, super, key, nil)
end
I18N.uwmTextHandler({}, super, "finance_other", nil)
I18N.uwmTextHandler({}, super, "finance_uwmIncome", "SomeMod")
local allMine = true
for i = 1, 8 do allMine = allMine and superArgs[i]:sub(-23) == "@FS25_PlayerTradingPlus" end
check("MSG-040 the eight finance texts come from this mod", allMine, table.concat(superArgs, " "))
check("MSG-040 other texts and lookups with a mod are unchanged", superArgs[9] == "finance_other@nil" and superArgs[10] == "finance_uwmIncome@SomeMod",
    superArgs[9] .. " " .. superArgs[10])
check("MSG-040 the finance rows read 'Player trade sales' / 'Player trade purchases' / depot upkeep",
    T("finance_uwmIncome") == "Player trade sales" and T("finance_uwmExpense") == "Player trade purchases"
    and T("uwm_finance_income") == "Player trade sales" and T("uwm_finance_expense") == "Player trade purchases"
    and T("finance_uwmDepotIncome") == "Depot upkeep shares" and T("finance_uwmDepotExpense") == "Depot upkeep share")
local handlerCalls = 0
local oldHandler = I18N.uwmTextHandler
I18N.uwmTextHandler = function(i18n, superFunc, t, env) handlerCalls = handlerCalls + 1 return superFunc(i18n, t, env) end
I18N.getText({}, "finance_uwmIncome", nil)
I18N.uwmTextHandler = oldHandler
check("MSG-040 the game's text lookup goes through the handler", handlerCalls == 1)

-- MOD-018: loading the script again (a second savegame) hooks nothing twice and uses the new handlers
local save1, join1, loaded1, text1 = ItemSystem.save, FSBaseMission.sendInitialClientState, Mission00.loadMission00Finished, I18N.getText
local saveHandler1 = ItemSystem.uwmSaveHandler
dofile(MOD_DIR .. "/scripts/PlayerTradingPlus.lua")
check("MOD-018 the hooked functions are not wrapped again", ItemSystem.save == save1 and FSBaseMission.sendInitialClientState == join1
    and Mission00.loadMission00Finished == loaded1 and I18N.getText == text1)
check("MOD-018 ... and they call the new handlers", ItemSystem.uwmSaveHandler ~= saveHandler1 and ItemSystem.uwmSaveHandler ~= nil)
check("MOD-013 a second load adds no statistic twice", #FinanceStats.statNames == 4)
local calls = 0
PlayerTradingPlus.manager = {isServer = true, saveToXMLFile = function() calls = calls + 1 end}
ItemSystem.save({}, "C:/a/items.xml")
check("MOD-018 one save writes once, through the new code", calls == 1, calls)

return done()
