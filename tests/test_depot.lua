-- The depot placeable's script (docs/specs/depot.md)
world({noDepot = true})

-- a small scene graph for the engine functions the depot uses
local nodes, nextNode = {}, 100
local function node(name, parent)
    nextNode = nextNode + 1
    nodes[nextNode] = {name = name, children = {}, visible = true}
    if parent ~= nil then nodes[nextNode].parent = parent; table.insert(nodes[parent].children, nextNode) end
    return nextNode
end
function getName(n) return nodes[n].name end
function getNumOfChildren(n) return #nodes[n].children end
function getChildAt(n, i) return nodes[n].children[i + 1] end
function setVisibility(n, v) nodes[n].visible = v end
function link(parent, child)
    local old = nodes[child].parent
    if old ~= nil then for k, c in ipairs(nodes[old].children) do if c == child then table.remove(nodes[old].children, k) break end end end
    nodes[child].parent = parent
    table.insert(nodes[parent].children, child)
end
local deletedNodes = {}
function delete(n)
    deletedNodes[nodes[n].name] = true
    local p = nodes[n].parent
    if p ~= nil then for k, c in ipairs(nodes[p].children) do if c == n then table.remove(nodes[p].children, k) break end end end
end
local triggers = {}
function addTrigger(n, cb, target) triggers[n] = {cb = cb, target = target} end
function removeTrigger(n) triggers[n] = nil end
Utils.getFilename = function(f) return f end
local farmaLoads, released = 0, {}
local loadFarma = true
g_i3DManager = {
    loadSharedI3DFile = function(_, filename)
        farmaLoads = farmaLoads + 1
        if not loadFarma then return 0, nil end
        local root = node("farmaFile")
        local farma = node("farma400", root)
        for _, n in ipairs({"pipeEffect", "pipeEffectSmoke", "loadingTrigger", "exactFillRootNode", "infoTrigger", "aiSpline", "silo"}) do node(n, farma) end
        return root, "req-" .. filename
    end,
    releaseSharedI3DFile = function(_, id) table.insert(released, id) end
}
local stations = {}
local stationLoadedWithFarmaParts = nil
LoadingStation.new = function(isServer, isClient)
    local st = {isServer = isServer, registered = false, deleted = false, loadTriggers = {{triggerNode = 555}}}
    function st:load(components, xmlFile, key) self.key = key
        stationLoadedWithFarmaParts = not deletedNodes.loadingTrigger
        return true end
    function st:register(v) self.registered = v end
    function st:delete() self.deleted = true end
    function st:readStream() self.read = true end
    function st:writeStream() self.written = true end
    table.insert(stations, st)
    return st
end
local padLoads = true
PalletSpawner.new = function(dir) return {dir = dir, load = function(self, _, _, key) self.key = key return padLoads end} end
local activatables = {}
g_currentMission.activatableObjectsSystem = {
    addActivatable = function(_, a) activatables[a] = true end,
    removeActivatable = function(_, a) activatables[a] = nil end
}

-- a depot as the game builds it
local function newPlacedDepot(farmId, isServer, name)
    local root = node("depot")
    local farmaNode = node("farma400", root)
    local office = node("officeTrigger", root)
    local p = {isServer = isServer ~= false, isClient = true, baseDirectory = "mods/ptp/", customEnvironment = "FS25_PlayerTradingPlus",
        components = {{node = root}}, i3dMappings = {}, name = name or "Community Depot", ownerFarmId = farmId}
    p[UWMDepot.SPEC] = {}
    p.xmlFile = {getValue = function(_, path)
        if path == "placeable.uwmDepot#farmaNode" then return farmaNode end
        if path == "placeable.uwmDepot#officeTrigger" then return office end
    end}
    p.getName = function(self) return self.name end
    p.getOwnerFarmId = function(self) return self.ownerFarmId end
    p.farmaNode, p.officeNode = farmaNode, office
    UWMDepot.onLoad(p, nil)
    return p
end
local function spec(p) return p[UWMDepot.SPEC] end

-- DEPOT-022: XML paths
XMLValueType = {NODE_INDEX = "nodeIndex"}
local registered = {}
local schema = {setXMLSpecializationType = function() end, register = function(_, _, path) table.insert(registered, path) end}
LoadingStation.registerXMLPaths = function(_, path) table.insert(registered, path) end
PalletSpawner.registerXMLPaths = function(_, path) table.insert(registered, path) end
UWMDepot.registerXMLPaths(schema, "placeable")
check("DEPOT-022 officeTrigger, farmaNode, loading station and pallet spawner under placeable.uwmDepot",
    table.concat(registered, " ") == "placeable.uwmDepot#officeTrigger placeable.uwmDepot#farmaNode placeable.uwmDepot.loadingStation placeable.uwmDepot.palletSpawner",
    table.concat(registered, " "))

-- DEPOT-023 / DEPOT-024 / DEPOT-030 / DEPOT-031
local d1 = newPlacedDepot(1, true)
local st = spec(d1).loadingStation
check("DEPOT-023 the loading station is read from depot.xml, owned by the depot, flagged", st ~= nil and st.key == "placeable.uwmDepot.loadingStation"
    and st.owningPlaceable == d1 and st.uwmIsDepot == true)
check("DEPOT-023 the station's name is the depot's, also after renaming", st.getName() == "Community Depot"
    and (function() d1.name = "North Depot" return st.getName() == "North Depot" end)())
check("DEPOT-024 the server loads the pallet pad", spec(d1).palletSpawner ~= nil and spec(d1).palletSpawner.key == "placeable.uwmDepot.palletSpawner"
    and spec(d1).palletSpawner.dir == "mods/ptp/")
local farma = getChildAt(d1.farmaNode, 0)
local hidden, kept = {}, {}
for _, c in ipairs(nodes[farma].children) do
    if not nodes[c].visible then table.insert(hidden, nodes[c].name) end
    table.insert(kept, nodes[c].name)
end
check("DEPOT-030 the Farma 400 is linked into farmaNode, its pipe effects hidden", nodes[farma].name == "farma400" and farmaLoads == 1
    and table.concat(hidden, ",") == "pipeEffect,pipeEffectSmoke", table.concat(hidden, ","))
check("DEPOT-031 its trigger, tip target, info trigger and AI spline are deleted after the station loaded", stationLoadedWithFarmaParts == true
    and deletedNodes.loadingTrigger and deletedNodes.exactFillRootNode and deletedNodes.infoTrigger and deletedNodes.aiSpline
    and table.concat(kept, ",") == "pipeEffect,pipeEffectSmoke,silo", table.concat(kept, ","))
padLoads = false
LOG = {}
local d2 = newPlacedDepot(2, true)
check("DEPOT-024 a pad that can't load: warning, no pad", spec(d2).palletSpawner == nil and logHas("pallet pad could not be loaded"))
padLoads = true
local d3 = newPlacedDepot(3, false)
check("DEPOT-024 clients have no pad", spec(d3).palletSpawner == nil)
loadFarma = false
LOG = {}
local d4 = newPlacedDepot(1, true)
check("DEPOT-032 no Farma 400: an XML error, the depot loads without it", spec(d4).loadingStation ~= nil and logHas("could not load the Farma 400")
    and spec(d4).farmaSharedLoadRequestId == nil)
loadFarma = true

-- DEPOT-040 .. DEPOT-042: placing order, counting, the manager is told
local changes = 0
M.onDepotsChanged = function() changes = changes + 1 end
UWMDepot.onFinalizePlacement(d2)
UWMDepot.onFinalizePlacement(d1)
check("DEPOT-040 placed depots count in placing order", #UWMDepot.getDepots() == 2 and UWMDepot.getDepots()[1] == d2
    and UWMDepot.getDepots()[2] == d1 and changes == 2)
check("DEPOT-040 placing registers the station and the office trigger", spec(d1).loadingStation.registered == true
    and triggers[d1.officeNode] ~= nil and triggers[d1.officeNode].cb == "uwmOfficeTriggerCallback")
check("DEPOT-042 the pad of the first placed depot that has one", UWMDepot.getPalletSpawner() == spec(d1).palletSpawner)
d1.markedForDeletion = true
check("DEPOT-040 a depot marked for deletion doesn't count", #UWMDepot.getDepots() == 1 and UWMDepot.getPalletSpawner() == nil)
d1.markedForDeletion = nil
check("DEPOT-041 a second depot is refused in the shop", select(2, UWMDepot.canBuy(d4, function() return true end)) == T("uwm_warning_oneDepot")
    and not UWMDepot.canBuy(d4, function() return true end))
local gameSays = {UWMDepot.canBuy(d4, function() return false, "not enough money" end)}
check("DEPOT-041 the game's own refusal comes first", gameSays[1] == false and gameSays[2] == "not enough money")
check("DEPOT-041 when placing, the depot's refusal comes first", select(2, UWMDepot.getCanBePlacedAt(d4, function() return false, "slope" end, 0, 0, 0, 1))
    == T("uwm_warning_oneDepot"))
check("DEPOT-041 placing is refused too", select(2, UWMDepot.getCanBePlacedAt(d4, function() return true end, 0, 0, 0, 1)) == T("uwm_warning_oneDepot"))
M.allowMultipleDepots = true
check("DEPOT-041 the admin's setting allows more", UWMDepot.canBuy(d4, function() return true end) == true
    and UWMDepot.getCanBePlacedAt(d4, function(_, x) return x == 5 end, 5, 0, 0, 1) == true)
M.allowMultipleDepots = false
check("DEPOT-041 the one that stands may be bought (moved)", UWMDepot.getPlacingBlocked(d1) == true and (function()
    removeDepots(); UWMDepot.placed[d1] = true; return UWMDepot.getPlacingBlocked(d1) == false end)())

-- DEPOT-025: pick objects
local picked = {}
local function superPick(_, n) table.insert(picked, n) end
UWMDepot.collectPickObjects(d1, superPick, 555)
UWMDepot.collectPickObjects(d1, superPick, 777)
check("DEPOT-025 the load triggers are not picked, everything else is", #picked == 1 and picked[1] == 777)

-- DEPOT-026: the station travels with the depot
local wrote = {}
NetworkUtil.getObjectId = function(o) return o == spec(d1).loadingStation and 42 or nil end
NetworkUtil.writeNodeObjectId = function(_, id) table.insert(wrote, id) end
NetworkUtil.readNodeObjectId = function() return 42 end
local registeredIn, finished = nil, nil
g_server.registerObjectInStream = function(_, _, o) registeredIn = o end
g_client = {finishRegisterObject = function(_, o, id) finished = {o, id} end}
UWMDepot.onWriteStream(d1, 0, {})
check("DEPOT-026 the server writes the station's id and registers it in the stream", wrote[1] == 42 and spec(d1).loadingStation.written
    and registeredIn == spec(d1).loadingStation)
UWMDepot.onReadStream(d3, 0, {})
check("DEPOT-026 a client reads it and registers the station under that id", spec(d3).loadingStation.read and finished[1] == spec(d3).loadingStation
    and finished[2] == 42)

-- DEPOT-050 / DEPOT-051: the office door
g_localPlayer = {rootNode = 9001}
local act = spec(d1).activatable
UWMDepot.uwmOfficeTriggerCallback(d1, d1.officeNode, 1234, true, false, false)
check("DEPOT-050 another object in the trigger does nothing", activatables[act] == nil)
UWMDepot.uwmOfficeTriggerCallback(d1, d1.officeNode, 9001, true, false, false)
check("DEPOT-050 the local player walks in: the prompt appears", activatables[act] == true and act.activateText == "Open the Player Trading+ page")
UWMDepot.uwmOfficeTriggerCallback(d1, d1.officeNode, 9001, false, false, true)
check("DEPOT-050 staying changes nothing", activatables[act] == true)
UWMDepot.uwmOfficeTriggerCallback(d1, d1.officeNode, 9001, false, true, false)
check("DEPOT-050 walking out removes it", activatables[act] == nil)
g_currentMission.getFarmId = function() return 0 end
check("DEPOT-051 not for spectators", act:getIsActivatable() == false)
g_currentMission.getFarmId = function() return 3 end
check("DEPOT-051 for any farm", act:getIsActivatable() == true)
g_currentMission.getFarmId = function() return 1 end
local opened = 0
local open = UWMFrame.open
UWMFrame.open = function() opened = opened + 1 end
act:run()
UWMFrame.open = open
check("DEPOT-051 the prompt opens the page", opened == 1)
-- PAGE-003: opening the ESC menu on the page
local pageShown = nil
local menu = {goToPage = function(_, page) pageShown = page end}
g_gui.screenControllers[InGameMenu or "InGameMenu"] = menu
InGameMenu = InGameMenu or "InGameMenu"
g_gui.screenControllers[InGameMenu] = menu
UWMFrame.instance = {page = true}
GUI.shown = {}
UWMFrame.open()
check("PAGE-003 the office door opens the ESC menu on the page", GUI.shown[1] == "InGameMenu" and pageShown == UWMFrame.instance)
UWMFrame.instance = nil
GUI.shown = {}
UWMFrame.open()
check("PAGE-003 without the page nothing opens", #GUI.shown == 0)

-- DEPOT-027: deleting
UWMDepot.uwmOfficeTriggerCallback(d1, d1.officeNode, 9001, true, false, false)
local station1 = spec(d1).loadingStation
changes = 0
UWMDepot.onDelete(d1)
check("DEPOT-027 delete: trigger and prompt removed, station deleted, Farma released", triggers[d1.officeNode] == nil and activatables[act] == nil
    and station1.deleted and spec(d1).loadingStation == nil and released[1] == "req-$data/placeables/unia/farma/farma400/farma400.i3d")
check("DEPOT-040 a deleted depot no longer counts, the manager is told", UWMDepot.placed[d1] == nil and changes == 1)

-- DEPOT-043: the specialization under another mod name
local other = {["spec_FS25_PlayerTradingPlus_update.uwmDepot"] = {loadingStation = {loadTriggers = {{triggerNode = 7}}}}}
local savedSpec = UWMDepot.SPEC
picked = {}
UWMDepot.collectPickObjects(other, superPick, 7)
check("DEPOT-043 found by its ending .uwmDepot", #picked == 0 and UWMDepot.SPEC == "spec_FS25_PlayerTradingPlus_update.uwmDepot")
UWMDepot.SPEC = savedSpec
check("DEPOT-043 the usual name", savedSpec == "spec_FS25_PlayerTradingPlus.uwmDepot")

return done()
