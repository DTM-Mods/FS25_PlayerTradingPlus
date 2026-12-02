-- Depot membership, upkeep shares, debts (docs/specs/membership.md)

-- MEMB-001: no depot, no trading of any kind
world({noDepot = true})
silo(1, {[FT.LIQUIDMANURE] = 5000})
local ok, key = post(10, {ft = FT.LIQUIDMANURE, liters = 100})
check("MEMB-001 no depot: a standing order is refused", not ok and key == "uwm_error_noDepot", key)
M.members[2] = UWMManager.newMember(UWMManager.MEMBER.OFFERED)
ok, key = req(20, A.JOIN_DEPOT)
check("MEMB-001 no depot: an offer can't be answered", not ok and key == "uwm_error_noDepot", key)
check("MEMB-001 getCanTrade says why", select(2, M:getCanTrade(1, 2)) == "uwm_error_noDepot")

-- MEMB-002 / MEMB-003: owners take part and are never suspended
world()
M.members[1] = UWMManager.newMember(UWMManager.MEMBER.MEMBER)
M.members[1].suspended = true
check("MEMB-003 an owner with a suspended entry is not suspended", not M:getIsSuspended(1) and M:getCanTrade(1, 2))
M.members[2].suspended = true
check("MEMB-003 a suspended member is", M:getIsSuspended(2) and select(2, M:getCanTrade(2, 1)) == "uwm_error_suspended")
check("MEMB-004 trading with a suspended farm", select(2, M:getCanTrade(1, 2)) == "uwm_error_otherNotMember")
M.members[3] = nil
check("MEMB-002 a farm without membership doesn't take part", not M:getIsParticipant(3)
    and select(2, M:getCanTrade(3, nil)) == "uwm_error_notMember")
check("MEMB-004 nor can others trade with it", select(2, M:getCanTrade(1, 3)) == "uwm_error_otherNotMember")
check("MEMB-002 the owner takes part without membership", (function() M.members[1] = nil return M:getIsParticipant(1) end)())

-- MEMB-010: offers every 2 seconds while a depot stands; spectators and owners get none
world({noDepot = true})
farms[0] = {farmId = 0, name = "Spectators", money = 0, managers = {}}
newDepot(1, 300)
M:update(0)
check("MEMB-010 first update: farms 2 and 3 offered, not the owner, not the spectators", M.members[2] ~= nil
    and M.members[2].state == UWMManager.MEMBER.OFFERED and M.members[3] ~= nil and M.members[1] == nil and M.members[0] == nil)
local offer = notes(2, "uwm_notify_depotOffer")[1]
check("MEMB-010 the offer names the owner and the share after joining (300 / 2)", offer ~= nil and offer.farmName == "Farm1"
    and offer.detail == "150", offer and offer.detail)
farms[0] = nil
farms[4] = {farmId = 4, name = "Farm4", money = 1000, managers = {[40] = true}}
farms[4].getBalance = function(self) return self.money end
M:update(1000)
check("MEMB-010 a new farm isn't offered before 2 seconds have passed", M.members[4] == nil)
M:update(1000)
check("MEMB-010 ... and is after 2 seconds", M.members[4] ~= nil and M.members[4].state == UWMManager.MEMBER.OFFERED)
-- MEMB-011
farms[4] = nil
M.membershipTimer = 0
M:update(0)
check("MEMB-011 a farm that is gone loses its entry", M.members[4] == nil)
-- MEMB-012: a depot placed or removed: the next update checks at once
world({noDepot = true})
M.membershipTimer = 99999
newDepot(1, 0)
check("MEMB-012 no offers before the change is reported", M.members[2] == nil)
UWMDepot.raiseDepotsChanged()
M:update(0)
check("MEMB-012 after a depot change the next update offers", M.members[2] ~= nil and M.members[3] ~= nil)
world({noDepot = true})
M:updateMemberships()
check("MEMB-010 no depot: no offers", next(M.members) == nil)

-- MEMB-013: answering
world({noDepot = true})
newDepot(1, 100)
newDepot(3, 100)
M.members[2] = UWMManager.newMember(UWMManager.MEMBER.OFFERED)
clearEvents()
ok, key = req(20, A.JOIN_DEPOT)
check("MEMB-013 Yes: member, uwm_result_joined", ok and key == "uwm_result_joined" and M.members[2].state == UWMManager.MEMBER.MEMBER, key)
local j1, j3 = notes(1, "uwm_notify_depotJoined")[1], notes(3, "uwm_notify_depotJoined")[1]
check("MEMB-013 every owner is told who joined", j1 ~= nil and j3 ~= nil and j1.detail == "Farm2" and j1.farmName == "Farm1, Farm3")
ok, key = req(20, A.JOIN_DEPOT)
check("MEMB-013 no open offer: uwm_error_noOffer", not ok and key == "uwm_error_noOffer", key)
M.members[2] = UWMManager.newMember(UWMManager.MEMBER.OFFERED)
clearEvents()
ok, key = req(20, A.DECLINE_DEPOT)
check("MEMB-013 No: declined, uwm_result_notJoined, nobody told", ok and key == "uwm_result_notJoined"
    and M.members[2].state == UWMManager.MEMBER.DECLINED and #notes(1, "uwm_notify_depotJoined") == 0, key)

-- MEMB-014: asking again
ok, key = req(20, A.REQUEST_DEPOT)
check("MEMB-014 a farm that declined gets a new offer", ok and key == "uwm_result_requested" and M.members[2].state == UWMManager.MEMBER.OFFERED
    and #notes(2, "uwm_notify_depotOffer") == 1, key)
ok, key = req(20, A.REQUEST_DEPOT)
check("MEMB-014 with an offer open: uwm_error_offerOpen", not ok and key == "uwm_error_offerOpen", key)
ok, key = req(10, A.REQUEST_DEPOT)
check("MEMB-014 an owner already takes part: uwm_error_alreadyMember", not ok and key == "uwm_error_alreadyMember", key)
M.members[2] = nil
ok, key = req(20, A.REQUEST_DEPOT)
check("MEMB-014 a farm without an entry gets one", ok and M.members[2].state == UWMManager.MEMBER.OFFERED and M.members[2].rejoinWait == 0, key)
removeDepots()
M.members[2].state = UWMManager.MEMBER.DECLINED
ok, key = req(20, A.REQUEST_DEPOT)
check("MEMB-014 without a depot: uwm_error_noDepot", not ok and key == "uwm_error_noDepot", key)

-- MEMB-020 .. MEMB-022: leaving
world({noDepot = true})
newDepot(1, 200)
newDepot(3, 100)
M.members[2] = UWMManager.newMember(UWMManager.MEMBER.MEMBER)
M.members[2].arrears = 0.4
ok, key = req(30, A.LEAVE_DEPOT)
check("MEMB-020 an owner without membership can't leave", not ok and key == "uwm_error_notMember", key)
M.members[3] = UWMManager.newMember(UWMManager.MEMBER.MEMBER)
ok, key = req(30, A.LEAVE_DEPOT)
check("MEMB-020 an owner with a member entry can't leave either", not ok and key == "uwm_error_notMember", key)
clearEvents()
ok, key = req(20, A.LEAVE_DEPOT)
check("MEMB-021 a debt under 0.50 is not taken", ok and #MONEY == 0 and #notes(2, "uwm_notify_depotDebtTaken") == 0, key)
check("MEMB-022 left: owes nothing, declined, 6 months", M.members[2].arrears == 0 and M.members[2].state == UWMManager.MEMBER.DECLINED
    and M.members[2].rejoinWait == 6 and M.members[2].missedMonths == 0)
check("MEMB-022 every owner is told who left", notes(1, "uwm_notify_depotLeft")[1].detail == "Farm2" and notes(3, "uwm_notify_depotLeft")[1] ~= nil)
ok, key = req(20, A.LEAVE_DEPOT)
check("MEMB-020 a farm that is no member can't leave", not ok and key == "uwm_error_notMember", key)
M.members[2] = UWMManager.newMember(UWMManager.MEMBER.MEMBER)
M.members[2].arrears = 300
farms[2].money = 0
clearEvents()
req(20, A.LEAVE_DEPOT)
check("MEMB-021 the debt goes to the owners by their part of the upkeep (200 : 100)", near(farms[2].money, -300)
    and near(farms[1].money, 10200) and near(farms[3].money, 10100), farms[1].money)
check("MEMB-021 booked as depot upkeep", MONEY[1].moneyType == MoneyType.UWM_DEPOT_EXPENSE and MONEY[2].moneyType == MoneyType.UWM_DEPOT_INCOME)
check("MEMB-021 the farm is told the amount", notes(2, "uwm_notify_depotDebtTaken")[1].detail == "300")

-- MEMB-030: the daily share
world({noDepot = true})
check("MEMB-030 nobody takes part: share 0", M:getParticipantCount() == 0 and M:getDailyShare(2) == 0)
newDepot(1, 200)
newDepot(1, 100)
newDepot(0, 999)          -- a spectator's depot pays nothing
M.members[2] = UWMManager.newMember(UWMManager.MEMBER.MEMBER)
M.members[3] = UWMManager.newMember(UWMManager.MEMBER.OFFERED)
check("MEMB-030 owner of two depots counts once, plus the member: 300 / 2", near(M:getDailyShare(1), 150) and near(M:getDailyShare(2), 150))
check("MEMB-030 a farm not taking part sees the share after joining: 300 / 3", near(M:getDailyShare(3), 100))
removeDepots()
check("MEMB-030 no depot: share 0", M:getDailyShare(2) == 0)

-- MEMB-031: daily charge
world({noDepot = true})
newDepot(1, 200)
newDepot(3, 100)
M.members[2] = UWMManager.newMember(UWMManager.MEMBER.MEMBER)
clearEvents()
M:onDayChanged()
check("MEMB-031 the member pays the share (300 / 3 = 100) split 2 : 1", near(farms[2].money, 9900) and near(farms[1].money, 10000 + 200 / 3)
    and near(farms[3].money, 10000 + 100 / 3), farms[1].money)
check("MEMB-031 as depot upkeep expense and income", MONEY[1].moneyType == MoneyType.UWM_DEPOT_EXPENSE and MONEY[2].moneyType == MoneyType.UWM_DEPOT_INCOME)
farms[2].money = 99
clearEvents()
M:onDayChanged()
check("MEMB-031 short of money: nothing taken, the share is owed", near(farms[2].money, 99) and near(M.members[2].arrears, 100) and #MONEY == 0)
M:onDayChanged()
check("MEMB-031 the message has the whole debt", notes(2, "uwm_notify_depotUnpaid")[2].detail == "200", notes(2, "uwm_notify_depotUnpaid")[2].detail)
world({noDepot = true})
newDepot(1, 0)
M.members[2] = UWMManager.newMember(UWMManager.MEMBER.MEMBER)
M:onDayChanged()
check("MEMB-031 no upkeep: nothing charged", #MONEY == 0 and M.members[2].arrears == 0)
check("MEMB-031 clients charge nothing", (function()
    world({upkeep = 300}); M.isServer = false; M:onDayChanged(); return #MONEY == 0 and near(farms[2].money, 10000) end)())

-- MEMB-032 / MEMB-033: month's end
world({upkeep = 300})
M.members[2].arrears = 50
M:onPeriodChanged()
check("MEMB-032 first month in debt: told uwm_notify_depotArrears with the debt", M.members[2].missedMonths == 1
    and notes(2, "uwm_notify_depotArrears")[1].detail == "50" and not M.members[2].suspended)
M:onPeriodChanged()
check("MEMB-032 second month: suspended, told uwm_notify_depotSuspended", M.members[2].suspended
    and notes(2, "uwm_notify_depotSuspended")[1].detail == "50")
M:onPeriodChanged()
check("MEMB-032 third month while suspended: arrears message again", #notes(2, "uwm_notify_depotSuspended") == 1
    and #notes(2, "uwm_notify_depotArrears") == 2 and M.members[2].missedMonths == 3)
M.members[3].missedMonths = 1
M.members[3].arrears = 0.49
M:onPeriodChanged()
check("MEMB-032 under 0.50 counts as no debt: missed months back to 0", M.members[3].missedMonths == 0)
M.members[3].state = UWMManager.MEMBER.DECLINED
M.members[3].rejoinWait = 2
M.members[3].arrears = 10
M:onPeriodChanged()
check("MEMB-033 the rejoin wait counts down; a farm that left counts no months", M.members[3].rejoinWait == 1 and M.members[3].missedMonths == 0)
M.isServer = false
M:onPeriodChanged()
check("MEMB-033 clients count nothing", M.members[3].rejoinWait == 1)

-- MEMB-034: paying the debt
world({noDepot = true})
newDepot(1, 200)
newDepot(3, 100)
M.members[2] = UWMManager.newMember(UWMManager.MEMBER.MEMBER)
ok, key = req(20, A.PAY_ARREARS)
check("MEMB-034 no debt: uwm_error_noArrears", not ok and key == "uwm_error_noArrears", key)
M.members[2].arrears, M.members[2].missedMonths, M.members[2].suspended = 90, 2, true
clearEvents()
ok, key = req(20, A.PAY_ARREARS)
check("MEMB-034 paid to the owners by their part, reset", ok and key == "uwm_result_arrearsPaid" and near(farms[1].money, 10060)
    and near(farms[3].money, 10030) and near(farms[2].money, 9910) and M.members[2].arrears == 0 and M.members[2].missedMonths == 0
    and not M.members[2].suspended, key)
check("MEMB-034 booked as depot upkeep", MONEY[1].moneyType == MoneyType.UWM_DEPOT_EXPENSE)
M.members[2].arrears = 50
removeDepots()
clearEvents()
ok = req(20, A.PAY_ARREARS)
check("MEMB-034 no depot left: the debt is just cleared", ok and M.members[2].arrears == 0 and #MONEY == 0 and near(farms[2].money, 9910))

-- MEMB-040: owner names, no messages for the spectators
world({noDepot = true})
newDepot(3, 1)
newDepot(1, 1)
check("MEMB-040 owners by farm id", M:getDepotOwnerNames() == "Farm1, Farm3", M:getDepotOwnerNames())
clearEvents()
M:notifyDepot(0, "uwm_notify_depotOffer", "1")
M:notifyDepot(nil, "uwm_notify_depotOffer", "1")
check("MEMB-040 nothing for the spectators or no farm", #EVENTS == 0)
M:notifyDepot(2, "uwm_notify_depotOffer", "5")
check("MEMB-040 a depot message carries the owner names", EVENTS[1].farmName == "Farm1, Farm3" and EVENTS[1].detail == "5")

-- MEMB-050: the admin setting
world()
g_currentMission.userManager = {getUserByUserId = function(_, u) return {getIsMasterUser = function() return u == 99 end} end}
ok, key = req(99, A.SET_MULTIPLE_DEPOTS, {flag = true})
check("MEMB-050 the master user switches it on", ok and key == "uwm_result_multipleOn" and M.allowMultipleDepots, key)
ok, key = req(99, A.SET_MULTIPLE_DEPOTS, {flag = false})
check("MEMB-050 and off", ok and key == "uwm_result_multipleOff" and not M.allowMultipleDepots, key)
ok, key = req(20, A.SET_MULTIPLE_DEPOTS, {flag = true})
check("MEMB-050 a farm manager can't", not ok and key == "uwm_error_notAdmin" and not M.allowMultipleDepots, key)
world({singleplayer = true})
ok, key = req(20, A.SET_MULTIPLE_DEPOTS, {flag = true})
check("MEMB-050 in singleplayer the player can", ok and M.allowMultipleDepots, key)

return done()
