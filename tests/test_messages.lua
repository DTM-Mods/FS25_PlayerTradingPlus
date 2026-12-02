-- Texts, formats, notifications (docs/specs/messages.md)
local UWM = PlayerTradingPlus
world()
local shown = {}
g_currentMission.addIngameNotification = function(_, kind, text) table.insert(shown, {kind = kind, text = text}) end

-- MSG-002
check("MSG-002 our goods by their texts", UWM.getGoodName(FT.ELECTRICCHARGE) == "Electricity" and UWM.getGoodName(FT.LIQUIDMANURE) == "Slurry"
    and UWM.getGoodName(FT.MANURE) == "Manure")
check("MSG-002 others by the game's title, unknown '?'", UWM.getGoodName(FT.WHEAT) == "WHEAT" and UWM.getGoodName(99) == "?")

-- MSG-003 / MSG-004
local calls = {}
local fmt = {number = g_i18n.formatNumber, volume = g_i18n.formatVolume, money = g_i18n.formatMoney}
g_i18n.formatNumber = function(_, v, d) table.insert(calls, "number " .. v .. " " .. tostring(d)) return "N" .. v end
g_i18n.formatVolume = function(_, v, d) table.insert(calls, "volume " .. v .. " " .. tostring(d)) return "V" .. v end
g_i18n.formatMoney = function(_, v, d, cur, pre) table.insert(calls, "money " .. v .. " " .. tostring(d) .. " " .. tostring(cur) .. " " .. tostring(pre)) return "$" .. v end
local byIndex = g_fillTypeManager.getFillTypeByIndex
g_fillTypeManager.getFillTypeByIndex = function(self, i) local t = byIndex(self, i) if t and i == FT.ELECTRICCHARGE then t.unitShort = "kWh" end return t end
check("MSG-003 electricity with its unit", UWM.formatAmount(FT.ELECTRICCHARGE, 4123) == "N4123 kWh" and calls[1] == "number 4123 0")
check("MSG-003 other goods in the volume format, no decimals", UWM.formatAmount(FT.MANURE, 50) == "V50" and calls[2] == "volume 50 0")
g_fillTypeManager.getFillTypeByIndex = function(self, i) local t = byIndex(self, i) if t then t.unitShort = "" end return t end
check("MSG-003 electricity without a unit: volume format", UWM.formatAmount(FT.ELECTRICCHARGE, 7) == "V7")
g_fillTypeManager.getFillTypeByIndex = byIndex
check("MSG-004 money: no decimals, with the currency", UWM.formatMoney(12.5) == "$12.5" and calls[#calls] == "money 12.5 0 true true")
g_i18n.formatNumber, g_i18n.formatVolume, g_i18n.formatMoney = fmt.number, fmt.volume, fmt.money

-- MSG-005
check("MSG-005 whole percentages without decimals", UWMManager.formatPercent(10) == "10" and UWMManager.formatPercent(9.996) == "10"
    and UWMManager.formatPercent(0) == "0")
check("MSG-005 else one decimal", UWMManager.formatPercent(12.5) == "12.5" and UWMManager.formatPercent(12.34) == "12.3")

-- MSG-010 .. MSG-012
g_currentMission.getIsClient = function() return true end
g_currentMission.getFarmId = function() return 2 end
UWM.showNotification(1, "uwm_notify_newBill", "Farm1", FT.MANURE, "")
check("MSG-010 another farm's message isn't shown", #shown == 0)
g_currentMission.getIsClient = function() return false end
UWM.showNotification(2, "uwm_notify_newBill", "Farm1", FT.MANURE, "")
check("MSG-010 not on a server without a player", #shown == 0)
g_currentMission.getIsClient = function() return true end
UWM.showNotification(2, "uwm_notify_newBill", "Farm1", FT.MANURE, "")
check("MSG-011 '<farm> sent you a bill for <good>.'", shown[1].text == "Farm1 sent you a bill for Manure." and shown[1].kind == FSBaseMission.INGAME_NOTIFICATION_INFO,
    shown[1].text)
UWM.showNotification(2, "uwm_notify_receipt", "Farm1", FT.LIQUIDMANURE, "5 delivered or collected, 1 paid, 0 refunded")
check("MSG-011 the detail is the third part", shown[2].text == "Invoice with Farm1 for Slurry finished: 5 delivered or collected, 1 paid, 0 refunded.", shown[2].text)
UWM.showNotification(2, "uwm_notify_depotJoined", "Farm1, Farm3", FT.UNKNOWN, "Farm2")
check("MSG-011 depot messages: owners, then the detail", shown[3].text == "Depot (Farm1, Farm3): Farm2 joined.", shown[3].text)
UWM.showNotification(2, "uwm_notify_depotOffer", "Farm1", FT.UNKNOWN, nil)
check("MSG-011 no detail shows empty", contains(shown[4].text, "would be  a day"), shown[4].text)
local criticals = {}
for _, k in ipairs({"uwm_notify_contractFailed", "uwm_notify_depotUnpaid", "uwm_notify_depotSuspended", "uwm_notify_depotArrears",
    "uwm_notify_ended", "uwm_notify_depotLeft"}) do
    shown = {}
    UWM.showNotification(2, k, "F", FT.MANURE, "1")
    criticals[k] = shown[1].kind == FSBaseMission.INGAME_NOTIFICATION_CRITICAL
end
check("MSG-012 the four critical messages", criticals.uwm_notify_contractFailed and criticals.uwm_notify_depotUnpaid
    and criticals.uwm_notify_depotSuspended and criticals.uwm_notify_depotArrears)
check("MSG-012 others are info", not criticals.uwm_notify_ended and not criticals.uwm_notify_depotLeft)
g_currentMission.getIsClient = function() return false end
g_currentMission.getFarmId = function() return 1 end

-- MSG-013 / MSG-014
world()
local i = inv({seller = 1, buyer = 3, ft = FT.MANURE})
M:notify(1, "uwm_notify_declined", i)
check("MSG-013 a message about an invoice names the other farm and the good", EVENTS[1].farmName == "Farm3" and EVENTS[1].fillTypeIndex == FT.MANURE)
M:notify(0, "uwm_notify_declined", i)
M:notify(nil, "uwm_notify_declined", i)
check("MSG-013 none for the spectators or no farm", #EVENTS == 1)
M:notify(2, "uwm_notify_declined", nil)
check("MSG-013 without an invoice: no farm, unknown good", EVENTS[2].farmName == "" and EVENTS[2].fillTypeIndex == FT.UNKNOWN)
clearEvents()
i.discountPercent = 10
M:notify(3, "uwm_notify_newBill", i)
M:notify(1, "uwm_notify_newOrder", i)
M:notify(1, "uwm_notify_accepted", i)
M:notify(1, "uwm_notify_declined", i)
M:notify(1, "uwm_notify_accepted", i, "given")
check("MSG-014 new bill / new order / accepted use the Discount texts with '10 % off'", EVENTS[1].key == "uwm_notify_newBillDiscount"
    and EVENTS[2].key == "uwm_notify_newOrderDiscount" and EVENTS[3].key == "uwm_notify_acceptedDiscount" and EVENTS[1].detail == "10 % off")
check("MSG-014 others, or with a detail given, keep their text", EVENTS[4].key == "uwm_notify_declined" and EVENTS[5].key == "uwm_notify_accepted"
    and EVENTS[5].detail == "given")
check("MSG-014 the Discount texts read '<farm> sent you a bill for <good>, <discount>.'",
    string.format(T("uwm_notify_newBillDiscount"), "Farm1", "Manure", "10 % off") == "Farm1 sent you a bill for Manure, 10 % off.")

-- MSG-020
i = inv({ft = FT.MANURE})
i.totalLiters, i.totalMoney, i.totalRefund = 4000, 132, 198
check("MSG-020 the receipt line", UWMManager.getReceiptLine(i) == "4000 delivered or collected, 132 paid, 198 refunded", UWMManager.getReceiptLine(i))
i.discountPercent, i.totalMoney = 20, 80
check("MSG-020 with a discount: what it took off what was paid (80 paid = 100 less 20 %)",
    UWMManager.getReceiptLine(i) == "4000 delivered or collected, 80 paid, 198 refunded, 20 % off (20)", UWMManager.getReceiptLine(i))
i.discountPercent = 0
check("MSG-020 the discount on money paid is 0 without a discount", i:getDiscountOnPaid(80) == 0)

-- MSG-030
shown = {}
UWM.onRequestResult(true, "uwm_result_accepted")
UWM.onRequestResult(false, "uwm_error_noMoney")
UWM.onRequestResult(false, "")
UWM.onRequestResult(true, nil)
check("MSG-030 OK in green, refused in red, nothing without a text", #shown == 2 and shown[1].kind == FSBaseMission.INGAME_NOTIFICATION_OK
    and shown[1].text == "Invoice accepted." and shown[2].kind == FSBaseMission.INGAME_NOTIFICATION_CRITICAL
    and shown[2].text == "The buyer doesn't have enough money")

return done()
