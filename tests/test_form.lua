-- The PT+ CO-OP window, the form, the confirm steps, the Approve window (docs/specs/form.md)
local UWM = PlayerTradingPlus
local F = UWMWizard.FORM
MessageDialog.onOpen = function() end
MessageDialog.onGuiSetupFinished = function() end
local sent = {}
UWMRequestEvent.sendRequest = function(action, data) table.insert(sent, {action = action, data = data}) end
local function lastDialog() return dialogLog[#dialogLog] end
local function reset() sent, dialogLog = {}, {} end
world()
g_currentMission.playerUserId = 10

-- FORM-001 / FORM-002: the CO-OP window
local coop = UWMCoopDialog.new()
for _, n in ipairs(UWMCoopDialog.CARDS) do
    for _, part in ipairs({"card", "focus", "tile", "icon", "arrow"}) do coop[part .. n] = El(part .. n) end
end
coop.close = function(self) self.closed = true end
local opened = {}
local show = UWMOrderDialog.show
UWMOrderDialog.show = function(mode) table.insert(opened, mode) end
coop:onClickBill() coop:onClickRequest() coop:onClickWanted() coop:onClickOffer()
UWMOrderDialog.show = show
check("FORM-001 each card opens the form in its mode and closes the window", table.concat(opened, ",") == "1,2,3,4" and coop.closed
    and F.BILL == 1 and F.REQUEST == 2 and F.WANTED == 3 and F.OFFER == 4)
coop.closed = false
coop:onClickBack()
check("FORM-001 Back closes", coop.closed)
coop:onOpen()
local function lit(n) return coop["focus" .. n].visible and coop["tile" .. n].color[1] == UWMGui.COLOR.green[1] and coop["icon" .. n].color[1] == UWMGui.COLOR.dark[1]
    and coop["arrow" .. n].color[1] == UWMGui.COLOR.greenLight[1] end
local function dark(n) return not coop["focus" .. n].visible and coop["tile" .. n].color[1] == UWMGui.COLOR.tile[1] and coop["arrow" .. n].color[1] == UWMGui.COLOR.dim[1] end
check("FORM-002 on opening 'Invoice a farm' is focused and lit", FOCUSED == coop.cardBill and lit("Bill") and dark("Request") and dark("Wanted") and dark("Offer"))
coop:onCardFocus(coop.cardWanted)
check("FORM-002 one card lit at a time", lit("Wanted") and dark("Bill"))
coop:onCardLeave(coop.cardWanted)
check("FORM-002 the mouse leaves: the keyboard-focused card lights up again", dark("Wanted") and lit("Bill"))
coop:onCardLeave(coop.cardBill)
check("FORM-002 leaving the focused card keeps it lit", lit("Bill"))
UWMCoopDialog.instance = {}
GUI.dialogs = {}
UWMCoopDialog.show()
check("FORM-001 the window opens through the game's GUI", GUI.dialogs[1] == "UWMCoopDialog")

-- the form
local FORM_IDS = {"amountButton", "customerText", "depotName", "discountInput", "farmColumnTitle", "farmList", "farmNote", "goodsList", "headIcon",
    "infoKey1", "infoKey2", "infoKey3", "infoKey4", "infoKey5", "infoValue1", "infoValue2", "infoValue3", "infoValue4", "infoValue5", "issuerText",
    "palletSizeBox", "palletSizeButton", "palletSizeValue", "pickupNote", "priceHint", "priceInput", "priceLabel", "qtyInput", "qtyLabel",
    "repeatButton", "rowAmount", "rowDiscount", "rowGood", "rowIcon", "rowPickup", "rowPrice", "rowQty", "rowRepeat", "rowUnit", "sendButton",
    "titleText", "totalDetail", "totalDiscount", "totalLabel", "totalPill", "totalValue"}
local form = withElements(UWMOrderDialog.new(), FORM_IDS)
UWMOrderDialog.instance = form
local function open(mode)
    form.mode = mode
    form.closed = false
    form:onOpen()
end

-- FORM-010
local farm2, farm3 = farms[2], farms[3]
farms[2], farms[3] = nil, nil
reset()
GUI.dialogs = {}
UWMOrderDialog.show(F.BILL)
check("FORM-010 no other farm: told so, no form", lastDialog().kind == "info" and lastDialog().args[1] == T("uwm_wizard_noFarms") and #GUI.dialogs == 0)
UWMOrderDialog.show(F.OFFER)
check("FORM-010 a standing order needs no other farm", GUI.dialogs[1] == "UWMOrderDialog" and form.mode == F.OFFER)
farms[2], farms[3] = farm2, farm3
world()
g_currentMission.playerUserId = 10

-- FORM-011 / FORM-012 / FORM-015 / FORM-016
open(F.BILL)
check("FORM-011 bill: New invoice / Customer / Send invoice", form.titleText.text == "New invoice" and form.farmColumnTitle.text == "Customer"
    and form.sendButton.text == "Send invoice")
check("FORM-012 the farm list: farms 2 and 3", #form.farms == 2 and form.farms[1].name == "Farm2" and form.farmList.visible and not form.farmNote.visible)
check("FORM-015 a bill has a discount box", form.discountInput.disabled == false and form.discountInput.text == "")
open(F.REQUEST)
check("FORM-011 request: Request an invoice / Seller / Send request", form.titleText.text == "Request an invoice" and form.farmColumnTitle.text == "Seller"
    and form.sendButton.text == "Send request")
check("FORM-015 a request: 'Seller sets it', off", form.discountInput.disabled == true and form.discountInput.text == "Seller sets it")
open(F.WANTED)
check("FORM-011 buy order: Standing buy order / Market / Post order", form.titleText.text == "Standing buy order" and form.farmColumnTitle.text == "Market"
    and form.sendButton.text == "Post order")
check("FORM-012 a standing order shows the market note instead of farms", #form.farms == 0 and not form.farmList.visible and form.farmNote.visible
    and form.farmNote.text == T("uwm_form_marketNote"))
check("FORM-016 a standing order: amount and repeat buttons off", form.amountButton.disabled and form.repeatButton.disabled and form.repeatButton.text == "-")
form:onClickAmount()
form:onClickRepeat()
check("FORM-016 clicking them does nothing", form.amountAll == false and form.repeatIndex == 1)
open(F.OFFER)
check("FORM-011 sell order: Standing sell order", form.titleText.text == "Standing sell order" and not form.discountInput.disabled)
open(F.BILL)
check("FORM-016 on an invoice the buttons are on", not form.amountButton.disabled and not form.repeatButton.disabled)
form:onClickAmount()
check("FORM-016 amount: All in stock", form.amountAll and form.amountButton.text == "All in stock" and form.qtyInput.disabled)
form:onClickAmount()
check("FORM-016 ... and back to a set amount", not form.amountAll and form.amountButton.text == "Set amount")
local reps = {}
for _ = 1, 3 do form:onClickRepeat() table.insert(reps, form.repeatButton.text) end
check("FORM-016 repeat: every day, every week, one-off", table.concat(reps, ",") == "Every day,Every week,One-off")
form:onClickPalletSize()
local size2 = UWMPallets.SIZES[form.palletSizeIndex]
form:onClickPalletSize()
check("FORM-016 pallet size 5,000 then 1,000", size2 == 5000 and UWMPallets.SIZES[form.palletSizeIndex] == 1000)

-- FORM-013 / FORM-014: goods and price
silo(1, {[FT.WHEAT] = 40000, [FT.BARLEY] = 2000})
open(F.BILL)
check("FORM-013 goods: our three, then Bulk and Pallet", #form.goods == 5 and form.goods[1].fillTypeIndex == FT.ELECTRICCHARGE and form.goods[4].isBulk
    and form.goods[5].isPallet)
check("FORM-014 the price starts at the game's price for 1,000 l (0.02 / l)", form.priceInput.text == "20" and form.priceHint.text == "The game's price: 20 per 1,000 kWh")
reset()
form:onListSelectionChanged(form.goodsList, 1, 4)
local d = lastDialog()
check("FORM-013 picking Bulk opens the seller's bulk goods with the free amount", d.kind == "option" and d.args[2] == "Bulk"
    and d.args[3] == T("uwm_form_bulkText") and d.args[4][1] == "BARLEY  -  2000" and d.args[4][2] == "WHEAT  -  40000")
d.args[1](2)
check("FORM-013 the choice is the good", form:getFillTypeIndex() == FT.WHEAT and form.rowGood.text == "WHEAT")
reset()
form:onClickGoods(form.goodsList, 1, 4)
check("FORM-013 clicking Bulk again opens the list again", lastDialog() ~= nil and lastDialog().kind == "option")
form.isPicking = false
open(F.REQUEST)
reset()
form:onListSelectionChanged(form.goodsList, 1, 4)
check("FORM-013 a request: the other farm has none: told so", lastDialog().kind == "info" and lastDialog().args[1] == T("uwm_form_noBulkThem"))
open(F.WANTED)
reset()
form:onListSelectionChanged(form.goodsList, 1, 5)
d = lastDialog()
check("FORM-013 a buy order lists every pallet good", d.args[2] == "Pallets" and d.args[3] == T("uwm_form_palletAll") and #d.args[4] == 2)
d.args[1](1)
check("FORM-013 picked a pallet good", form:getIsPallet() and form:getFillTypeIndex() == FT.HONEY and form.palletSizeBox.visible)
newPallet(1, FT.HONEY, 600)
newPallet(1, FT.HONEY, 400)
open(F.OFFER)
reset()
form:onListSelectionChanged(form.goodsList, 1, 5)
check("FORM-013 the seller's pallets: '<good>  -  <liters>  (<n> pallets)'", lastDialog().args[4][1] == "HONEY  -  1000  (2 pallets)")
open(F.BILL)
form:onListSelectionChanged(form.goodsList, 1, 2)
check("FORM-014 the price starts again when the goods change", form.priceInput.text == "20" and form.priceHint.text == "The game's price: 20 per 1,000 liters")

-- FORM-022: the rows of the farm and goods lists
open(F.BILL)
local cell = El("cell")
form:populateCellForItemInSection(form.farmList, 1, 2, cell)
check("FORM-022 a farm row: its name and the farm icon", cell:getAttribute("name").text == "Farm3" and cell:getAttribute("icon").uwmIcon == "farm")
cell = El("cell")
form:populateCellForItemInSection(form.goodsList, 1, 2, cell)
check("FORM-022 a goods row: name, icon, the game's price per 1,000, no arrow", cell:getAttribute("name").text == "Slurry"
    and cell:getAttribute("icon").uwmIcon == "slurry" and cell:getAttribute("price").text == "20 / 1,000 l" and cell:getAttribute("arrow").visible == false,
    cell:getAttribute("price").text)
cell = El("cell")
form:populateCellForItemInSection(form.goodsList, 1, 4, cell)
check("FORM-022 the Bulk row before a pick: Bulk, Choose..., the bulk icon and an arrow", cell:getAttribute("name").text == T("uwm_form_bulk")
    and cell:getAttribute("price").text == "Choose..." and cell:getAttribute("icon").uwmIcon == "bulk"
    and cell:getAttribute("arrow").visible == true and cell:getAttribute("arrow").uwmIcon == "arrow")
form.palletFillType = FT.HONEY
cell = El("cell")
form:populateCellForItemInSection(form.goodsList, 1, 5, cell)
check("FORM-022 the Pallet row after a pick names the good", cell:getAttribute("name").text == T("uwm_form_pallet")
    and cell:getAttribute("price").text == "HONEY" and cell:getAttribute("icon").uwmIcon == "pallet")
form.palletFillType = nil

-- FORM-017 / FORM-019 / FORM-020
open(F.BILL)
form.farmIndex = 1
form.goodIndex = 1
form.qtyInput.text = "2,500"
form.priceInput.text = "100"
form.discountInput.text = "10"
form:onInputChanged()
check("FORM-020 numbers may have commas", near(form:getForm().liters, 2500))
check("FORM-019 the line for electricity", form.rowGood.text == "Electricity" and form.rowPickup.text == "Direct" and form.rowQty.text == "2500"
    and form.rowUnit.text == "kWh" and form.rowPrice.text == "100 / 1,000 kWh" and form.rowDiscount.text == "10 %" and form.rowRepeat.text == "One-off"
    and form.rowAmount.text == "225")
check("FORM-019 the total with subtotal and discount", form.totalLabel.text == "Total due:" and form.totalDetail.text == "Subtotal: 250"
    and form.totalDiscount.text == "Discount 10 %: -25" and form.totalValue.text == "225" and form.totalPill.text == "10 % off")
check("FORM-017 electricity: delivered directly, already reserved, its note", form.infoValue2.text == "Delivered directly"
    and form.infoKey4.text == "Already reserved" and form.pickupNote.text == T("uwm_form_noteElectricity"))
check("FORM-019 the issuer is the seller, the customer the buyer", form.issuerText.text == "Farm1" and form.customerText.text == "Customer: Farm2")
form:onClickRepeat()
form.discountInput.text = ""
form:onInputChanged()
check("FORM-019 a contract: due per delivery, until ended", form.totalLabel.text == "Due per delivery:" and form.totalDetail.text == "Every day - until one of you ends it"
    and form.totalPill.text == "")
form:onClickAmount()
check("FORM-019 all in stock", form.rowQty.text == "All in stock" and form.totalDetail.text == T("uwm_form_totalAll") and form.totalValue.text == "-")
form.goodIndex = 3
form:onInputChanged()
check("FORM-017 manure: the pit entrance, the depot note", form.infoValue2.text == "Manure pit entrance" and form.pickupNote.text == T("uwm_form_noteDepot")
    and form.rowPickup.text == "Depot" and form.rowUnit.text == "l")
form.goodIndex, form.bulkFillType = 4, FT.WHEAT
form:onInputChanged()
check("FORM-017 bulk: the Farma silo pipe, the seller's stock rows", form.infoValue2.text == "Farma silo pipe" and form.infoKey3.text == "Your stock"
    and form.infoValue3.text == "40000" and form.infoKey4.text == "At the depot for sale" and form.infoKey5.text == "Free to sell")
form.goodIndex, form.palletFillType = 5, FT.HONEY
form:onInputChanged()
check("FORM-017 pallets: the pallet pad and its note", form.infoValue2.text == "Pallet pad" and form.pickupNote.text == T("uwm_form_notePallets")
    and form.rowPickup.text == "Pallet pad")
check("FORM-017 the depot's own name", form.depotName.text == "Community Depot")
removeDepots()
form:onInputChanged()
check("FORM-017 no depot: 'Player Trading+ Depot'", form.depotName.text == "Player Trading+ Depot")
DEPOT = newDepot(1, 0)
form.qtyInput.text = "3'000"
check("FORM-020 ... and apostrophes and spaces", near(form:getForm().liters, 3000) and (function() form.qtyInput.text = "1 500" return near(form:getForm().liters, 1500) end)())
-- FORM-023: one rule for commas everywhere
local P = UWMWizard.parseNumber
check("FORM-023 a comma before exactly three digits separates thousands", P("2,500") == 2500 and P("1,234,567") == 1234567
    and P("1,234.5") == 1234.5 and P("1 234,567") == 1234567)
check("FORM-023 any other comma is a decimal comma", P("1,5") == 1.5 and P("12,25") == 12.25 and P("0,1234") == 0.1234 and P(",5") == 0.5,
    tostring(P("1,5")))
check("FORM-023 what isn't a number is nil", P("1,5,5") == nil and P("5,") == nil and P("1.2.3") == nil and P("abc") == nil and P(nil) == nil
    and P("5 %") == nil and P("5 %", true) == 5)
form.qtyInput.text = "1,234,567"
form.priceInput.text = "12,25"
check("FORM-023 the form reads its boxes the same way", near(form:getForm().liters, 1234567) and near(form:getForm().pricePer1000, 12.25))
form.discountInput.text = "1,5"
check("FORM-023 the form's discount: '1,5' is 1.5 %", near(form:getForm().discountPercent, 1.5), tostring(form:getForm().discountPercent))
-- FORM-024: the form's discount box reads like the Approve window's
local function formDiscount(text)
    form.discountInput.text = text
    local f = form:getForm()
    return f.discountPercent, UWMWizard.getFormError(f)
end
check("FORM-024 '5 %' and '5%' are 5 % and the form can be sent", formDiscount("5 %") == 5 and formDiscount("5%") == 5
    and select(2, formDiscount("5 %")) == nil, tostring(formDiscount("5 %")) .. " " .. tostring(select(2, formDiscount("5 %"))))
form.discountInput.text = "12,5 %"
form:onInputChanged()
check("FORM-024 FORM-019 the line shows the typed percent", form.rowDiscount.text == "12.5 %" and form.totalPill.text == "12.5 % off", form.rowDiscount.text)
check("FORM-024 empty is 0", formDiscount("") == 0 and formDiscount("  ") == 0 and select(2, formDiscount("")) == nil)
check("FORM-024 FORM-020 no number is refused, never read as 0", select(2, formDiscount("abc")) == "uwm_error_badDiscount"
    and select(2, formDiscount("5,%")) == "uwm_error_badDiscount" and select(2, formDiscount("1.2.3 %")) == "uwm_error_badDiscount")
check("FORM-024 FORM-020 100 % or more is still refused", select(2, formDiscount("100 %")) == "uwm_error_badDiscount")
form.qtyInput.text, form.priceInput.text, form.discountInput.text = "1 500", "100", ""
local pf = {mode = F.BILL, otherFarmId = 2, fillTypeIndex = FT.LIQUIDMANURE, liters = 5, pricePer1000 = 1, isPallet = true}
check("FORM-020 pallets of a good without pallets", UWMWizard.getFormError(pf) == "uwm_error_formNoGood")

check("FORM-024 FORM-015 a request's discount box ('Seller sets it') is not read", (function()
    open(F.REQUEST)
    local f = form:getForm()
    return f.discountPercent == 0 and not f.discountInvalid
end)())

-- FORM-021: send
open(F.BILL)
form.qtyInput.text = ""
reset()
local starts = {}
local startForm = UWMWizard.startForm
UWMWizard.startForm = function(f) table.insert(starts, f) end
form:onClickSend()
check("FORM-021 a refused form stays open and sends nothing", not form.closed and #starts == 0 and lastDialog().args[1] == T("uwm_error_badAmount"))
form.qtyInput.text = "100"
form:onClickSend()
check("FORM-021 send closes the form and starts the confirm steps", form.closed and #starts == 1 and starts[1].liters == 100 and starts[1].otherFarmId == 2)
form.closed = false
form:onClickBack()
UWMWizard.startForm = startForm
check("FORM-021 Back only closes", form.closed and #starts == 1)

-- FORM-031 / FORM-032: the invoice confirm box
reset()
UWMWizard.startForm({mode = F.REQUEST, otherFarmId = 2, fillTypeIndex = FT.MANURE, liters = 1000, pricePer1000 = 30, repeatDays = 7, discountPercent = 50})
d = lastDialog()
check("FORM-031 the request's confirm box, line by line", d.kind == "yesno" and d.args[3] == "Buy Manure from Farm2\n1000, total 30\n30 per 1,000 liters\nEvery week\n\nSend this order?",
    d.args[3])
d.args[1](nil, false)
check("FORM-032 No sends nothing", #sent == 0)
d.args[1](nil, true)
local r = sent[1].data.invoice
check("FORM-032 Yes sends the request without a discount (the seller sets it)", sent[1].action == A.CREATE and r.sellerFarmId == 2 and r.buyerFarmId == 1
    and r.discountPercent == 0 and r.repeatDays == 7 and r.fillTypeIndex == FT.MANURE and r.amountMode == UWMInvoice.AMOUNT.FIXED)
reset()
UWMWizard.startForm({mode = F.BILL, otherFarmId = 3, fillTypeIndex = FT.HONEY, isPallet = true, palletSize = 5000, amountAll = true, pricePer1000 = 9, discountPercent = 5})
d = lastDialog()
check("FORM-031 a bill: 'all in stock when paid', discount lines, 'Send this bill?'", d.args[3] == "Sell HONEY to Farm3\nAll in stock when paid\n9 per 1,000 liters\n"
    .. "Discount: 5 % (-0)\nBuyer pays: 0\nOne-off\n\nSend this bill?", d.args[3])
d.args[1](nil, true)
r = sent[1].data.invoice
check("FORM-032 the bill carries pallet flag and size, all in stock, discount", r.isPallet and r.palletSize == 5000 and r.amountMode == UWMInvoice.AMOUNT.ALL
    and r.discountPercent == 5 and r.sellerFarmId == 1 and r.buyerFarmId == 3)

-- FORM-033 / FORM-034: standing orders and productions
reset()
local u1 = powerUser(1, 0, 100, "Bakery")
local u2 = powerUser(1, 0, 100, "Mill")
UWMWizard.startForm({mode = F.WANTED, fillTypeIndex = FT.ELECTRICCHARGE, liters = 3000, pricePer1000 = 200, discountPercent = 50})
d = lastDialog()
check("FORM-034 the productions list: Done and each one unpicked", d.kind == "option" and d.args[4][1] == "Done (0 picked)"
    and d.args[4][2] == "[  ] Bakery" and d.args[4][3] == "[  ] Mill")
d.args[1](1)
check("FORM-034 Done with none picked: uwm_error_noTargets", lastDialog().kind == "info" and lastDialog().args[1] == T("uwm_error_noTargets"))
d.args[1](3)
d = lastDialog()
check("FORM-034 picking marks the order", d.args[4][1] == "Done (1 picked)" and d.args[4][3] == "[1] Mill")
d.args[1](2)
d = lastDialog()
check("FORM-034 a second one is [2]", d.args[4][2] == "[2] Bakery" and d.args[4][1] == "Done (2 picked)")
d.args[1](3)
d = lastDialog()
check("FORM-034 picking again removes it", d.args[4][3] == "[  ] Mill" and d.args[4][2] == "[1] Bakery")
d.args[1](1)
d = lastDialog()
check("FORM-033 the buy order's confirm box", d.kind == "yesno" and d.args[3] == "Standing order: buy Electricity from any farm\n3000, total 600\n200 per 1,000 kWh\n"
    .. "Into 1 production(s)\n\n" .. T("uwm_summary_listingMoneyHeld") .. "\n\nPost this standing order?", d.args[3])
d.args[1](nil, true)
local l = sent[1].data.listing
check("FORM-033 Yes posts kind, good, liters, price, no discount, with the production", sent[1].action == A.POST_LISTING and l.kind == UWMListing.KIND.WANTED
    and l.fillTypeIndex == FT.ELECTRICCHARGE and l.liters == 3000 and l.pricePer1000 == 200 and l.discountPercent == 0
    and sent[1].data.targetPlaceables[1] == u1)
reset()
UWMWizard.startForm({mode = F.OFFER, fillTypeIndex = FT.MANURE, liters = 1000, pricePer1000 = 10, discountPercent = 20, isPallet = false})
d = lastDialog()
check("FORM-033 a sell order shows the discount and that the stock is held", contains(d.args[3], "Discount: 20 % (-2)")
    and contains(d.args[3], T("uwm_summary_listingStockHeld")) and contains(d.args[3], "Standing offer: sell Manure to any farm"))
d.args[1](nil, true)
check("FORM-033 ... and posts with the discount", sent[1].data.listing.discountPercent == 20 and sent[1].data.listing.kind == UWMListing.KIND.OFFER)
world()
reset()
UWMWizard.startForm({mode = F.REQUEST, otherFarmId = 2, fillTypeIndex = FT.ELECTRICCHARGE, liters = 10, pricePer1000 = 1})
check("FORM-034 a farm without electricity users is told so at once", lastDialog().kind == "info" and lastDialog().args[1] == T("uwm_error_noTargets") and #sent == 0)
local cap = powerUser(1, 0)
local wz = UWMWizard.new()
for _ = 1, 40 do table.insert(wz.targetPlaceables, {}) end
wz:askTargets(function() end)
lastDialog().args[1](2)
check("FORM-034 at most 32 productions", #wz.targetPlaceables == 40)

-- FORM-030: a buyer of depot goods has nothing to choose (the old reserve question is retired)
reset()
local w2 = UWMWizard.new()
w2.invoice.fillTypeIndex = FT.WHEAT
local doneCalled = false
w2:askBuyerOptions(function() doneCalled = true end)
check("FORM-030 a buyer of bulk goods goes straight on, no question, nothing reserved", doneCalled and #dialogLog == 0
    and not w2.invoice.reserve, tostring(#dialogLog))

-- FORM-040: accepting
world()
g_currentMission.playerUserId = 20
g_currentMission.getFarmId = function() return 2 end
local bakery = powerUser(2, 0, 100, "Bakery")
local bill = inv({ft = FT.ELECTRICCHARGE, liters = 50, price = 10})
bill.id, bill.creatorFarmId = 3, 1
reset()
UWMWizard.startAccept(bill)
lastDialog().args[1](2)
lastDialog().args[1](1)
d = lastDialog()
check("FORM-040 the buyer picks productions, then 'Accept and pay?'", d.kind == "yesno" and contains(d.args[3], "Into 1 production(s)")
    and contains(d.args[3], "Accept and pay?"))
d.args[1](nil, true)
check("FORM-040 Yes sends the accept with the buyer's reserve and productions", sent[1].action == A.ACCEPT and sent[1].data.invoiceId == 3
    and sent[1].data.targetPlaceables[1] == bakery and sent[1].data.reserve == false)
g_currentMission.getFarmId = function() return 1 end
g_currentMission.playerUserId = 10
local requestInv = inv({ft = FT.MANURE})
requestInv.id, requestInv.creatorFarmId = 4, 2
local approved = nil
local approveShow = UWMApproveDialog.show
UWMApproveDialog.show = function(i) approved = i end
UWMWizard.startAccept(requestInv)
UWMApproveDialog.show = approveShow
check("FORM-040 the seller of a request gets the Approve window", approved == requestInv)
local ownBill = inv({ft = FT.MANURE})
ownBill.id, ownBill.creatorFarmId = 5, 1
reset()
UWMWizard.startAccept(ownBill)
d = lastDialog()
check("FORM-040 any other accept: 'Accept this order?'", d.kind == "yesno" and contains(d.args[3], "Accept this order?"))
d.args[1](nil, true)
check("FORM-040 ... sent without buyer's choices", sent[1].action == A.ACCEPT and sent[1].data.reserve == nil and sent[1].data.targetPlaceables == nil)

-- FORM-050 .. FORM-053: the Approve window
local APPROVE_IDS = {"discountInput", "discountKey", "discountValue", "fromText", "goodsIcon", "goodsText", "headIcon", "noteText", "pickupText", "priceText",
    "subtotalKey", "subtotalValue", "totalLabel", "totalValue"}
local ap = withElements(UWMApproveDialog.new(), APPROVE_IDS)
UWMApproveDialog.instance = ap
local rq = inv({seller = 1, buyer = 2, ft = FT.LIQUIDMANURE, liters = 1000, price = 200})
rq.id, rq.creatorFarmId = 8, 2
GUI.dialogs = {}
UWMApproveDialog.show(rq)
ap:onOpen()
check("FORM-050 who, goods, pickup, price, who pays", GUI.dialogs[1] == "UWMApproveDialog" and ap.fromText.text == "From Farm2"
    and ap.goodsText.text == "Slurry  -  1000, One-off" and ap.pickupText.text == "Pickup: Slurry lane (tank)" and ap.priceText.text == "200 / 1,000 l"
    and ap.totalLabel.text == "Farm2 pays you" and ap.discountInput.text == "" and FOCUSED == ap.discountInput)
check("FORM-051 no discount: subtotal and total only", ap.subtotalKey.text == "1000 at 200 / 1,000 l" and ap.subtotalValue.text == "200"
    and ap.discountKey.text == "" and ap.totalValue.text == "200" and ap.noteText.text == "")
ap.discountInput.text = "12.5 %"
ap:onInputChanged()
check("FORM-051 with 12.5 %: the money off, the total and the note", ap.discountKey.text == "Your discount 12.5 %" and ap.discountValue.text == "- 25"
    and ap.totalValue.text == "175" and ap.noteText.text == 'Farm2 is told the request was approved, with "12.5 % off".', ap.noteText.text)
ap.discountInput.text = "100"
ap:onInputChanged()
check("FORM-051 an invalid discount says so", ap.discountKey.text == T("uwm_error_badDiscount") and ap.totalValue.text == "200")
local function discountOf(text) ap.discountInput.text = text return ap:getDiscount() end
check("FORM-052 empty is 0; spaces, apostrophes and % are dropped", discountOf("  ") == 0 and discountOf(" 5 %") == 5 and discountOf("2'0") == 20)
check("FORM-052 FORM-023 a decimal comma: '1,5' is 1.5 %, not 15 %", discountOf("1,5") == 1.5 and discountOf("12,25 %") == 12.25, tostring(discountOf("1,5")))
check("FORM-052 FORM-023 a thousands comma makes it 100 or more: refused", discountOf("1,500") == nil)
ap.discountInput.text = "1,5"
ap:onInputChanged()
check("FORM-023 FORM-051 the totals show the decimal comma's discount", ap.discountKey.text == "Your discount 1.5 %" and ap.totalValue.text == "197",
    ap.discountKey.text .. " / " .. ap.totalValue.text)
check("FORM-052 under 0, 100 or more, or no number is invalid", discountOf("-1") == nil and discountOf("100") == nil and discountOf("abc") == nil
    and discountOf("99.9") == 99.9)
rq.amountMode = UWMInvoice.AMOUNT.ALL
ap.discountInput.text = ""
ap:onInputChanged()
check("FORM-051 'all in stock' has no total", ap.subtotalKey.text == T("uwm_summary_amountAll") and ap.totalValue.text == "-")
rq.amountMode = UWMInvoice.AMOUNT.FIXED
rq.discountPercent = 5
ap:onOpen()
check("FORM-050 an older request's discount fills the box", ap.discountInput.text == "5")
reset()
ap.closed = false
ap.discountInput.text = "150"
ap:onClickApprove()
check("FORM-053 an invalid discount: a message, the window stays", not ap.closed and #sent == 0 and lastDialog().args[1] == T("uwm_error_badDiscount"))
ap.discountInput.text = "7"
ap:onClickApprove()
check("FORM-053 Approve accepts with the discount and closes", ap.closed and sent[1].action == A.ACCEPT and sent[1].data.invoiceId == 8
    and sent[1].data.discountPercent == 7)
ap.closed = false
ap:onClickDecline()
check("FORM-053 Decline declines and closes", ap.closed and sent[2].action == A.DECLINE and sent[2].data.invoiceId == 8)
ap.closed = false
ap:onClickBack()
check("FORM-053 Back only closes", ap.closed and #sent == 2)

-- FORM-061 .. FORM-064: trading on a standing order
world()
silo(1, {[FT.MANURE] = 2500.7})
local wanted = UWMListing.new()
wanted.id, wanted.farmId, wanted.kind, wanted.fillTypeIndex, wanted.liters, wanted.remaining, wanted.pricePer1000 = 6, 2, UWMListing.KIND.WANTED, FT.MANURE, 9000, 4000, 10
check("FORM-063 selling: the smaller of what is left and the free stock, rounded down", UWMWizard.getTradeMax(wanted, 1) == 2500)
reset()
UWMWizard.startTrade(wanted)
d = lastDialog()
check("FORM-063 FORM-064 the prompt: left, price and the farm's free stock; the suggestion", d.kind == "text" and d.args[3] == "2500"
    and d.args[4] == "How much do you want to sell them? 4000 still wanted, at 10 / 1,000 l.\nYou have 2500 free in stock.", d.args[4])
d.args[1](nil, "0", true)
check("FORM-061 an amount of 0 is refused", lastDialog().kind == "info" and lastDialog().args[1] == T("uwm_error_badAmount"))
d.args[1](nil, "4000.02", true)
check("FORM-061 more than is left is refused", lastDialog().args[1] == T("uwm_error_listingTooMuch"))
local count = #dialogLog
d.args[1](nil, "12", false)
check("FORM-061 Cancel does nothing", #dialogLog == count)
d.args[1](nil, "1,200", true)
d = lastDialog()
check("FORM-062 the confirm box for selling", d.kind == "yesno" and d.args[3] == "Sell 1200 of Manure to Farm2 for 12\n\n" .. T("uwm_confirm_tradeSell"), d.args[3])
d.args[1](nil, true)
check("FORM-062 Yes sends the trade with the amount", sent[1].action == A.TRADE_LISTING and sent[1].data.listingId == 6 and sent[1].data.liters == 1200
    and sent[1].data.targetPlaceables == nil)
-- more free stock than is still wanted: the suggestion is what is left, the prompt says the whole free stock
wanted.remaining = 1000
check("FORM-063 selling: no more than is left", UWMWizard.getTradeMax(wanted, 1) == 1000)
reset()
UWMWizard.startTrade(wanted)
d = lastDialog()
check("FORM-064 the prompt says the farm's whole free stock, not the suggestion", d.args[3] == "1000"
    and d.args[4] == "How much do you want to sell them? 1000 still wanted, at 10 / 1,000 l.\nYou have 2500 free in stock.", d.args[4])
-- a pallet buy order: the farm's pallets count, not what its storages hold (the server checks the same, ORD-013)
silo(1, {[FT.HONEY] = 9000})
newPallet(1, FT.HONEY, 700.5)
newPallet(1, FT.HONEY, 500)
newPallet(2, FT.HONEY, 3000)
local palletWanted = UWMListing.new()
palletWanted.id, palletWanted.farmId, palletWanted.kind, palletWanted.fillTypeIndex, palletWanted.liters, palletWanted.remaining = 8, 2, UWMListing.KIND.WANTED, FT.HONEY, 5000, 5000
palletWanted.pricePer1000, palletWanted.isPallet = 10, true
check("FORM-063 a pallet buy order: the farm's pallet stock, rounded down", UWMWizard.getTradeStock(palletWanted, 1) == 1200
    and UWMWizard.getTradeMax(palletWanted, 1) == 1200, tostring(UWMWizard.getTradeMax(palletWanted, 1)))
reset()
UWMWizard.startTrade(palletWanted)
d = lastDialog()
check("FORM-064 a pallet buy order: the prompt says the pallet stock", d.args[3] == "1200" and contains(d.args[4], "You have 1200 free in stock."), d.args[4])
palletWanted.isPallet = false
check("FORM-063 the same good loose: the storage's free stock", UWMWizard.getTradeMax(palletWanted, 1) == 5000)
local power = UWMListing.new()
power.id, power.farmId, power.kind, power.fillTypeIndex, power.liters, power.remaining, power.pricePer1000 = 7, 2, UWMListing.KIND.OFFER, FT.ELECTRICCHARGE, 900, 800.6, 100
check("FORM-063 buying: what is left, rounded down", UWMWizard.getTradeMax(power, 1) == 800)
local mine = powerUser(1, 0, 1000, "Bakery")
reset()
UWMWizard.startTrade(power)
check("FORM-064 the buying prompt has no stock line", lastDialog().args[4] == "How much do you want to buy? 800.6 left, at 100 / 1,000 kWh.")
lastDialog().args[1](nil, "500", true)
check("FORM-061 buying electricity asks for the productions", lastDialog().kind == "option")
lastDialog().args[1](2)
lastDialog().args[1](1)
d = lastDialog()
check("FORM-062 the confirm box for buying electricity", d.args[3] == "Buy 500 of Electricity from Farm2 for 50\n\n" .. T("uwm_confirm_tradeBuyKWh"), d.args[3])
d.args[1](nil, true)
check("FORM-062 ... sent with the productions", sent[1].data.liters == 500 and sent[1].data.targetPlaceables[1] == mine)

-- FORM-070: the older step-by-step wizard
world()
reset()
UWMWizard.startNew()
lastDialog().args[1](1)                 -- sell
check("FORM-070 sell -> which farm", lastDialog().args[3] == T("uwm_wizard_farmBuyer") and #lastDialog().args[4] == 2)
lastDialog().args[1](2)                 -- the second farm in the list
lastDialog().args[1](2)                 -- slurry
lastDialog().args[1](1)                 -- a set amount
lastDialog().args[1](nil, "1 000", true)
check("FORM-070 the price prompt shows the game's price", contains(lastDialog().args[4], "The game's price: 20 per 1,000 liters") and lastDialog().args[3] == "20")
lastDialog().args[1](nil, "25", true)
lastDialog().args[1](3)                 -- every week
d = lastDialog()
check("FORM-070 a bill goes to the confirm box", d.kind == "yesno" and contains(d.args[3], "Send this bill?"))
d.args[1](nil, true)
r = sent[1].data.invoice
check("FORM-070 the same request as the form", sent[1].action == A.CREATE and r.sellerFarmId == 1 and r.fillTypeIndex == FT.LIQUIDMANURE
    and r.liters == 1000 and r.pricePer1000 == 25 and r.repeatDays == 7 and r.amountMode == UWMInvoice.AMOUNT.FIXED)
reset()
silo(1, {[FT.MANURE] = 777.9})
UWMWizard.startListing()
lastDialog().args[1](1)                 -- sell
lastDialog().args[1](3)                 -- manure
check("FORM-070 a sell order suggests the free stock", lastDialog().kind == "text" and lastDialog().args[3] == "777")
lastDialog().args[1](nil, "700", true)
lastDialog().args[1](nil, "5", true)
lastDialog().args[1](nil, true)
check("FORM-070 the standing order is posted", sent[1].action == A.POST_LISTING and sent[1].data.listing.liters == 700
    and sent[1].data.listing.kind == UWMListing.KIND.OFFER and sent[1].data.listing.pricePer1000 == 5)

return done()
