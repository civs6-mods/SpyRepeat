include("SpyRepeat_Common");

local function OnSet(playerID, parameters)
    local player = Players[playerID];
    if player == nil or not player:IsHuman() or type(parameters.UnitID) ~= "number" then return; end
    local key = tostring(parameters.UnitID);
    local stored = player:GetProperty(SpyRepeat.Property) or {};
    local registry = {};
    for id, entry in pairs(stored) do registry[id] = entry; end
    local old = registry[key];

    if parameters.Action == "remove" then
        registry[key] = nil;
    elseif parameters.Action == "pause" or parameters.Action == "off" or parameters.Action == "reserve" then
        if old == nil then return; end
        local entry = {};
        for k, value in pairs(old) do entry[k] = value; end
        if parameters.Action == "reserve" then
            if not old.Enabled then return; end
            entry.LastRequestTurn = Game.GetCurrentGameTurn();
        else
            entry.Enabled = false;
            entry.Reason = parameters.Action == "off" and "OFF" or parameters.Reason;
        end
        entry.Token = parameters.Token;
        registry[key] = entry;
    elseif parameters.Action == "enable" then
        local unit = player:GetUnits():FindID(parameters.UnitID);
        local operation = GameInfo.UnitOperations[parameters.Operation];
        local plot = Map.GetPlotByIndex(parameters.Plot or -1);
        local city = plot and Cities.GetPlotPurchaseCity(plot);
        if not SpyRepeat.IsSpy(unit) or not SpyRepeat.IsRepeatable(operation) or city == nil then return; end
        local currentPlot = Map.GetPlot(unit:GetX(), unit:GetY());
        local currentCity = currentPlot and Cities.GetPlotPurchaseCity(currentPlot);
        if currentCity == nil or currentCity:GetOwner() ~= city:GetOwner() or
            currentCity:GetID() ~= city:GetID() then return; end
        registry[key] = {
            Enabled = true, Reason = "RUNNING", Operation = operation.OperationType,
            Plot = plot:GetIndex(), CityOwner = city:GetOwner(), CityID = city:GetID(),
            Name = unit:GetName(), UnitType = unit:GetType(), Token = parameters.Token,
            LastRequestTurn = old and old.Name == unit:GetName() and old.UnitType == unit:GetType() and
                old.LastRequestTurn or nil
        };
    else return; end
    player:SetProperty(SpyRepeat.Property, registry);
end

GameEvents.SpyRepeat_Set.Add(OnSet);

-- Separate presentation preference: never rewrite the v1 mission registry.
GameEvents.SpyRepeat_Layout.Add(function(playerID, parameters)
    local player = Players[playerID];
    local position = parameters and parameters.Position;
    if player and player:IsHuman() and type(position) == "number" and position == position and
        position >= 0 and position < 6 and position == math.floor(position) then
        player:SetProperty("SpyRepeat_UI_v1", position);
    end
end);

-- Persist hazardous outcomes in gameplay immediately, including outside the
-- local player's active turn. Reloading must not discard an escape pause.
local function OnMissionCompleted(playerID, missionID)
    local player = Players[playerID];
    if player == nil then return; end
    local stored = player:GetProperty(SpyRepeat.Property);
    if stored == nil then return; end
    local read = ExposedMembers.SpyRepeat_ReadMissionOutcome;
    if type(read) ~= "function" then return; end
    local ok, name, reason = pcall(read, playerID, missionID);
    if not ok or type(name) ~= "string" or
        (reason ~= "ESCAPE" and reason ~= "OFF_MAP") then return; end
    local registry = {};
    for key, old in pairs(stored) do
        local entry = {};
        for k, value in pairs(old) do entry[k] = value; end
        if entry.Enabled and entry.Name == name then
            entry.Enabled = false;
            entry.Reason = reason;
        end
        registry[key] = entry;
    end
    player:SetProperty(SpyRepeat.Property, registry);
end

Events.SpyMissionCompleted.Add(OnMissionCompleted);
print("[SpyRepeat] Save-state handler loaded");
