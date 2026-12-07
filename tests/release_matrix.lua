-- Uses the interaction fixture and executes the installed production modules.
-- Exercise player intervention while a reserve acknowledgement is in flight.
for _, change in ipairs({'promotion', 'target', 'identity', 'unavailable', 'manual'}) do
    local w = Fixture(); w:enable(); w:idle(); w.delayed = true; w:tick();
    if change == 'promotion' then w.a.promotion = true;
    elseif change == 'target' then w.city.id = 101;
    elseif change == 'identity' then w.a.name = 'Replacement';
    elseif change == 'unavailable' then w.a.allowed = false;
    else w.a.op = 46; end
    w:ack(); w.delayed = false; w:tick(); w:tick();
    assert(#w.requests == 0, 'reserved dispatch ignored intervening ' .. change);
    if change == 'manual' then
        assert(w.a.op == 46 and w.registry['1'].Operation == 'UNITOPERATION_SPY_STEAL_TECH_BOOST');
    else
        assert(not w.registry['1'].Enabled, change .. ' did not persist its pause');
    end
end

-- Independent agents can finish in the same turn without sharing the guard.
local w = Fixture(); w:enable(); w.selected = w.b; w:enable();
w.a.op, w.b.op = -1, -1; w:tick(); w:tick();
assert(#w.requests == 2 and w.registry['1'].LastRequestTurn == 10 and w.registry['2'].LastRequestTurn == 10);
w.selected = w.a; w.click(); w:tick();
w.turn = 11; w.a.op, w.b.op = -1, -1; w:tick(); w:tick();
assert(#w.requests == 3 and w.requests[3].id == 2, 'one spy stopping affected the other');

-- Counterspy repeats keep the selected district, including a same-city change.
w = Fixture();
local op = {Index = 39, Hash = 39, OperationType = 'UNITOPERATION_SPY_COUNTERSPY'};
GameInfo.UnitOperations[39], GameInfo.UnitOperations[op.OperationType] = op, op;
local districts = {
    [1000] = {GetIndex=function() return 1000; end, GetX=function() return 5; end, GetY=function() return 6; end},
    [1001] = {GetIndex=function() return 1001; end, GetX=function() return 7; end, GetY=function() return 6; end}
};
Map.GetPlotByIndex = function(id) return districts[id]; end;
Map.GetPlot = function(x) return districts[x == 5 and 1000 or 1001]; end;
UnitManager.CanStartOperation = function(unit, operation, queryPlot, _, listTargets)
    -- Match the native chooser contract: query at the city center, not district.
    assert(queryPlot:GetIndex() == 1000 and listTargets == true, 'district legality was not queried through its city');
    return unit.allowed, {[UnitOperationResults.PLOTS]={1000,1001}};
end;
local request = UnitManager.RequestOperation;
UnitManager.RequestOperation = function(unit, operation, parameters)
    request(unit, operation); w.requests[#w.requests].parameters = parameters;
end;
w.a.op = 39; w:enable(); w:idle(); w:tick(); w:tick();
assert(w.requests[1].operation == 39 and w.requests[1].parameters.x == 5 and w.requests[1].parameters.y == 6);
w.a.x = 7; w.a.op = 39; w:tick(); w:tick();
assert(w.registry['1'].Plot == 1001 and w.registry['1'].LastRequestTurn == 10);
w.turn = 11; w:idle(); w:tick(); w:tick();
assert(#w.requests == 2 and w.requests[2].parameters.x == 7, 'counterspy used the previous district');
w.click(); w:tick(); assert(w.a.op == 39 and not w.registry['1'].Enabled, 'stop cancelled current counterspy');

-- A temporary target failure requires explicit resumption even after recovery.
w = Fixture(); w:enable(); w:idle(); w.a.allowed = false; w:tick(); w:tick();
w.a.allowed = true; w.turn = 11; w:tick(); w:tick();
assert(#w.requests == 0 and not w.registry['1'].Enabled, 'recovered target resumed on its own');
ExposedMembers.SpyRepeatUI.Act(1); w:tick(); w:tick();
assert(#w.requests == 1 and w.registry['1'].Enabled, 'explicit recovery failed');

-- Native global action locks are temporary, not invalid mission targets.
for _, lock in ipairs({'congress', 'turn_complete'}) do
    w = Fixture(); w:enable(); w:idle();
    Game.GetWorldCongress = function() return {IsInSession=function() return w.congress; end}; end;
    UI.HasSentTurnComplete = function() return w.turnComplete; end;
    w.congress, w.turnComplete = lock == 'congress', lock == 'turn_complete';
    w.a.allowed = false; w:tick(20); w:tick();
    assert(w.registry['1'].Enabled and #w.requests == 0, lock .. ' caused a false permanent pause');
    assert(not ExposedMembers.SpyRepeatUI.Inspect(1).canAct, lock .. ' exposed an unusable action');
    w.congress, w.turnComplete, w.a.allowed = false, false, true;
    w:tick(); w:tick();
    assert(w.registry['1'].Enabled and #w.requests == 1, lock .. ' did not resume when native actions unlocked');

    w = Fixture(); w:enable(); w:idle(); w.delayed = true; w:tick();
    Game.GetWorldCongress = function() return {IsInSession=function() return w.congress; end}; end;
    UI.HasSentTurnComplete = function() return w.turnComplete; end;
    w.congress, w.turnComplete = lock == 'congress', lock == 'turn_complete';
    w.a.allowed = false; w:ack(); w:tick(20);
    assert(w.registry['1'].Enabled and #w.requests == 0, lock .. ' consumed a reserved dispatch');
    w.congress, w.turnComplete, w.a.allowed, w.delayed = false, false, true, false;
    w.turn = 11; w:tick(); w:tick();
    assert(#w.requests == 1 and w.registry['1'].LastRequestTurn == 11, lock .. ' lost the acknowledged reservation');
end

print('SpyRepeat release matrix passed: reserve races, independent spies, district, recovery, congress and turn handoff');

-- City-wide missions may return an empty plot list; district missions may not.
w = Fixture(); w:enable(); w:idle();
UnitManager.CanStartOperation = function() return true, {[UnitOperationResults.PLOTS]={}}; end;
w:tick(); w:tick(); assert(#w.requests == 1, 'city mission with empty native target list did not repeat');
w = Fixture();
GameInfo.UnitOperations[39], GameInfo.UnitOperations[op.OperationType] = op, op;
w.a.op = 39; w:enable(); w:idle();
UnitManager.CanStartOperation = function() return true, {[UnitOperationResults.PLOTS]={}}; end;
w:tick(); w:tick(); assert(#w.requests == 0 and not w.registry['1'].Enabled, 'counterspy invented an unlisted district');
