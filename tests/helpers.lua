-- Shared helpers for the test files (loaded after tests/stubs.lua and the mod's scripts, see tests/run_all.py).
-- check("ID text", condition, info) counts one check; done() returns the number of failed checks.

LOG = {}            -- every line the mod printed (not the PASS / FAIL lines)
local rawPrint = print
print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
    local line = table.concat(parts, " ")
    if line:sub(1, 5) ~= "PASS " and line:sub(1, 5) ~= "FAIL " then
        table.insert(LOG, line)
    end
    rawPrint(line)
end
Logging.warning = function(f, ...) print("WARNING " .. string.format(f, ...)) end
Logging.xmlWarning = function(_, f, ...) print("XMLWARNING " .. string.format(f, ...)) end
Logging.xmlError = function(_, f, ...) print("XMLERROR " .. string.format(f, ...)) end

local passed, failed = 0, 0
function check(name, cond, info)
    if cond then
        passed = passed + 1
        print("PASS " .. name)
    else
        failed = failed + 1
        print("FAIL " .. name .. (info ~= nil and ("  " .. tostring(info)) or ""))
    end
end
function done()
    return failed
end
function near(a, b, eps)
    return a ~= nil and b ~= nil and math.abs(a - b) < (eps or 0.01)
end
function logHas(part)
    for _, line in ipairs(LOG) do
        if line:find(part, 1, true) then return true end
    end
    return false
end
function contains(text, part)
    return text ~= nil and text:find(part, 1, true) ~= nil
end
function T(key) return UWM_TEXTS[key] end

-- every event the server broadcasts, and every money booking
EVENTS = {}
g_server.broadcastEvent = function(_, ev)
    table.insert(EVENTS, ev)
    if ev.key then
        table.insert(notifications, ev.farmId .. ":" .. ev.key)
        table.insert(notificationDetails, ev.detail or "")
    end
end
MONEY = {}
g_currentMission.addMoney = function(_, amount, farmId, moneyType, addChange)
    table.insert(MONEY, {amount = amount, farmId = farmId, moneyType = moneyType})
    farms[farmId].money = farms[farmId].money + amount
end
-- notifications sent to one farm with one key: list of details
function notes(farmId, key)
    local found = {}
    for _, ev in ipairs(EVENTS) do
        if ev.key ~= nil and ev.farmId == farmId and ev.key == key then
            table.insert(found, ev)
        end
    end
    return found
end
function clearEvents()
    EVENTS, notifications, notificationDetails, MONEY = {}, {}, {}, {}
end

-- a fresh world: no placeables, every farm 10,000, a new manager; with a depot of farm 1 (farms 2 and 3 members)
-- unless opts.noDepot; opts.upkeep = the depot's daily upkeep
M = nil
DEPOT = nil
function world(opts)
    opts = opts or {}
    g_currentMission.placeableSystem.placeables = {}
    g_currentMission.vehicleSystem.vehicles = {}
    g_currentMission.environment.currentMonotonicDay = opts.day or 1
    g_currentMission.missionDynamicInfo.isMultiplayer = opts.singleplayer ~= true
    for id, f in pairs(farms) do
        f.money = opts.money or 10000
        f.members = nil
        f.name = "Farm" .. id
    end
    UWMPallets.reset()
    PlayerTradingPlus:loadMap("")
    M = PlayerTradingPlus.manager
    removeDepots()
    DEPOT = nil
    if not opts.noDepot then
        DEPOT = newDepot(1, opts.upkeep or 0)
        M.members[2] = UWMManager.newMember(UWMManager.MEMBER.MEMBER)
        M.members[3] = UWMManager.newMember(UWMManager.MEMBER.MEMBER)
    end
    clearEvents()
    return M
end
function add(p)
    table.insert(g_currentMission.placeableSystem.placeables, p)
    return p
end
-- storages on placeables of a farm
function silo(farmId, levels, capacity)
    return add(newPlaceable(farmId, "spec_silo", {storages = {newStorage(levels, capacity or 10000000)}}, "Silo")).spec_silo.storages[1]
end
function pen(farmId, levels, capacity)
    return add(newPlaceable(farmId, "spec_husbandry", {storage = newStorage(levels, capacity or 10000000)}, "Barn")).spec_husbandry.storage
end
function heap(farmId, levels, capacity)
    return add(newPlaceable(farmId, "spec_manureHeap", {manureHeap = newStorage(levels, capacity or 10000000)}, "Heap")).spec_manureHeap.manureHeap
end
-- a production point that makes (outputs) or uses (inputs) the given fill types
function production(farmId, levels, capacity, outputs, inputs, name)
    local point = {storage = newStorage(levels, capacity or 10000000), outputFillTypeIds = {}, inputFillTypeIds = {}}
    for _, ft in ipairs(outputs or {}) do point.outputFillTypeIds[ft] = true end
    for _, ft in ipairs(inputs or {}) do point.inputFillTypeIds[ft] = true end
    point.getOwnerFarmId = function() return farmId end
    return add(newPlaceable(farmId, "spec_productionPoint", {productionPoint = point}, name or "Production"))
end
function powerPlant(farmId, kWh, capacity)
    return production(farmId, {[FillType.ELECTRICCHARGE] = kWh}, capacity, {FillType.ELECTRICCHARGE}, {}, "Biogas")
end
function powerUser(farmId, kWh, capacity, name)
    return production(farmId, {[FillType.ELECTRICCHARGE] = kWh or 0}, capacity or 100000, {}, {FillType.ELECTRICCHARGE}, name or "Bakery")
end
function storeOf(p) return p.spec_productionPoint.productionPoint.storage end

-- users: farm n's manager is user n * 10
function req(user, action, data)
    return M:handleRequest(action, user, data or {})
end
A = UWMManager.ACTION
S = UWMInvoice.STATE
LS = UWMListing.STATE
FT = FillType
-- an invoice as the form sends it
function inv(t)
    local i = UWMInvoice.new()
    i.sellerFarmId, i.buyerFarmId, i.fillTypeIndex = t.seller or 1, t.buyer or 2, t.ft or FT.LIQUIDMANURE
    i.amountMode = t.all and UWMInvoice.AMOUNT.ALL or UWMInvoice.AMOUNT.FIXED
    i.liters, i.pricePer1000, i.repeatDays = t.liters or 1000, t.price or 10, t.rep or 0
    i.discountPercent, i.reserve = t.discount or 0, t.reserve or false
    i.isPallet, i.palletSize = t.pallet or false, t.size or 1000
    return i
end
-- user sends the invoice; returns ok, key, the new invoice (or nil)
function send(user, t, targets)
    local before = #M.invoices
    local ok, key = req(user, A.CREATE, {invoice = inv(t), targets = targets})
    return ok, key, (#M.invoices > before) and M.invoices[#M.invoices] or nil
end
function listingData(t)
    local l = UWMListing.new()
    l.kind = t.wanted and UWMListing.KIND.WANTED or UWMListing.KIND.OFFER
    if t.kind ~= nil then l.kind = t.kind end
    l.fillTypeIndex, l.liters, l.pricePer1000 = t.ft or FT.LIQUIDMANURE, t.liters or 1000, t.price or 10
    l.discountPercent, l.isPallet, l.palletSize = t.discount or 0, t.pallet or false, t.size or 1000
    return l
end
function post(user, t, targets)
    local before = #M.listings
    local ok, key = req(user, A.POST_LISTING, {listing = listingData(t), targets = targets})
    return ok, key, (#M.listings > before) and M.listings[#M.listings] or nil
end
function lastInvoice() return M.invoices[#M.invoices] end
function syncNow()
    M.syncTimer = 0
    M:update(0)
end

-- GUI stand-ins: an element records what the scripts set on it
Element = {}
Element.__index = Element
function El(id)
    return setmetatable({id = id, text = "", visible = true, disabled = false, calls = {}, attributes = {}}, Element)
end
function Element:setText(t) self.text = t end
function Element:getText() return self.text end
function Element:setVisible(v) self.visible = v end
function Element:getIsVisible() return self.visible end
function Element:setDisabled(d) self.disabled = d end
function Element:setImageFilename(f) self.image = f end
function Element:setImageUVs(_, ...) self.uvs = {...} end
function Element:setImageColor(_, r, g, b, a) self.color = {r, g, b, a} end
function Element:setTextColor(r, g, b, a) self.textColor = {r, g, b, a} end
function Element:setAlpha(a) self.alpha = a end
function Element:setSelected(s) self.selected = s end
function Element:setState(s) self.state = s end
function Element:setTexts(t) self.texts = t end
function Element:reloadData() self.reloads = (self.reloads or 0) + 1 end
function Element:setDataSource(s) self.dataSource = s end
function Element:setDelegate(d) self.delegate = d end
function Element:setSelectedItem(section, index) self.selectedIndex = index end
function Element:getAttribute(name)
    self.attributes[name] = self.attributes[name] or El(name)
    return self.attributes[name]
end
GuiUtils = {getUVs = function(rect, size)
    return {rect[1] / size[1], 1 - (rect[2] + rect[4]) / size[2], rect[1] / size[1], 1 - rect[2] / size[2],
        (rect[1] + rect[3]) / size[1], 1 - (rect[2] + rect[4]) / size[2], (rect[1] + rect[3]) / size[1], 1 - rect[2] / size[2]}
end}
FOCUSED = nil
FocusManager = {setFocus = function(_, e) FOCUSED = e end, getFocusedElement = function() return FOCUSED end}
GUI = {loaded = {}, shown = {}, dialogs = {}}
g_gui = {
    screenControllers = {},
    loadGui = function(_, file, name, controller) table.insert(GUI.loaded, {file = file, name = name, controller = controller}) end,
    showDialog = function(_, name) table.insert(GUI.dialogs, name) end,
    showGui = function(_, name) table.insert(GUI.shown, name) end
}
-- a dialog instance with every element id of its GUI XML
function withElements(dialog, ids)
    for _, id in ipairs(ids) do dialog[id] = El(id) end
    dialog.close = function(self) self.closed = true end
    return dialog
end
