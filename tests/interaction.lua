local function Event()
    local callbacks = {};
    return {Add = function(callback) callbacks[#callbacks + 1] = callback; end,
        Remove = function() end,
        Fire = function(...) for _, callback in ipairs(callbacks) do callback(...); end end};
end

local function Control()
    return setmetatable({CData = {}, values = {}, parent = {}, children={}, x=0,y=0,width=0,height=0,id=''}, {__index = function(control, name)
        if name == "GetChildren" then return function() return control.children; end; end
        if name == "GetID" then return function() return control.id; end; end
        if name == "IsVisible" then return function() return not control.values.SetHide; end; end
        if name == "GetScreenOffset" then return function() return control.x,control.y; end; end
        if name == "GetSizeX" then return function() return control.width; end; end
        if name == "GetSizeY" then return function() return control.height; end; end
        if name == "GetParent" then return function() return control.parent; end; end
        if name == "ChangeParent" then return function(_, parent)
            assert(parent);
            for i,c in ipairs(control.parent.children or {}) do if c==control then table.remove(control.parent.children,i);break;end end
            control.parent = parent;
            if parent.children then table.insert(parent.children,control);end
        end; end
        if name == "RegisterCallback" then return function(_, _, callback) control.click = callback; end; end
        if name == "RegisterCheckHandler" then return function(_, callback) control.check = callback; end; end
        return function(_, value, second) control.values[name] = value;
            if name == 'SetOffsetVal' then control.offset = {x=value,y=second}; end
        end;
    end});
end

local function Fixture(saved)
    local world = {turn = 10, active = true, busy = false, delayed = false, settings = {}, requests = {}, registry = saved or {}};
    world.overview = {visible = true, tabVisible = true, x = 1407, y = 111, width = 514, headerWidth = 131};
    Mouse = {eLClick = 1};
    PlayerOperations = {EXECUTE_SCRIPT = 1};
    UnitOperationTypes = {PARAM_X = "x", PARAM_Y = "y", SPY_COUNTERSPY = 39};
    UnitCommandTypes = {PROMOTE = 1}; UnitCommandResults = {PROMOTIONS = "promotions"};
    EspionageResultTypes = {SUCCESS_MUST_ESCAPE = 1, FAIL_MUST_ESCAPE = 2, CAPTURED = 3, KILLED = 4};
    GameInfo = {Units = {[7] = {Spy = true}, [8] = {Spy = false}}, UnitOperations = {}};
    local function Operation(index, name, category)
        local op = {Index = index, Hash = index, OperationType = name, CategoryInUI = category};
        GameInfo.UnitOperations[index], GameInfo.UnitOperations[name] = op, op;
    end
    Operation(45, "UNITOPERATION_SPY_SIPHON_FUNDS", "OFFENSIVESPY");
    Operation(46, "UNITOPERATION_SPY_STEAL_TECH_BOOST", "OFFENSIVESPY");
    Operation(47, "UNITOPERATION_SPY_GAIN_SOURCES", "OFFENSIVESPY");
    Operation(48, "UNITOPERATION_SPY_TRAVEL_TO_CITY", "OTHER");
    Operation(39, "UNITOPERATION_SPY_COUNTERSPY", "DEFENSIVESPY");
    local city = {owner = 1, id = 100};
    function city:GetOwner() return self.owner; end
    function city:GetID() return self.id; end
    function city:GetX() return 5; end
    function city:GetY() return 6; end
    local plot = {GetIndex = function() return 1000; end, GetX = function() return 5; end, GetY = function() return 6; end};
    world.city = city;
    Map = {GetPlotByIndex = function(id) if id == 1000 then return plot; end end,
        GetPlot = function(x) if x >= 0 then return plot; end end};
    Cities = {GetPlotPurchaseCity = function() return city; end};
    local function Spy(id)
        local unit = {id = id, name = "Spy" .. id, kind = 7, op = 45, ending = 14,
            ready = true, promotion = false, allowed = true, x = 5};
        function unit:GetID() return self.id; end
        function unit:GetOwner() return 0; end
        function unit:GetName() return self.name; end
        function unit:GetType() return self.kind; end
        function unit:GetSpyOperation() return self.op; end
        function unit:GetSpyOperationEndTurn() return self.ending; end
        function unit:GetX() return self.x; end
        function unit:GetY() return 6; end
        function unit:IsReadyToMove() return self.ready; end
        return unit;
    end
    world.a, world.b = Spy(1), Spy(2); world.selected = world.a;
    local units = {world.a, world.b};
    local player = {GetUnits = function() return {FindID = function(_, id) return units[id]; end,
        Members = function() return ipairs(units); end}; end,
        IsHuman = function() return true; end, IsTurnActive = function() return world.active; end,
        GetProperty = function(_, key) return key == 'SpyRepeat_UI_v1' and world.layout or key == 'SpyRepeat_Registry_v1' and world.registry or nil; end,
        SetProperty = function(_, key, value) if key == 'SpyRepeat_UI_v1' then world.layout = value; else world.registry = value; end end,
        GetDiplomacy = function() return {GetMission = function() return world.mission; end}; end};
    Players = {[0] = player}; ExposedMembers = {};
    LuaEvents = setmetatable({UnitPanel_PromoteUnit = function() world.promotionUI = world.selected; end},
        {__index = function(events, name) events[name] = Event(); return events[name]; end});
    Game = {GetLocalPlayer = function() return 0; end, GetCurrentGameTurn = function() return world.turn; end};
    Events = setmetatable({}, {__index = function(events, name) events[name] = Event(); return events[name]; end});
    GameEvents = {SpyRepeat_Set = Event(), SpyRepeat_Layout = Event()};
    Controls = {};
    for _, name in ipairs({'RowLayer','SpyAction','SpyToggle','SpyToggleIcon'}) do
        Controls[name] = Control();
        Controls[name].id=name;
        Controls[name].RegisterCallback = function(c, _, fn) c.click = fn; end;
    end
    Controls.SpyAction.width=44;Controls.SpyAction.height=53;
    Controls.SpyToggle.width=44;Controls.SpyToggle.height=53;
    Controls.SpyAction.children={Controls.SpyToggle};Controls.SpyToggle.parent=Controls.SpyAction;
    UIManager = {GetScreenSizeVal = function() return 1920, 1080; end};
    InstanceManager = {new = function()
        local manager = {rows = {}}; world.rowManager = manager;
        function manager:ResetInstances() self.rows = {}; end
        function manager:GetInstance()
            local row = {};
            for _, name in ipairs({'Root','Choice','Check','Label'}) do row[name] = Control(); end
            self.rows[#self.rows + 1] = row;
            return row;
        end
        return manager;
    end};
    local function Native(id, x, y, width, height, visible)
        local control = {CData={}, id=id, x=x, y=y, width=width, height=height, children={}, visible=visible or function()return true end};
        function control:GetID() return self.id; end
        function control:GetChildren() return self.children; end
        function control:IsVisible() return self.visible == nil or self.visible(); end
        function control:GetScreenOffset() return self.x, self.y; end
        function control:GetSizeX() return self.width; end
        function control:GetSizeY() return self.height; end
        function control:GetText() return self.text; end
        function control:GetParent() return rawget(self, 'parent'); end
        return setmetatable(control, {__index=function(_, method) error('foreign UI mutation: '..method); end});
    end
    local function overviewVisible() return world.overview.visible and world.overview.tabVisible; end
    local host=Native('host',1407,27,514,1050,function()return world.overview.visible end);
    local stack=Native('OperativeStack',1417,145,489,250,overviewVisible);
    local scroll=Native('OperativeScrollPanel',1417,140,489,800,overviewVisible);
    world.nativeRows={};
    for i, unit in ipairs(units) do
        local row=Native('Top',1417,145+(i-1)*125,489,117,overviewVisible);
        local name=Native('OperativeName',1429,row.y+10,60,24,overviewVisible);name.text=string.upper(unit.name);
        local rank=Native('OperativeRank',1830,row.y+9,64,24,overviewVisible);
        row.children={name,rank};world.nativeRows[i]=row;stack.children[i]=row;
    end
    world.popup={visible=false};world.chooser={visible=false};
    local popupVisible=function()return world.popup.visible end;
    local chooserVisible=function()return world.chooser.visible end;
    local frame=Native('frame',640,310,640,460,popupVisible);
    local title=Native('MissionTitle',800,320,200,24,popupVisible);title.parent=frame;
    local anchors={
        ['EspionageOverview']=host,['EspionageOverview/OperativeTabContainer']=stack,
        ['EspionageOverview/OperativeStack']=stack,['EspionageOverview/OperativeScrollPanel']=scroll,
        ['EspionagePopup']=frame,['EspionagePopup/MissionTitle']=title,
        ['EspionagePopup/AcceptButton']=Native('AcceptButton',750,730,230,32,popupVisible),
        ['EspionageChooser']=Native('chooser',0,0,300,1000,chooserVisible),
        ['EspionageChooser/MissionPanel']=Native('MissionPanel',0,133,300,800,chooserVisible),
        ['EspionageChooser/MissionScrollPanel']=Native('MissionScrollPanel',20,180,278,700,chooserVisible),
        ['EspionageChooser/MissionStack']=Native('MissionStack',20,180,278,250,chooserVisible),
        ['EspionageChooser/DestinationPanel']=Native('DestinationPanel',20,180,278,700,function()return world.chooser.cities or false end),
        ['EspionageChooser/DestinationChooserButtons']=Native('DestinationChooserButtons',0,900,300,90,function()return false end)
    };world.anchors=anchors;
    -- Strict read-only native unit panel, including the engine's stack-origin quirk.
    world.unitPanel={visible=true};
    local panel=Native('UnitPanel',0,0,1920,1080,function()return world.unitPanel.visible end);
    local actions=Native('ActionsStack',1400,920,133,53);actions.parent=panel;
    local standard=Native('StandardActionsStack',1658,867,90,53);standard.parent=actions;
    local more=Native('ExpandSecondaryActionGrid',1615,879,41,41);more.parent=actions;
    actions.children={standard,more};panel.children={actions};
    world.actionHome=Controls.SpyAction.parent;
    world.actionRight=1748;
    for i=1,2 do
        local button=Native('UnitActionButton',1658+(i-1)*46,867,44,53);button.parent=standard;
        button.click=function()world.nativeClicks=(world.nativeClicks or 0)+1 end;
        table.insert(standard.children,button);
    end
    world.nativeActions={standard.children[1],standard.children[2]};
    -- Native layout and a stable sibling sort are allowed; setters still throw.
    function standard:SortChildren(compare)
        world.actionSorts=(world.actionSorts or 0)+1;
        table.sort(self.children,function(a,b)return compare(a.CData,b.CData)end);
    end
    function standard:CalculateSize()
        local width=0;
        for _,c in ipairs(self.children) do if c:IsVisible() then width=width+c:GetSizeX()+2;end end
        self.width=math.max(0,width-2);self.x=world.actionRight-self.width;
        local cursor=self.x;
        for _,c in ipairs(self.children) do if c:IsVisible() then
            c.x,c.y=cursor,self.y;
            if c==Controls.SpyAction then Controls.SpyToggle.x,Controls.SpyToggle.y=c.x,c.y;end
            cursor=cursor+c:GetSizeX()+2;
        end end
        more.x=self.x-more.width-2;
    end
    function standard:ReprocessAnchoring()end
    function actions:CalculateSize()end
    function actions:ReprocessAnchoring()end
    anchors['UnitPanel']=panel;anchors['UnitPanel/ActionsStack']=actions;
    anchors['UnitPanel/StandardActionsStack']=standard;
    world.Native=Native;
    ContextPtr = {LookUpControl = function(_, path)
            if world.overview.missing then return nil; end
            return anchors[path:match('^/InGame/(.+)$')];
        end,
        SetHide = function() end, SetUpdate = function(_, callback) world.update = callback; end,
        SetInitHandler = function() end, SetShutdown = function(_, callback) world.shutdown=callback; end};
    Locale = {Lookup = function(key) return key; end, ToUpper = string.upper};
    UI = {GetHeadSelectedUnit = function() return world.selected; end,
        SelectUnit = function(unit) world.queuedSelection = unit; end,
        IsGameCoreBusy = function() return world.busy; end,
        RequestPlayerOperation = function(_, _, parameters)
            world.settings[#world.settings + 1] = parameters;
            if not world.delayed then GameEvents[parameters.OnStart].Fire(0, parameters); end
        end};
    UnitOperationResults = {PLOTS = 'plots'};
    UnitManager = {CanStartCommand = function(unit) return unit.promotion, {promotions = unit.promotion and {1} or {}}; end,
        CanStartOperation = function(unit) return unit.allowed, {plots={1000,1001}}; end,
        RequestOperation = function(unit, operation)
            world.requests[#world.requests + 1] = {id = unit.id, operation = operation};
            unit.op, unit.ending = operation, world.turn + 4;
        end};
    include = function(name) if name ~= 'InstanceManager' then assert(loadfile("mod/" .. name .. ".lua"))(); end end;
    assert(loadfile("mod/SpyRepeat_State.lua"))();
    assert(loadfile("mod/SpyRepeat.lua"))();
    world.click = function() ExposedMembers.SpyRepeatUI.Act(world.selected:GetID()); end;
    function world:tick(seconds) self.update(seconds or 0.5); end
    function world:enable() self.click(); self:tick(); end
    function world:idle() self.a.op = -1; end
    function world:ack() GameEvents.SpyRepeat_Set.Fire(0, self.settings[#self.settings]); end
    return world;
end

local w = Fixture(); w:enable();
assert(w.registry["1"].Enabled and not w.registry["2"]);
w:idle(); w:tick(); w:tick(); assert(#w.requests == 1);
w:idle(); w:tick(); assert(#w.requests == 1, "same-turn duplicate");
w.click(); w:tick(); assert(not w.registry["1"].Enabled);
w.turn = 11; w:tick(); assert(#w.requests == 1, "disabled spy resumed");
w.selected = w.b; Events.UnitSelectionChanged.Fire(); w:enable();
assert(w.registry["2"].Enabled and not w.registry["1"].Enabled, "selection leaked");
w.selected.kind = 8; Events.UnitSelectionChanged.Fire();
assert(#ExposedMembers.SpyRepeatUI.List() == 2, 'off-map saved records must remain manageable');

w = Fixture(); w:enable(); w.a.op = 46; w:tick(); w:tick();
assert(w.registry["1"].Operation == "UNITOPERATION_SPY_STEAL_TECH_BOOST");
w.a.op = 48; Events.UnitOperationStarted.Fire(0, 1, 48); w:tick(); w:tick();
assert(not w.registry["1"].Enabled and w.registry["1"].Reason == "CHANGED");
for _, reason in ipairs({"PROMOTION", "UNAVAILABLE", "ESCAPE", "TARGET_CHANGED", "OFF_MAP"}) do
    w = Fixture(); w:enable();
    if reason == "PROMOTION" then w.a.promotion = true;
    elseif reason == "UNAVAILABLE" then w:idle(); w.a.allowed = false;
    elseif reason == "ESCAPE" then w.a.ending = 0;
    elseif reason == "TARGET_CHANGED" then w.city.owner = 2;
    else w.a.x = -1; end
    w:tick(); w:tick();
    assert(not w.registry["1"].Enabled and #w.requests == 0, reason .. " did not pause");
end
w = Fixture(); w.a.op = 47; w:enable();
assert(not w.registry["1"], "Gain Sources was repeated");

-- The same spy must retain its per-turn reservation when a setting changes.
w = Fixture(); w:enable(); w:idle(); w:tick(); w:tick();
local reserved = w.registry["1"].LastRequestTurn;
w.a.op = 46; w:tick(); w:tick();
assert(w.registry["1"].LastRequestTurn == reserved, "manual task change erased same-turn guard");

-- A reservation may be acknowledged during another player's turn. It must
-- dispatch after our turn begins, instead of consuming the guard and going idle.
w = Fixture(); w:enable(); w:idle(); w.delayed = true; w:tick();
w.active = false; w.turn = 11; w:ack(); w:tick(20);
assert(#w.requests == 0);
w.active = true; w.delayed = false; w:tick(); w:tick();
assert(#w.requests == 1, "cross-turn acknowledgement stranded the spy");

w = Fixture(); w:enable(); w:idle(); w.delayed = true; w:tick();
w.active = false; w:ack(); w:tick();
w.turn = 11; w.active = true; w.delayed = false; w:tick(); w:tick();
assert(#w.requests == 1 and w.registry["1"].LastRequestTurn == 11, "delayed dispatch used the previous turn's guard");

-- Engine processing time must not count as a failed settings acknowledgement.
w = Fixture(); w:enable(); w:idle(); w.delayed = true; w:tick();
w.busy = true; w:tick(20); w:ack(); w.busy = false; w:tick();
assert(#w.requests == 1, "busy engine caused a false timeout");

-- A true timeout stops locally and the button must show the same state.
w = Fixture(); w:enable(); w:idle(); w.delayed = true; w:tick(); w:tick(9);
assert(not ExposedMembers.SpyRepeatUI.Inspect(1).enabled, "timed-out spy remained highlighted");
assert(ExposedMembers.SpyRepeatUI.Inspect(1).action == 'RETRY');
w.delayed = false; w.click(); w:tick();
assert(w.registry["1"].Enabled, "retry button turned off instead of resuming");

w = Fixture(); w:enable(); w:idle(); w:tick(); w:tick();
local saved = w.registry;
w = Fixture(saved); w:idle(); w:tick(); w:tick();
assert(#w.requests == 0, "UI reload lost same-turn reservation");
w.turn = 11; w:tick(); w:tick(); assert(#w.requests == 1);

w = Fixture(); w:enable(); w:idle(); w.delayed = true; w:tick();
w.mission = {Name = w.a.name, InitialResult = EspionageResultTypes.SUCCESS_MUST_ESCAPE};
Events.SpyMissionCompleted.Fire(0, 100); w:ack(); w:tick();
assert(#w.requests == 0 and not w.registry["1"].Enabled and w.registry["1"].Reason == "ESCAPE");
saved = w.registry; w = Fixture(saved); w:idle(); w:tick(); w:tick();
assert(#w.requests == 0 and w.registry["1"].Reason == "ESCAPE", "reload lost escape pause");

print("SpyRepeat interaction regression passed: selection, off, native tasks, manual change, hazards, turn guard, delayed acknowledgement, timeout recovery, saved state, pending escape");
