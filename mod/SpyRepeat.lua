include("SpyRepeat_Common");

local pending = {};
local status = {};
local clock = 0;
local elapsed = 0;
local serial = 0;
local urgentPauses = {};
local blocked = {};
local closing = {};
local intents = {};
local presentation;

local function Text(key, ...)
    return Locale.Lookup("LOC_SR_" .. key, ...);
end

local function Player()
    local id = Game.GetLocalPlayer();
    if id == nil or id < 0 then return nil; end
    return Players[id];
end

local function Registry()
    local player = Player();
    return player and player:GetProperty(SpyRepeat.Property) or {};
end

local function ActiveTurn()
    local player = Player();
    if player == nil or not player:IsTurnActive() or
        (UI.HasSentTurnComplete and UI.HasSentTurnComplete()) then return false; end
    -- Congress keeps the local turn active while native unit actions are locked.
    -- Wait through that phase instead of persisting UNAVAILABLE for a valid task.
    local congress = Game.GetWorldCongress and Game.GetWorldCongress();
    return not (congress and congress:IsInSession());
end

local function CurrentOperation(unit)
    local id = unit:GetSpyOperation();
    return id ~= nil and id ~= -1 and GameInfo.UnitOperations[id] or nil;
end

local function AwaitingEscape(unit)
    -- During route selection the native mission is still assigned, but its end
    -- turn is zero. SpyMissionCompleted only arrives after escape resolution.
    local operation = CurrentOperation(unit);
    return SpyRepeat.IsRepeatable(operation) and unit.GetSpyOperationEndTurn ~= nil and
        unit:GetSpyOperationEndTurn() == 0;
end

local function CityAtUnit(unit)
    local plot = Map.GetPlot(unit:GetX(), unit:GetY());
    return plot and Cities.GetPlotPurchaseCity(plot);
end

local function Snapshot(unit)
    local operation = CurrentOperation(unit);
    if not SpyRepeat.IsRepeatable(operation) then return nil; end
    local plot = Map.GetPlot(unit:GetX(), unit:GetY());
    local city = plot and Cities.GetPlotPurchaseCity(plot);
    if city == nil then return nil; end
    return {Operation = operation.OperationType, Plot = plot:GetIndex()};
end

local function Send(id, action, details, after)
    local key = tostring(id);
    if pending[key] ~= nil or not ActiveTurn() then return; end
    serial = serial + 1;
    local token = tostring(Game.GetCurrentGameTurn()) .. ":" .. tostring(clock) .. ":" .. tostring(serial);
    local parameters = {OnStart = "SpyRepeat_Set", UnitID = id, Action = action, Token = token};
    for k, value in pairs(details or {}) do parameters[k] = value; end
    pending[key] = {token = token, action = action, deadline = clock + 8, after = after};
    intents[key] = {action = action, details = details};
    UI.RequestPlayerOperation(Game.GetLocalPlayer(), PlayerOperations.EXECUTE_SCRIPT, parameters);
end

local function Pause(id, reason)
    Send(id, "pause", {Reason = reason});
end

local function Target(entry)
    local plot = Map.GetPlotByIndex(entry.Plot);
    local city = plot and Cities.GetPlotPurchaseCity(plot);
    if city == nil or city:GetOwner() ~= entry.CityOwner or city:GetID() ~= entry.CityID then return nil; end
    return plot, city;
end

local function HasPromotion(unit)
    local can, results = UnitManager.CanStartCommand(unit, UnitCommandTypes.PROMOTE, true, true);
    local promotions = results and results[UnitCommandResults.PROMOTIONS];
    return can and promotions ~= nil and #promotions > 0;
end

local function Stop(id)
    local key = tostring(id);
    blocked[key], closing[key] = true, true;
    intents[key] = {action = "off"};
    if pending[key] then pending[key].after = nil;
    elseif Registry()[key] then Send(id, "off");
    else blocked[key], closing[key], intents[key] = nil, nil, nil; status[key] = "OFF"; end
end

local function Enable(id)
    local key = tostring(id);
    local entry = Registry()[key];
    if not ActiveTurn() or pending[key] or closing[key] then return; end
    local unit = Player():GetUnits():FindID(id);
    if not SpyRepeat.IsSpy(unit) then return; end
    if AwaitingEscape(unit) then status[key] = "ESCAPE"; return; end
    local snapshot = Snapshot(unit);
    if snapshot == nil and entry and unit:GetName() == entry.Name and unit:GetType() == entry.UnitType then
        -- Resume the saved assignment only while idle in the original city.
        local _, city = Target(entry);
        local currentCity = CityAtUnit(unit);
        if CurrentOperation(unit) == nil and city and currentCity and
            currentCity:GetOwner() == city:GetOwner() and currentCity:GetID() == city:GetID() then
            snapshot = {Operation = entry.Operation, Plot = entry.Plot};
        end
    end
    if snapshot == nil then status[key] = "ASSIGN_FIRST"; return; end
    if HasPromotion(unit) then status[key] = "PROMOTION"; return; end
    Send(id, "enable", snapshot);
end

local function Parameters(plot)
    local parameters = {};
    parameters[UnitOperationTypes.PARAM_X] = plot:GetX();
    parameters[UnitOperationTypes.PARAM_Y] = plot:GetY();
    return parameters;
end

local function CanRepeat(unit, operation, plot)
    if not SpyRepeat.IsRepeatable(operation) then return false; end
    local city = Cities.GetPlotPurchaseCity(plot);
    if not city then return false; end
    local cityPlot = Map.GetPlot(city:GetX(), city:GetY());
    -- Native mission lookup queries the city, then lists legal district plots.
    -- Passing a district as the query origin can incorrectly reject that district.
    local can, results = UnitManager.CanStartOperation(unit, operation.Hash, cityPlot, false, true);
    if not can then return false; end
    local plots = results and results[UnitOperationResults.PLOTS];
    if plots and #plots > 0 then
        for _, index in ipairs(plots) do
            if index == plot:GetIndex() then return true; end
        end
        return false;
    end
    return operation.OperationType ~= "UNITOPERATION_SPY_COUNTERSPY" and
        cityPlot:GetIndex() == plot:GetIndex();
end

local function StartReserved(id)
    local key = tostring(id);
    if blocked[key] or closing[key] or urgentPauses[key] then return; end
    local entry = Registry()[tostring(id)];
    local unit = Player():GetUnits():FindID(id);
    if not ActiveTurn() or not entry or not entry.Enabled or not SpyRepeat.IsSpy(unit) then return; end
    if unit:GetName() ~= entry.Name or unit:GetType() ~= entry.UnitType then Pause(id, "OFF_MAP"); return; end
    -- Re-check after the save-state acknowledgement: the player may have intervened.
    if CurrentOperation(unit) ~= nil or not unit:IsReadyToMove() then return; end
    if HasPromotion(unit) then Pause(id, "PROMOTION"); return; end
    local plot = Target(entry);
    local currentCity = CityAtUnit(unit);
    if not plot or not currentCity or currentCity:GetOwner() ~= entry.CityOwner or
        currentCity:GetID() ~= entry.CityID then Pause(id, "TARGET_CHANGED"); return; end
    local operation = GameInfo.UnitOperations[entry.Operation];
    local parameters = Parameters(plot);
    if not CanRepeat(unit, operation, plot) then
        Pause(id, "UNAVAILABLE"); return;
    end
    if entry.LastRequestTurn ~= Game.GetCurrentGameTurn() then
        Send(id, "reserve", nil, function() StartReserved(id); end);
        return;
    end
    UnitManager.RequestOperation(unit, operation.Hash, parameters);
    status[tostring(id)] = "REQUESTED";
    print("[SpyRepeat] Requested " .. entry.Operation .. " for " .. tostring(id));
end

local function Process(id, entry)
    local key = tostring(id);
    if not entry.Enabled or pending[key] or blocked[key] or closing[key] then return; end
    local unit = Player():GetUnits():FindID(id);
    if not SpyRepeat.IsSpy(unit) or unit:GetName() ~= entry.Name or unit:GetType() ~= entry.UnitType then
        Pause(id, "OFF_MAP"); return;
    end
    if AwaitingEscape(unit) then Pause(id, "ESCAPE"); return; end
    if HasPromotion(unit) then Pause(id, "PROMOTION"); return; end
    local plot = Target(entry);
    local city = CityAtUnit(unit);
    if not plot or not city or city:GetOwner() ~= entry.CityOwner or city:GetID() ~= entry.CityID then
        Pause(id, "TARGET_CHANGED"); return;
    end
    local current = CurrentOperation(unit);
    if current ~= nil then
        if not SpyRepeat.IsRepeatable(current) then Pause(id, "CHANGED"); return; end
        local snapshot = Snapshot(unit);
        if snapshot and (snapshot.Operation ~= entry.Operation or snapshot.Plot ~= entry.Plot) then
            -- A manual assignment in the same city replaces the saved assignment.
            Send(id, "enable", snapshot);
        else status[key] = "RUNNING"; end
        return;
    end
    if not unit:IsReadyToMove() then status[key] = "WAITING"; return; end
    if entry.LastRequestTurn == Game.GetCurrentGameTurn() then return; end
    local operation = GameInfo.UnitOperations[entry.Operation];
    if not CanRepeat(unit, operation, plot) then
        Pause(id, "UNAVAILABLE"); return;
    end
    -- Persist the guard before dispatch, preventing duplicates even after a UI reload.
    Send(id, "reserve", nil, function() StartReserved(id); end);
end

-- GetMission is a UI-only API. Gameplay asks this read-only bridge for plain
-- strings so it can persist a hazardous result during another player's turn.
local function ReadMissionOutcome(owner, missionID)
    local player = Players[owner];
    if not player then return; end
    local mission = player:GetDiplomacy():GetMission(owner, missionID);
    if type(mission) ~= "table" then return; end
    local result = mission.InitialResult;
    local reason;
    if result == EspionageResultTypes.SUCCESS_MUST_ESCAPE or result == EspionageResultTypes.FAIL_MUST_ESCAPE then
        reason = "ESCAPE";
    elseif result == EspionageResultTypes.CAPTURED or result == EspionageResultTypes.KILLED or
        mission.EscapeResult == EspionageResultTypes.CAPTURED or mission.EscapeResult == EspionageResultTypes.KILLED then
        reason = "OFF_MAP";
    end
    return mission.Name, reason;
end
ExposedMembers.SpyRepeat_ReadMissionOutcome = ReadMissionOutcome;
ContextPtr:SetShutdown(function()
    if presentation then presentation.Shutdown(); end
    if ExposedMembers.SpyRepeat_ReadMissionOutcome == ReadMissionOutcome then
        ExposedMembers.SpyRepeat_ReadMissionOutcome = nil;
    end
end);

local function MissionCompleted(owner, missionID)
    if owner ~= Game.GetLocalPlayer() then return; end
    local name, reason = ReadMissionOutcome(owner, missionID);
    if reason then
        for key, entry in pairs(Registry()) do
            if entry.Name == name then
                -- Also prevents a pending reservation from dispatching after an escape event.
                if pending[key] then pending[key].after = nil; end
                status[key] = reason;
                -- Queue after any outstanding settings acknowledgement.
                urgentPauses[key] = reason;
            end
        end
    end
end

local function OperationStarted(owner, id, operationID)
    if owner ~= Game.GetLocalPlayer() then return; end
    local entry = Registry()[tostring(id)];
    local operation = GameInfo.UnitOperations[operationID];
    if entry and entry.Enabled and operation and
        string.find(operation.OperationType, "UNITOPERATION_SPY_TRAVEL", 1, true) then
        urgentPauses[tostring(id)] = "CHANGED";
        if pending[tostring(id)] then pending[tostring(id)].after = nil; end
    end
end

local function Refresh()
    if presentation then presentation.Refresh(); end
end

local function Update(delta)
    if presentation then presentation.Update(delta); end
    clock = clock + delta; elapsed = elapsed + delta;
    if elapsed < 0.5 then return; end
    local interval = elapsed;
    elapsed = 0;
    local ready = ActiveTurn() and not UI.IsGameCoreBusy();
    local registry = Registry();
    for key, request in pairs(pending) do
        if not ready then request.deadline = request.deadline + interval; end
        local entry = registry[key];
        if request.action == "reserve" and entry and not entry.Enabled then
            pending[key] = nil;
            status[key] = nil;
            if not closing[key] then blocked[key], intents[key] = nil, nil; end
        elseif (request.action == "remove" and entry == nil) or (entry and entry.Token == request.token) then
            -- Acknowledged reservations can arrive between turns. Keep the
            -- dispatch until the local player can act, then recheck its target.
            if not request.after or ready or urgentPauses[key] then
                pending[key] = nil;
                if request.action == "off" then closing[key] = nil; end
                if not closing[key] then blocked[key], intents[key] = nil, nil; end
                status[key] = nil;
                if request.after and not urgentPauses[key] then request.after(); end
            end
        elseif clock >= request.deadline then
            pending[key] = nil; status[key] = "SAVE_FAILED";
            -- No automatic retry loop on a rejected or missing gameplay operation.
            blocked[key] = true;
            closing[key] = nil;
            urgentPauses[key] = nil;
        end
    end
    if ready then
        for key in pairs(closing) do
            if not pending[key] then
                if Registry()[key] then Send(tonumber(key), "off");
                else closing[key], blocked[key], intents[key] = nil, nil, nil; end
            end
        end
        for key, reason in pairs(urgentPauses) do
            if not pending[key] then
                local entry = Registry()[key];
                if entry and entry.Enabled then Pause(tonumber(key), reason); end
                urgentPauses[key] = nil;
            end
        end
        for key, entry in pairs(Registry()) do
            if not urgentPauses[key] then Process(tonumber(key), entry); end
        end
    end
    Refresh();
end

local api = {};
api.Registry = Registry;
api.List = function()
    local ids, seen = {}, {};
    local player = Player();
    if player then
        for _, unit in player:GetUnits():Members() do
            if SpyRepeat.IsSpy(unit) then
                local id = unit:GetID(); ids[#ids + 1] = id; seen[tostring(id)] = true;
            end
        end
    end
    for key in pairs(Registry()) do
        if not seen[key] and tonumber(key) then ids[#ids + 1] = tonumber(key); end
    end
    table.sort(ids);
    return ids;
end;
api.GetLayout = function()
    local player = Player();
    return player and player:GetProperty("SpyRepeat_UI_v1") or 0;
end;
api.SetLayout = function(position)
    if Player() then
        UI.RequestPlayerOperation(Game.GetLocalPlayer(), PlayerOperations.EXECUTE_SCRIPT,
            {OnStart = "SpyRepeat_Layout", Position = position});
    end
end;
api.Inspect = function(id)
    local key = tostring(id);
    local entry = Registry()[key];
    local unit = Player() and Player():GetUnits():FindID(id);
    local present = SpyRepeat.IsSpy(unit) and unit:GetX() >= 0;
    local reason = closing[key] and "STOPPING" or
        (pending[key] and pending[key].action ~= "reserve") and "SAVING" or
        blocked[key] and "SAVE_FAILED" or
        urgentPauses[key] or (entry and not entry.Enabled and entry.Reason) or status[key] or
        (entry and entry.Enabled and "RUNNING" or "ASSIGN_FIRST");
    local enabled = entry ~= nil and entry.Enabled and not blocked[key] and not urgentPauses[key];
    local operation = present and CurrentOperation(unit);
    local snapshot = present and Snapshot(unit);
    local resumable = snapshot ~= nil;
    if present and not operation and entry and unit:GetName() == entry.Name and unit:GetType() == entry.UnitType then
        local _, target = Target(entry);
        local current = CityAtUnit(unit);
        resumable = target and current and target:GetOwner() == current:GetOwner() and target:GetID() == current:GetID();
    end
    local action = enabled and "DISABLE" or resumable and "ENABLE" or "ASSIGN_FIRST";
    if reason == "SAVE_FAILED" and intents[key] and intents[key].action == "off" then action = "RETRY_OFF";
    elseif reason == "SAVE_FAILED" then action = "RETRY";
    elseif not present then action = "OFF_MAP"; reason = "OFF_MAP";
    elseif AwaitingEscape(unit) then action = "ESCAPE"; reason = "ESCAPE";
    elseif HasPromotion(unit) then action = "PROMOTION"; reason = "PROMOTION";
    elseif not enabled and resumable then
        action = entry and "RESUME" or "ENABLE";
        if reason == "PROMOTION" or reason == "ESCAPE" then reason = "READY"; end
        if not entry and reason == "ASSIGN_FIRST" then reason = "READY"; end
    end
    if operation and not SpyRepeat.IsRepeatable(operation) and action == "ASSIGN_FIRST" then reason = "ASSIGN_FIRST"; end
    local actionable = action == "DISABLE" or action == "ENABLE" or action == "RESUME" or
        action == "RETRY" or action == "RETRY_OFF";
    local remaining = present and operation and unit.GetSpyOperationEndTurn and unit:GetSpyOperationEndTurn() or 0;
    remaining = remaining > 0 and math.max(0, remaining - Game.GetCurrentGameTurn()) or nil;
    local selected = UI.GetHeadSelectedUnit();
    local mission = snapshot and GameInfo.UnitOperations[snapshot.Operation] or entry and GameInfo.UnitOperations[entry.Operation];
    local plot = snapshot and Map.GetPlotByIndex(snapshot.Plot) or entry and Map.GetPlotByIndex(entry.Plot);
    local city = plot and Cities.GetPlotPurchaseCity(plot);
    local targetName = city and city.GetName and Locale.Lookup(city:GetName()) or Text("NO_MISSION");
    if plot and plot.GetDistrictType then
        local district = GameInfo.Districts[plot:GetDistrictType()];
        if district then targetName = targetName .. " · " .. Locale.Lookup(district.Name); end
    end
    return {id = id, name = Locale.Lookup(unit and unit:GetName() or entry and entry.Name or Text("AWAY")),
        enabled = enabled == true, reason = reason, action = action,
        canAct = actionable and ActiveTurn() and not UI.IsGameCoreBusy() and not closing[key] and
            (not pending[key] or pending[key].action == "reserve"),
        mission = mission and Locale.Lookup(mission.Description or mission.OperationType) or Text("NO_MISSION"),
        target = targetName, status = Text(reason), actionText = Text(actionable and action or "PANEL_" .. action), remaining = remaining,
        selected = selected ~= nil and selected:GetOwner() == Game.GetLocalPlayer() and selected:GetID() == id};
end;
api.Act = function(id)
    local model = api.Inspect(id);
    if not model.canAct then return; end
    if model.action == "DISABLE" or model.action == "RETRY_OFF" then Stop(id);
    elseif model.action == "ENABLE" or model.action == "RESUME" or model.action == "RETRY" then Enable(id);
    end
    Refresh();
end;
ExposedMembers.SpyRepeatUI = api;
include("SpyRepeat_Presentation");
presentation = SpyRepeat_CreatePresentation(api);
Events.UnitSelectionChanged.Add(Refresh);
Events.SpyMissionCompleted.Add(MissionCompleted);
Events.UnitOperationStarted.Add(OperationStarted);
local function StartUpdates()
    ContextPtr:SetHide(false);
    ContextPtr:SetUpdate(Update);
    Refresh();
end
Events.LoadScreenClose.Add(StartUpdates);
ContextPtr:SetInitHandler(StartUpdates);
StartUpdates();
print("[SpyRepeat] UI loaded (1.0.0 overview and unit controls; registry v1 preserved)");
