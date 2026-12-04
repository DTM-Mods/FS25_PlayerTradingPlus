-- The Player Trading+ page (docs/specs/page.md)
local UWM = PlayerTradingPlus
-- the frame's base class (the table UWMFrame was built on)
local base = UWMFrame:superClass()
base.new = function(_, mt) return setmetatable({}, mt) end
base.onFrameOpen, base.onFrameClose, base.onGuiSetupFinished = function() end, function() end, function() end
base.setMenuButtonInfo = function(self, b) self.buttonInfo = b end
base.setMenuButtonInfoDirty = function() end
InputAction = {MENU_BACK = "BACK", MENU_ACTIVATE = "ACTIVATE", MENU_ACCEPT = "ACCEPT", MENU_EXTRA_1 = "EXTRA1", MENU_EXTRA_2 = "EXTRA2",
    MENU_CANCEL = "CANCEL", MENU_EXTRA_3 = "EXTRA3"}
InGameMenu = "InGameMenu"
local sent = {}
UWMRequestEvent.sendRequest = function(action, data) table.insert(sent, {action = action, data = data}) end
local function lastDialog() return dialogLog[#dialogLog] end
local function texts(list) local t = {} for _, b in ipairs(list) do table.insert(t, b.text or "Back") end return table.concat(t, "|") end

local FRAME_IDS = {"headerIcon", "mainPaging", "boardPaging", "invoiceEmpty", "marketEmpty", "dealsEmpty", "boardEmpty", "invoiceList", "marketList",
    "dealsList", "boardList", "invoiceSlider", "boardSlider", "boardTabBox", "boardTabLine", "marketHeader", "dealsLine", "dealsHeader",
    "managerText", "depotText", "balanceText", "clearBox", "clearCount"}
local function newFrame()
    local f = UWMFrame.new()
    for _, id in ipairs(FRAME_IDS) do f[id] = El(id) end
    f.mainTabs = {El("t1"), El("t2"), El("t3")}
    f.boardTabs = {El("b1"), El("b2"), El("b3")}
    f.sumValue = {El("v1"), El("v2"), El("v3"), El("v4")}
    f.sumSub = {El("s1"), El("s2"), El("s3"), El("s4")}
    return f
end

-- PAGE-001: adding the page
world()
g_currentMission.playerUserId = 10
local e1, fin, e3 = El("e1"), El("finances"), El("e3")
local regs, tabs, rebuilt = {}, {}, 0
local function newMenu(withFinances)
    local m = {controlIDs = {}, pageFinances = withFinances and fin or nil,
        pagingElement = {elements = {e1, fin, e3}, pages = {{element = e1}, {element = fin}, {element = e3}},
            addElement = function(self, el) table.insert(self.elements, el) table.insert(self.pages, {element = el}) end,
            updateAbsolutePosition = function() end, updatePageMapping = function() end},
        exposeControlsAsFields = function() end,
        registerPage = function(_, frame, pos, fn) table.insert(regs, {frame = frame, pos = pos, fn = fn}) end,
        addPageTab = function(_, frame, file, uvs) table.insert(tabs, {frame = frame, file = file, uvs = uvs}) end,
        rebuildTabList = function() rebuilt = rebuilt + 1 end}
    return m
end
local menu = newMenu(true)
g_gui.screenControllers[InGameMenu] = menu
UWMFrame.instance = nil
GUI.loaded = {}
UWMFrame.register()
local frame = UWMFrame.instance
check("PAGE-001 the page sits right after the finances page", frame ~= nil and menu.pagingElement.elements[3] == frame
    and menu.pagingElement.pages[3].element == frame and regs[1].pos == 3 and regs[1].fn == UWMFrame.getIsPageEnabled)
check("PAGE-001 tab icon: the whole 256 x 256 image of gui/uwm_tabIcon.dds", tabs[1].file == UWM.modDirectory .. "gui/uwm_tabIcon.dds"
    and tabs[1].uvs[5] == 1 and tabs[1].uvs[2] == 0 and GUI.loaded[1].file == UWM.modDirectory .. "gui/UWMFrame.xml" and rebuilt == 1)
UWMFrame.register()
check("PAGE-001 only once", #GUI.loaded == 1 and #regs == 1)
UWMFrame.instance = nil
menu = newMenu(false)
g_gui.screenControllers[InGameMenu] = menu
UWMFrame.register()
check("PAGE-001 no finances page: at the end", menu.pagingElement.elements[4] == UWMFrame.instance and regs[2].pos == 4)
UWMFrame.instance = nil
menu.registerPage = nil
LOG = {}
UWMFrame.register()
check("PAGE-001 a menu that can't take pages: warning, no page", UWMFrame.instance == nil and logHas("the Player Trading+ page is not added"))
g_gui.screenControllers[InGameMenu] = nil

-- PAGE-004: set up texts
frame = newFrame()
frame:initialize()
check("PAGE-004 tab and sub-tab texts", table.concat(frame.mainPaging.texts, ",") == "Incoming,Outgoing,Standing orders"
    and table.concat(frame.boardPaging.texts, ",") == "Market,My orders,My deals")
check("PAGE-004 empty texts and header icon", frame.invoiceEmpty.text == T("uwm_empty_invoices") and frame.marketEmpty.text == T("uwm_empty_market")
    and frame.dealsEmpty.text == T("uwm_empty_openDeals") and frame.headerIcon.image == UWM.modDirectory .. "gui/uwm_tabIcon.dds")

-- a world with something in every list (farm 1 is the local farm, user 10 its manager)
world()
g_currentMission.playerUserId = 10
silo(1, {[FT.LIQUIDMANURE] = 500000, [FT.MANURE] = 50000})
silo(2, {[FT.LIQUIDMANURE] = 500000, [FT.MANURE] = 50000})
local _, _, billOld = send(10, {liters = 100, price = 10})            -- id 1: outgoing, running
req(20, A.ACCEPT, {invoiceId = billOld.id})
local _, _, request = send(20, {liters = 200, price = 10})            -- id 2: incoming, waiting for farm 1
local _, _, billNew = send(10, {liters = 300, price = 10})            -- id 3: outgoing, waiting
local _, _, doneOne = send(20, {liters = 50, price = 10})             -- id 4: incoming, declined
req(10, A.DECLINE, {invoiceId = doneOne.id})
local _, _, hidden = send(20, {liters = 60, price = 10})              -- id 5: incoming, declined and deleted by farm 1
req(10, A.DECLINE, {invoiceId = hidden.id})
req(10, A.DELETE, {invoiceId = hidden.id})
local _, _, myOffer = post(10, {liters = 1000, price = 5})
local _, _, theirWanted = post(20, {wanted = true, ft = FT.MANURE, liters = 500, price = 5})
local _, _, theirOffer = post(20, {liters = 800, price = 6})
req(30, A.TRADE_LISTING, {listingId = myOffer.id, liters = 100})     -- deal 6: farm 3 buys from farm 1, running
local deal = lastInvoice()
local _, _, closed = post(20, {liters = 100, price = 1})
req(20, A.WITHDRAW_LISTING, {listingId = closed.id})

-- PAGE-010 .. PAGE-012
local L = UWMFrame.buildLists(M, 1)
check("PAGE-010 INCOMING: sent by others, the deleted one left out", #L.incoming == 2 and L.incoming[1] == request and L.incoming[2] == doneOne)
check("PAGE-010 OUTGOING: sent by farm 1", #L.outgoing == 2 and L.outgoing[1] == billNew and L.outgoing[2] == billOld)
check("PAGE-010 MY DEALS and the open deals", #L.myDeals == 1 and L.myDeals[1] == deal and #L.openDeals == 1)
check("PAGE-011 MARKET: other farms' open orders, newest first", #L.market == 2 and L.market[1] == theirOffer and L.market[2] == theirWanted)
check("PAGE-011 MY ORDERS: all of the farm's own", #L.myOrders == 1 and L.myOrders[1] == myOffer)
check("PAGE-012 waiting, running, finished; newest first", L.outgoing[1].state == S.PENDING and L.outgoing[2].state == S.ACTIVE
    and L.incoming[1].state == S.PENDING and L.incoming[2].state == S.DECLINED)
local L2 = UWMFrame.buildLists(M, 2)
check("PAGE-012 standing orders: open first, then newest first", #L2.myOrders == 3 and L2.myOrders[1] == theirOffer
    and L2.myOrders[2] == theirWanted and L2.myOrders[3] == closed)
local deal2 = lastInvoice()
deal2.state = S.DONE
check("PAGE-010 a finished deal is no open deal", #UWMFrame.buildLists(M, 1).openDeals == 0 and #UWMFrame.buildLists(M, 1).myDeals == 1)
deal2.state = S.ACTIVE
check("PAGE-010 no manager: empty lists", #UWMFrame.buildLists(nil, 1).incoming == 0)

-- PAGE-013 .. PAGE-015 on a frame
frame = newFrame()
frame:initialize()
frame:showTab(UWMFrame.TAB_INCOMING)
check("PAGE-013 opening a tab selects the first card", frame.selected == request and FOCUSED == frame.invoiceList)
frame.selected = doneOne
frame:refresh()
check("PAGE-013 after a change the same invoice stays selected", frame.selected == doneOne and frame.invoiceList.selectedIndex == 2)
frame:showTab(UWMFrame.TAB_OUTGOING)
check("PAGE-013 a new tab clears the selection", frame.selected == billNew)
check("PAGE-014 the tab counts", frame.mainTabs[1].text == "Incoming  2" and frame.mainTabs[2].text == "Outgoing  2"
    and frame.mainTabs[3].text == "Standing orders  1", frame.mainTabs[1].text)
check("PAGE-015 lists with cards hide their empty text", frame.invoiceEmpty.visible == false and frame.marketEmpty.visible == false)
frame:showTab(UWMFrame.TAB_BOARD, UWMFrame.SUB_MY_DEALS)
check("PAGE-015 MY DEALS with a deal: no empty text, the right text set", frame.boardEmpty.visible == false and frame.boardEmpty.text == T("uwm_empty_myDeals"))
check("PAGE-013 the board list shows on MY DEALS, the invoice list doesn't", frame.boardList.visible and not frame.invoiceList.visible
    and not frame.marketList.visible and frame.boardTabBox.visible)
g_currentMission.getFarmId = function() return 3 end
frame:showTab(UWMFrame.TAB_BOARD, UWMFrame.SUB_MY_ORDERS)
check("PAGE-015 MY ORDERS without orders: its empty text", frame.boardEmpty.visible == true and frame.boardEmpty.text == T("uwm_empty_myOrders"))
frame:showTab(UWMFrame.TAB_INCOMING)
check("PAGE-015 INCOMING without invoices: its empty text", frame.invoiceEmpty.visible == true)
frame:showTab(UWMFrame.TAB_BOARD, UWMFrame.SUB_MARKET)
check("PAGE-015 MARKET: open deals of farm 3 shown, the market lists farm 1's and 2's orders", frame.marketEmpty.visible == false
    and frame.dealsEmpty.visible == false and frame.marketList.visible and frame.dealsList.visible and not frame.boardList.visible)
g_currentMission.getFarmId = function() return 1 end

-- PAGE-020 .. PAGE-025
check("PAGE-020 numbers and days", UWMFrame.getInvoiceNumber({id = 7}) == "UWM-007" and UWMFrame.getListingNumber({id = 12}) == "SO-012"
    and UWMFrame.getDayText(5) == "Day 5")
check("PAGE-021 prices and repeats", UWMFrame.getPriceText(FT.MANURE, 12) == "12 / 1,000 l" and UWMFrame.getPriceText(FT.ELECTRICCHARGE, 3) == "3 / 1,000 kWh"
    and UWMFrame.getRepeatText({repeatDays = 0}) == "One-off" and UWMFrame.getRepeatText({repeatDays = 1}) == "Every day"
    and UWMFrame.getRepeatText({repeatDays = 7}) == "Every week")
local x = inv({all = true, discount = 12.5, ft = FT.MANURE})
x.creatorFarmId = 1
check("PAGE-022 'all in stock' and the discount", UWMFrame.getDescriptionText(x, 1) == "Manure, All in stock (you sell), -12.5 %"
    and UWMFrame.getDescriptionText(x, 2) == "Manure, All in stock (you buy), -12.5 %", UWMFrame.getDescriptionText(x, 1))
check("PAGE-023 'all in stock' before paying: '-'", UWMFrame.getAmountText(x) == "-")
x.totalMoney = 44
check("PAGE-023 ... then what was paid", UWMFrame.getAmountText(x) == "44")
local function status(t, farmId)
    local s = inv(t.inv or {})
    s.creatorFarmId = t.creator or 1
    for k, v in pairs(t.fields or {}) do s[k] = v end
    return UWMFrame.getStatusText(s, farmId or 1), UWMFrame.getStatusColor(s, farmId or 1), s
end
local st, col = status({})
check("PAGE-024 PAGE-025 waiting, sent by this farm: 'Waiting', no color", st == "Waiting" and col == nil, st)
st, col = status({creator = 2})
check("PAGE-024 PAGE-025 waiting for this farm: 'Waiting for you', orange", st == "Waiting for you" and col == UWMFrame.COLOR_WARN, st)
st, col = status({inv = {ft = FT.ELECTRICCHARGE}, fields = {state = S.ACTIVE, totalLiters = 300}})
check("PAGE-024 PAGE-025 running electricity: '<amount> delivered', green", st == "300 delivered" and col == UWMFrame.COLOR_GOOD, st)
st, col = status({fields = {state = S.ACTIVE, owedLiters = 40}})
check("PAGE-024 PAGE-025 running with liters owed: '<amount> to collect', orange", st == "40 to collect" and col == UWMFrame.COLOR_WARN, st)
st, col = status({fields = {state = S.ACTIVE, owedLiters = 0.5, reserve = true, statusKey = "uwm_error_noMoney", totalRefund = 3}})
check("PAGE-024 running, 0.5 l owed: 'Active', reserved, refund, problem", st == "Active, reserved, 3 refunded, The buyer doesn't have enough money", st)
st, col = status({fields = {state = S.ACTIVE, statusKey = "uwm_error_noMoney"}})
check("PAGE-025 a running invoice with a problem is orange", col == UWMFrame.COLOR_WARN)
st, col = status({fields = {state = S.DONE, totalLiters = 70, reserve = true, statusKey = "uwm_error_noMoney"}})
check("PAGE-024 PAGE-025 done: amount, no 'reserved', no problem text; gray", st == "Done, 70" and col == UWMFrame.COLOR_DIM, st)
st = status({fields = {state = S.CANCELLED, reserve = true}})
check("PAGE-024 ended (and reserved still says so)", st == "Ended, reserved", st)
st = status({fields = {state = S.DECLINED}})
check("PAGE-024 declined", st == "Declined", st)

-- PAGE-026 .. PAGE-028
x = inv({ft = FT.ELECTRICCHARGE, liters = 900, discount = 5, rep = 1})
x.id, x.creatorFarmId, x.createdDay, x.state = 9, 1, 3, S.ACTIVE
local card = UWMFrame.getInvoiceCard(x, 1)
check("PAGE-026 the card: icon, title, line without a pickup for electricity", card.icon == "power" and card.title == "Electricity  -  900"
    and card.sub == "UWM-009  -  to Farm2  -  Day 3  -  Every day  -  5 % off" and card.amount == "8.55", card.amount)
check("PAGE-027 running without a problem: blue", card.statusColor == "blue")
x.statusKey = "uwm_error_noSpace"
check("PAGE-027 with a problem: orange", UWMFrame.getInvoiceCard(x, 1).statusColor == "orange")
x = inv({ft = FT.MANURE, all = true})
x.id, x.creatorFarmId, x.state, x.owedLiters = 10, 2, S.ACTIVE, 5
card = UWMFrame.getInvoiceCard(x, 2)
check("PAGE-026 manure for the buyer: 'from', the pit entrance; liters to collect: orange", card.title == "Manure  -  All in stock"
    and contains(card.sub, "from Farm1") and contains(card.sub, "Manure pit entrance") and card.statusColor == "orange" and card.icon == "manure")
check("PAGE-028 the goods icons", UWMGui.getGoodsIcon(FT.ELECTRICCHARGE) == "power" and UWMGui.getGoodsIcon(FT.LIQUIDMANURE) == "slurry"
    and UWMGui.getGoodsIcon(FT.MANURE) == "manure" and UWMGui.getGoodsIcon(FT.WHEAT) == "bulk" and UWMGui.getGoodsIcon(FT.MANURE, true) == "pallet")
local el = El("icon")
UWMGui.setIcon(el, "power")
check("PAGE-028 a cell of gui/uwm_ui.dds: 'power' is cell 9 = column 0, row 1 of 64 x 64", el.image == UWM.modDirectory .. "gui/uwm_ui.dds"
    and near(el.uvs[1], 0) and near(el.uvs[5], 64 / 512) and near(el.uvs[4], 1 - 64 / 512) and near(el.uvs[2], 1 - 128 / 512))
el.image = nil
UWMGui.setIcon(el, "power")
check("PAGE-028 the same cell is not set again; an unknown cell is ignored", el.image == nil and (function() UWMGui.setIcon(el, "nothing") return el.image == nil end)())
local root = El("root")
root.elements = {El("uwmImg_farm1"), {name = "uwmImg_depot", elements = {El("uwmImg_tag")}, setImageFilename = function(s, f) s.image = f end}}
UWMGui.applyStaticImages(root)
check("PAGE-028 elements named uwmImg_<cell> get that cell", root.elements[1].uwmIcon == "farm" and root.elements[2].uwmIcon == "depot"
    and root.elements[2].elements[1].uwmIcon == "tag")
local tinted = El("t")
UWMGui.setColor(tinted, "green")
UWMGui.setTextColor(tinted, "orange")
check("PAGE-028 the theme's colors tint images and texts", tinted.color[1] == 0.525 and tinted.textColor[1] == 0.902)

-- PAGE-030: the summary cards
world()
silo(1, {[FT.LIQUIDMANURE] = 50000})
silo(2, {[FT.LIQUIDMANURE] = 50000})
local _, _, w1 = send(20, {liters = 100})      -- a request waiting for farm 1
local _, _, r1 = send(10, {liters = 400})      -- farm 1 sells 400 (in the depot)
req(20, A.ACCEPT, {invoiceId = r1.id})
local _, _, r2 = send(20, {seller = 2, buyer = 1, liters = 700})   -- a bill from farm 2, waiting for farm 1
local _, _, buy = send(10, {seller = 2, buyer = 1, liters = 300})  -- farm 1 asks farm 2
req(20, A.ACCEPT, {invoiceId = buy.id})
post(10, {liters = 1000})
local sum = UWMFrame.getSummary(M, 1)
check("PAGE-030 waiting for you, running, to collect, for sale", sum[1].value == "2" and sum[2].value == "2" and sum[3].value == "300"
    and sum[4].value == "1400", sum[1].value .. " " .. sum[2].value .. " " .. sum[3].value .. " " .. sum[4].value)
check("PAGE-030 their texts", sum[1].sub == "invoices to accept" and sum[2].sub == "contracts and deals" and sum[3].sub == "to collect" and sum[4].sub == "at the depot")
local f2 = newFrame()
f2:updateSummary(M, 1)
check("PAGE-030 shown on the cards", f2.sumValue[1].text == "2" and f2.sumSub[4].text == "at the depot")

-- PAGE-040 .. PAGE-044
local wanted = UWMListing.new()
wanted.id, wanted.farmId, wanted.kind, wanted.fillTypeIndex, wanted.liters, wanted.remaining, wanted.pricePer1000 = 3, 2, UWMListing.KIND.WANTED, FT.MANURE, 500, 200, 9
local row, idx, color = UWMFrame.getMarketRow(wanted)
check("PAGE-040 a buy order on the market: 'Wanted', 'Money', orange", row[2] == "Wanted" and row[7] == "Money" and idx == 2 and color == UWMFrame.COLOR_WARN)
wanted.state = LS.DONE
row, idx, color = UWMFrame.getOrderRow(wanted)
check("PAGE-041 complete: left '-', gray", row[4] == "-" and row[8] == "Complete" and row[6] == "0" and color == UWMFrame.COLOR_DIM and idx == 8)
wanted.state = LS.CANCELLED
row, idx, color = UWMFrame.getOrderRow(wanted)
check("PAGE-041 withdrawn: orange", row[8] == "Withdrawn" and color == UWMFrame.COLOR_WARN)
wanted.state = LS.OPEN
row, idx, color = UWMFrame.getOrderRow(wanted)
check("PAGE-041 open: green", row[8] == "Open" and color == UWMFrame.COLOR_GOOD and row[4] == "200")
x = inv({ft = FT.ELECTRICCHARGE, liters = 50})
x.id, x.createdDay, x.state, x.owedLiters = 4, 2, S.ACTIVE, 0
row = UWMFrame.getDealRow(x, 2)
check("PAGE-042 a deal row: number, day, farm, good, liters, amount, Bought, status", row[1] == "UWM-004" and row[2] == "Day 2" and row[3] == "Farm1"
    and row[4] == "Electricity" and row[5] == "50" and row[6] == "0.5" and row[7] == "Bought" and row[8] == "0 delivered")
check("PAGE-042 the seller's deal row says Sold", UWMFrame.getDealRow(x, 1)[7] == "Sold")
check("PAGE-042 an open electricity deal has nothing to collect", UWMFrame.getOpenDealRow(x, 2)[5] == "-")
x.fillTypeIndex, x.owedLiters = FT.MANURE, 30
check("PAGE-042 the buyer's open deal: liters to collect", UWMFrame.getOpenDealRow(x, 2)[5] == "30" and UWMFrame.getOpenDealRow(x, 2)[1] == "Farm1")
wanted.discountPercent = 10
card = UWMFrame.getListingCard(wanted, 1)
check("PAGE-043 another farm's buy order: farm, held money, discount, pickup; 'Wanted' in blue", card.title == "Manure  -  200 of 500 left"
    and card.sub == "SO-003  -  Farm2  -  Money  -  10 % off  -  Manure pit entrance" and card.status == "Wanted" and card.statusColor == "blue"
    and card.amount == "9 / 1,000 l", card.sub)
wanted.state, wanted.isPallet = LS.DONE, true
card = UWMFrame.getListingCard(wanted, 2)
check("PAGE-043 PAGE-044 own finished pallet order: 0 left, on pallets, 'Complete' dim", card.title == "Manure  -  0 of 500 left on pallets"
    and card.status == "Complete" and card.statusColor == "dim" and contains(card.sub, "0 deals") and contains(card.sub, "Pallet pad") and card.icon == "pallet", card.title)
wanted.state = LS.CANCELLED
check("PAGE-044 own withdrawn order: orange", UWMFrame.getListingCard(wanted, 2).status == "Withdrawn" and UWMFrame.getListingCard(wanted, 2).statusColor == "orange")

-- PAGE-050 / PAGE-051 / PAGE-052: buttons
world()
g_currentMission.playerUserId = 10
silo(1, {[FT.LIQUIDMANURE] = 50000})
local _, _, fin1 = send(10, {liters = 10})
req(20, A.DECLINE, {invoiceId = fin1.id})
local _, _, toAnswer = send(20, {liters = 10})
frame = newFrame()
frame:initialize()
frame:showTab(UWMFrame.TAB_INCOMING)
check("PAGE-051 manager with a request selected: Back, New, Accept, Details, Decline, Depot, Delete finished",
    texts(frame.buttonInfo) == "Back|New|Accept|Details|Decline|Depot|Delete finished", texts(frame.buttonInfo))
check("PAGE-052 the Delete finished box shows 1", frame.clearBox.visible == true and frame.clearBox.alpha == 1 and frame.clearCount.text == "1")
farms[1].managers = {}
frame:refresh()
check("PAGE-051 not the manager: Back, Details and (the server admin's) Depot", texts(frame.buttonInfo) == "Back|Details|Depot", texts(frame.buttonInfo))
check("PAGE-052 not the manager: no box", frame.clearBox.visible == false)
farms[1].managers = {[10] = true}
frame:showTab(UWMFrame.TAB_BOARD)
check("PAGE-051 the board: no Delete finished; nothing selected: no Details", texts(frame.buttonInfo) == "Back|New|Depot" and frame.clearBox.visible == false,
    texts(frame.buttonInfo))
req(10, A.DELETE, {invoiceId = fin1.id})
frame:showTab(UWMFrame.TAB_OUTGOING)
check("PAGE-052 nothing finished: the box dimmed with 0, no button", frame.clearBox.alpha == 0.4 and frame.clearCount.text == "0"
    and not contains(texts(frame.buttonInfo), "Delete finished"), texts(frame.buttonInfo))
local pendingBill = inv({})
pendingBill.creatorFarmId = 1
check("PAGE-050 a pending bill for the buyer: Accept and pay / Decline", UWMFrame.getActions(pendingBill, 2, true) == "uwm_button_acceptPay"
    and select(2, UWMFrame.getActions(pendingBill, 2, true)) == "uwm_button_decline")
local fb = inv({})
fb.creatorFarmId, fb.state = 1, S.DONE
check("PAGE-050 finished: Delete", select(2, UWMFrame.getActions(fb, 2, true)) == "uwm_button_delete" and UWMFrame.getActions(nil, 1, true) == nil)
local closedOther = UWMListing.new()
closedOther.farmId, closedOther.state = 2, LS.DONE
check("PAGE-050 another farm's finished order: nothing", UWMFrame.getActions(closedOther, 1, true) == nil and select(2, UWMFrame.getActions(closedOther, 1, true)) == nil)

-- PAGE-053 .. PAGE-055: what the buttons do
UWMCoopDialog.instance = {}
GUI.dialogs = {}
frame:onClickNew()
check("PAGE-053 New opens the PT+ CO-OP window", GUI.dialogs[1] == "UWMCoopDialog")
local started = {}
local trade, accept = UWMWizard.startTrade, UWMWizard.startAccept
UWMWizard.startTrade = function(item) table.insert(started, "trade") end
UWMWizard.startAccept = function(item) table.insert(started, "accept") end
frame.selected = UWMListing.new()
frame:onClickMain()
frame.selected = toAnswer
frame:onClickMain()
frame.selected = nil
frame:onClickMain()
UWMWizard.startTrade, UWMWizard.startAccept = trade, accept
check("PAGE-053 the main action: trade on an order, accept an invoice", table.concat(started, ",") == "trade,accept")
sent, dialogLog = {}, {}
frame.selected = toAnswer
frame:onClickSecond()
check("PAGE-054 Decline asks first", lastDialog().kind == "yesno" and lastDialog().args[3] == T("uwm_confirm_decline") and #sent == 0)
lastDialog().args[1](nil, false)
check("PAGE-054 No sends nothing", #sent == 0)
lastDialog().args[1](nil, true)
check("PAGE-054 Yes declines", sent[1].action == A.DECLINE and sent[1].data.invoiceId == toAnswer.id)
local own = inv({})
own.id, own.creatorFarmId, own.state = 77, 1, S.PENDING
frame.selected = own
frame:onClickSecond()
check("PAGE-054 Withdraw asks uwm_confirm_withdraw and withdraws", lastDialog().args[3] == T("uwm_confirm_withdraw")
    and (function() lastDialog().args[1](nil, true) return sent[2].action == A.CANCEL and sent[2].data.invoiceId == 77 end)())
own.state = S.ACTIVE
frame:onClickSecond()
check("PAGE-054 End asks uwm_confirm_end", lastDialog().args[3] == T("uwm_confirm_end"))
own.fillTypeIndex = FT.ELECTRICCHARGE
frame:onClickSecond()
check("PAGE-054 ... uwm_confirm_endContract for electricity", lastDialog().args[3] == T("uwm_confirm_endContract"))
local myWanted = UWMListing.new()
myWanted.id, myWanted.farmId, myWanted.kind, myWanted.remaining, myWanted.pricePer1000 = 5, 1, UWMListing.KIND.WANTED, 2000, 10
frame.selected = myWanted
frame:onClickSecond()
check("PAGE-054 withdrawing a buy order names the money held", lastDialog().args[3] == string.format(T("uwm_confirm_withdrawWanted"), "20"))
lastDialog().args[1](nil, true)
check("PAGE-054 ... and withdraws it", sent[#sent].action == A.WITHDRAW_LISTING and sent[#sent].data.listingId == 5)
myWanted.kind = UWMListing.KIND.OFFER
frame:onClickSecond()
check("PAGE-054 a sell order: the offer text", lastDialog().args[3] == T("uwm_confirm_withdrawOffer"))
-- delete
world()
g_currentMission.playerUserId = 10
silo(1, {[FT.LIQUIDMANURE] = 50000})
local _, _, f1 = send(10, {liters = 10})
req(20, A.DECLINE, {invoiceId = f1.id})
local _, _, f2i = send(10, {liters = 10})
req(10, A.CANCEL, {invoiceId = f2i.id})
sent, dialogLog = {}, {}
frame.selected = f1
frame:onClickSecond()
local d = lastDialog()
check("PAGE-055 Delete asks: just this one / everything finished (2)", d.kind == "option" and d.args[4][1] == "Just this one"
    and d.args[4][2] == "Everything finished (2)")
d.args[1](1)
check("PAGE-055 just this one", sent[1].action == A.DELETE and sent[1].data.invoiceId == f1.id)
d.args[1](2)
check("PAGE-055 PAGE-057 everything: asks once more with the count, naming invoices and standing orders", lastDialog().kind == "yesno"
    and lastDialog().args[3] == "Delete all 2 finished invoices and standing orders from your history?"
    and #sent == 1)
lastDialog().args[1](nil, true)
check("PAGE-055 ... then clears the history", sent[2].action == A.CLEAR_HISTORY)
local fl = UWMListing.new()
fl.id, fl.farmId, fl.state = 9, 1, LS.DONE
frame.selected = fl
frame:onClickSecond()
lastDialog().args[1](1)
check("PAGE-055 a finished order: just this one deletes the order", sent[3].action == A.DELETE_LISTING and sent[3].data.listingId == 9)
sent, dialogLog = {}, {}
frame:onClickClearFinished()
check("PAGE-055 PAGE-057 Delete finished asks with the number, naming invoices and standing orders",
    lastDialog().args[3] == "Delete all 2 finished invoices and standing orders from your history?", lastDialog().args[3])
lastDialog().args[1](nil, true)
check("PAGE-055 ... and clears the history", sent[1].action == A.CLEAR_HISTORY)
dialogLog = {}
farms[1].managers = {}
frame:onClickClearFinished()
farms[1].managers = {[10] = true}
check("PAGE-055 not the manager: nothing", #dialogLog == 0)
req(10, A.CLEAR_HISTORY)
frame:onClickClearFinished()
check("PAGE-055 nothing finished: nothing", #dialogLog == 0)

-- PAGE-060 .. PAGE-062: Details
world({day = 4})
silo(1, {[FT.LIQUIDMANURE] = 50000})
local _, _, di = send(20, {liters = 1000, price = 100, rep = 7, reserve = true})
req(10, A.ACCEPT, {invoiceId = di.id, discountPercent = 10})
M:collect(2, FT.LIQUIDMANURE, 400)
local details = UWMFrame.getDetailsText(di, 1)
local lines = {}
for line in (details .. "\n"):gmatch("(.-)\n") do table.insert(lines, line) end
check("PAGE-060 the Details of a running slurry contract, line by line", lines[1] == "Invoice #1: Slurry" and lines[2] == "Seller: Farm1"
    and lines[3] == "Buyer: Farm2" and lines[4] == "" and lines[5] == "Ordered: 1000" and lines[6] == "Price: 100 / 1,000 l"
    and lines[7] == "Discount: 10 % (-10)" and lines[8] == "Buyer pays: 90" and lines[9] == "Repeats: Every week" and lines[10] == "Reserved for the buyer"
    and lines[12] == "Paid for: 1000" and lines[13] == "Collected: 400" and lines[14] == "Still to collect: 600" and lines[15] == "Buyer paid: 90"
    and lines[16] == "Refunded to the buyer: 0" and lines[17] == "Seller received: 90" and lines[19] == "Status: 600 to collect, reserved"
    and lines[20] == "Sent on day 4" and lines[21] == nil, details)
check("PAGE-061 the buyer reads 'you save' and 'You pay'", contains(UWMFrame.getDetailsText(di, 2), "Discount: 10 % (you save 10)")
    and contains(UWMFrame.getDetailsText(di, 2), "You pay: 90"))
local allInv = inv({all = true, discount = 20})
allInv.totalMoney = 80
local lines2 = {}
UWMFrame.addDiscountLines(lines2, allInv, 1)
check("PAGE-061 'all in stock': from what was paid (80 paid = 20 off)", lines2[1] == "Discount: 20 % (-20)" and lines2[2] == "Buyer pays: 80")
allInv.discountPercent = 0
lines2 = {}
UWMFrame.addDiscountLines(lines2, allInv, 1)
check("PAGE-061 no discount: no lines", #lines2 == 0)
local lw = UWMListing.new()
lw.id, lw.farmId, lw.kind, lw.fillTypeIndex, lw.liters, lw.remaining, lw.pricePer1000, lw.discountPercent = 7, 1, UWMListing.KIND.OFFER, FT.MANURE, 900, 400, 5, 10
lw.tradedLiters, lw.trades, lw.totalMoney, lw.createdDay = 500, 2, 2.25, 3
local ld = UWMFrame.getListingDetailsText(lw, 1)
check("PAGE-062 an open sell order's Details", ld == "Standing order SO-007: Manure\nFor sale by: Farm1\n\nTotal: 900\nPrice: 5 / 1,000 l\n10 % off\n"
    .. "Left: 400\nTraded: 500 in 2 deal(s)\nMoney: 2.25\nStock held for it: 400\n\nStatus: Open\nPosted on day 3", ld)
lw.state, lw.finishedDay = LS.DONE, 6
ld = UWMFrame.getListingDetailsText(lw, 1)
check("PAGE-062 finished: no left or held, the finish day", not contains(ld, "Left:") and not contains(ld, "held") and contains(ld, "Finished on day 6")
    and contains(ld, "Status: Complete"))

-- PAGE-070 .. PAGE-074: the depot header and button
world({upkeep = 300})
local function header(farmId) return UWMFrame.getDepotStatusText(farmId) end
check("PAGE-070 owner with the share", header(1) == "Community depot (you placed it): your share of the upkeep is 100 a day", header(1))
check("PAGE-070 member with the share", header(2) == "Depot member: your share of the upkeep is 100 a day", header(2))
M.members[2].arrears = 7
check("PAGE-070 member who owes", header(2) == "Depot member (100 a day), you owe 7: press Depot to pay", header(2))
M.members[3] = nil
check("PAGE-070 offer on its way", header(3) == T("uwm_depot_waiting"))
M.members[3] = UWMManager.newMember(UWMManager.MEMBER.DECLINED)
check("PAGE-070 declined", header(3) == T("uwm_depot_declined"))
check("PAGE-070 the spectators: nothing", header(0) == "")
local opts = UWMFrame.getDepotOptions(2, true, false)
check("PAGE-071 a member who owes: leave and pay", #opts == 2 and opts[1].action == A.LEAVE_DEPOT and opts[1].text == "Leave the depot (no rejoining for 6 months)"
    and opts[2].action == A.PAY_ARREARS and opts[2].text == "Pay what you owe (7)")
check("PAGE-071 not the manager: nothing", #UWMFrame.getDepotOptions(2, false, false) == 0)
opts = UWMFrame.getDepotOptions(2, false, true)
check("PAGE-071 the admin switch, also for others", #opts == 1 and opts[1].text == T("uwm_depot_optionMultiple") and opts[1].flag == true)
M.members[3].rejoinWait = 2
check("PAGE-071 waiting to rejoin: no request", #UWMFrame.getDepotOptions(3, true, false) == 0)
M.members[3].rejoinWait = 0
M.members[3].state = UWMManager.MEMBER.OFFERED
opts = UWMFrame.getDepotOptions(3, true, false)
check("PAGE-071 an offer: join with the share, don't join", opts[1].text == "Join the depot (100 a day)" and opts[2].text == "Don't join")
local saved = UWM.manager
UWM.manager = nil
check("PAGE-071 no manager: no options; header: no depot", #UWMFrame.getDepotOptions(2, true, true) == 0 and header(2) == T("uwm_depot_none"))
UWM.manager = saved
g_currentMission.getFarmId = function() return 2 end
g_currentMission.playerUserId = 20
sent, dialogLog = {}, {}
frame:onClickDepot()
d = lastDialog()
check("PAGE-072 the Depot button lists the options under the status", d.kind == "option" and d.args[3] == header(2)
    and #d.args[4] == 3 and d.args[4][1] == "Leave the depot (no rejoining for 6 months)" and d.args[4][2] == "Pay what you owe (7)")
d.args[1](1)
check("PAGE-072 leaving asks first with the 6 months", lastDialog().kind == "yesno" and lastDialog().args[3] == string.format(T("uwm_confirm_leaveDepot"), 6) and #sent == 0)
lastDialog().args[1](nil, true)
check("PAGE-072 ... then leaves", sent[1].action == A.LEAVE_DEPOT)
d.args[1](2)
check("PAGE-072 paying is sent at once", sent[2].action == A.PAY_ARREARS)
g_currentMission.getFarmId = function() return 1 end
g_currentMission.playerUserId = 10
-- PAGE-073
g_currentMission.missionDynamicInfo.isMultiplayer = false
local sp = UWMFrame.getLocalIsAdmin()
g_currentMission.missionDynamicInfo.isMultiplayer = true
g_currentMission.getIsServer = function() return false end
g_currentMission.isMasterUser = false
local plain = UWMFrame.getLocalIsAdmin()
g_currentMission.isMasterUser = true
local master = UWMFrame.getLocalIsAdmin()
g_currentMission.isMasterUser = nil
g_currentMission.getIsServer = function() return true end
check("PAGE-073 admin: singleplayer, server, master user; a player is not", sp and not plain and master and UWMFrame.getLocalIsAdmin())
-- PAGE-074
frame = newFrame()
frame:initialize()
farms[1].money = 1234
frame:refresh()
check("PAGE-074 the balance and the manager line", frame.balanceText.text == "1234" and frame.managerText.text == T("uwm_managerYes"))
local subs = {}
g_messageCenter.subscribe = function(_, msg, fn, target) table.insert(subs, {msg = msg, fn = fn, target = target}) end
MessageType.MONEY_CHANGED = "money"
frame:onFrameOpen()
farms[1].money = 99
for _, s in ipairs(subs) do if s.msg == "money" then s.fn(s.target) end end
check("PAGE-074 the balance follows money changes", frame.balanceText.text == "99")
farms[1].managers = {}
frame:refresh()
check("PAGE-074 not the manager", frame.managerText.text == T("uwm_managerNo"))
farms[1].managers = {[10] = true}
g_currentMission.missionDynamicInfo.isMultiplayer = false
farms[1].managers = {}
check("PAGE-074 in singleplayer the player is the manager", UWM.getLocalIsManager())
farms[1].managers = {[10] = true}

-- PAGE-016 / PAGE-029 / PAGE-063 / PAGE-075: picking a card, drawing the cards, Details, listening while open
world()
g_currentMission.missionDynamicInfo.isMultiplayer = true
g_currentMission.getFarmId = function() return 1 end
g_currentMission.playerUserId = 10
silo(1, {[FT.LIQUIDMANURE] = 50000})
silo(2, {[FT.LIQUIDMANURE] = 50000})
local _, _, in1 = send(20, {liters = 100})
local _, _, in2 = send(20, {liters = 200})
local _, _, sellOrder = post(20, {liters = 300, price = 4})
local _, _, mine = post(10, {liters = 500, price = 2})
req(30, A.TRADE_LISTING, {listingId = mine.id, liters = 100})
local dealInv = lastInvoice()
frame = newFrame()
frame:initialize()
frame:showTab(UWMFrame.TAB_INCOMING)
frame:onListSelectionChanged(frame.invoiceList, 1, 2)
check("PAGE-016 picking a card in the shown list selects it and sets its buttons", frame.selected == in1
    and frame.mainButtonInfo.text == T("uwm_button_accept") and frame.secondButtonInfo.text == T("uwm_button_decline"))
frame:onListSelectionChanged(frame.marketList, 1, 1)
check("PAGE-016 a pick in a list that isn't shown changes nothing", frame.selected == in1)
local function drawn(list, index)
    local c = El("cell")
    frame:populateCellForItemInSection(list, 1, index, c)
    return c
end
local cell = drawn(frame.invoiceList, 1)
local want = UWMFrame.getInvoiceCard(in2, 1)
check("PAGE-029 an INCOMING card: icon, title, line, status in its color, amount", cell:getAttribute("icon").uwmIcon == want.icon
    and cell:getAttribute("title").text == want.title and cell:getAttribute("sub").text == want.sub
    and cell:getAttribute("status").text == want.status and cell:getAttribute("status").textColor[1] == UWMGui.COLOR.greenLight[1]
    and cell:getAttribute("amount").text == want.amount and want.title == "Slurry  -  200")
frame:showTab(UWMFrame.TAB_BOARD, UWMFrame.SUB_MARKET)
cell = drawn(frame.marketList, 1)
check("PAGE-029 MARKET: standing order cards", cell:getAttribute("title").text == UWMFrame.getListingCard(sellOrder, 1).title
    and cell:getAttribute("amount").text == "4 / 1,000 l")
cell = drawn(frame.dealsList, 1)
check("PAGE-029 the open deals: invoice cards", cell:getAttribute("title").text == "Slurry  -  100"
    and cell:getAttribute("title").text == UWMFrame.getInvoiceCard(dealInv, 1).title)
frame:showTab(UWMFrame.TAB_BOARD, UWMFrame.SUB_MY_ORDERS)
cell = drawn(frame.boardList, 1)
check("PAGE-029 MY ORDERS: standing order cards", cell:getAttribute("title").text == UWMFrame.getListingCard(mine, 1).title
    and cell:getAttribute("status").text == T("uwm_listing_open"))
frame:showTab(UWMFrame.TAB_BOARD, UWMFrame.SUB_MY_DEALS)
cell = drawn(frame.boardList, 1)
check("PAGE-029 MY DEALS: invoice cards", cell:getAttribute("title").text == "Slurry  -  100")
dialogLog = {}
frame.selected = in1
frame:onClickDetails()
check("PAGE-063 Details shows the invoice's Details in an info box", lastDialog().kind == "info" and lastDialog().args[1] == UWMFrame.getDetailsText(in1, 1))
frame.selected = sellOrder
frame:onClickDetails()
check("PAGE-063 ... and a standing order's", lastDialog().args[1] == UWMFrame.getListingDetailsText(sellOrder, 1))
local subs2, unsubscribed = {}, nil
g_messageCenter.subscribe = function(_, msg, fn, target) table.insert(subs2, {msg = msg, target = target}) end
g_messageCenter.unsubscribeAll = function(_, target) unsubscribed = target end
frame:onFrameOpen()
frame:onFrameOpen()
send(20, {liters = 50})
M:raiseChanged()
check("PAGE-075 while open: redrawn on a change, listening for money", #frame.lists.incoming == 3 and #M.listeners == 1
    and subs2[1].msg == MessageType.MONEY_CHANGED and subs2[1].target == frame)
frame:onFrameClose()
send(20, {liters = 60})
M:raiseChanged()
check("PAGE-075 closed: no more redraws, unsubscribed", #frame.lists.incoming == 3 and #M.listeners == 0 and unsubscribed == frame)

return done()
