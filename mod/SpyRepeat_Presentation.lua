-- Own controls; native scripts and callbacks stay untouched. The unit shortcut
-- joins the native action stack, whose layout engine reserves its space.
include("InstanceManager");
local function Lookup(path) return ContextPtr:LookUpControl("/InGame/" .. path); end
local function Child(parent, id)
    for _, control in ipairs(parent:GetChildren()) do if control:GetID() == id then return control; end end
end
local function Visible(control, popupRoot)
    if control == nil then return false; end
    -- IsVisible only reports this control. Diplomacy hides PartialScreens,
    -- leaving its child overview locally visible; our separate add-in must
    -- respect the entire native parent chain, including other bulk-hide views.
    while control do
        if not control:IsVisible() then return false; end
        -- QueuePopup renders this context outside its normally hidden parent.
        if popupRoot and control.CData == popupRoot.CData then return true; end
        control = control:GetParent();
    end
    return true;
end
local function Rect(control)
    local x, y = control:GetScreenOffset();
    return {x = x, y = y, w = control:GetSizeX(), h = control:GetSizeY()};
end
local function Fits(x, y, w, h)
    local sw, sh = UIManager:GetScreenSizeVal();
    return x >= 0 and y >= 0 and x + w <= sw and y + h <= sh;
end
local function RowX(native, root, y)
    local intervals = {};
    for _, child in ipairs(native:GetChildren()) do
        if Visible(child) then
            local r = Rect(child);
            if r.w > 0 and r.h > 0 and r.y < y + 26 and r.y + r.h > y then
                intervals[#intervals + 1] = {left=r.x-8, right=r.x+r.w+8};
            end
        end
    end
    table.sort(intervals, function(a,b) return a.left < b.left; end);
    local cursor, candidate = root.x + 10, nil;
    for _, interval in ipairs(intervals) do
        if interval.left - cursor >= 100 then candidate = interval.left - 100; end
        cursor = math.max(cursor, interval.right);
    end
    if root.x + root.w - 10 - cursor >= 100 then candidate = root.x + root.w - 110; end
    return candidate;
end

function SpyRepeat_CreatePresentation(api)
    local result = {};
    local manager = InstanceManager:new("SRInlineRow", "Root", Controls.RowLayer);
    local rows, owner, elapsed = {}, nil, 0;
    local selectedAction;
    local actionHome = Controls.SpyAction:GetParent();
    local actionParent = actionHome;
    local actionShown = false;
    local function Text(key, ...) return Locale.Lookup("LOC_SR_" .. key, ...); end
    local function SameControl(a, b)
        return a == b or (a and b and a.CData and a.CData == b.CData);
    end
    local function LayoutActions(parent)
        if not SameControl(parent, actionHome) then
            parent:CalculateSize(); parent:ReprocessAnchoring();
            local actions = parent:GetParent();
            actions:CalculateSize(); actions:ReprocessAnchoring();
        end
    end
    local function ActionParent(parent)
        if not SameControl(actionParent, parent) then
            local previous = actionParent;
            Controls.SpyAction:SetOffsetVal(0, 0);
            Controls.SpyAction:ChangeParent(parent);
            actionParent = parent;
            LayoutActions(previous); LayoutActions(parent);
        end
    end
    local function PlaceActionFirst(parent)
        local children = parent:GetChildren();
        if SameControl(children[1], Controls.SpyAction) then return; end
        -- The bar is right aligned: existing actions keep their right-hand
        -- slots, and our new action extends the main group to the left of them.
        -- Snapshot every sibling, including pooled hidden buttons, so sorting
        -- moves only our control and preserves all other relative ordering.
        local order = {};
        for i, child in ipairs(children) do
            local rank = SameControl(child, Controls.SpyAction) and 0 or i;
            order[tostring(child)] = rank;
            order[tostring(child.CData)] = rank;
        end
        parent:SortChildren(function(a, b)
            local left, right = order[tostring(a)], order[tostring(b)];
            assert(left ~= nil and right ~= nil, "SpyRepeat: unknown action sort handle");
            return left < right;
        end);
        LayoutActions(parent);
    end
    local function HideUnitAction()
        selectedAction = nil;
        -- A UI replacement can tear down the host. A dead shortcut must not
        -- interrupt the background automation or the other entry points.
        pcall(function() Controls.SpyAction:SetHide(true); end); actionShown = false;
        pcall(ActionParent, actionHome);
    end
    local function UnitActionHost()
        local unit = UI.GetHeadSelectedUnit();
        local host = Lookup("UnitPanel");
        local actions = Lookup("UnitPanel/ActionsStack");
        local standard = Lookup("UnitPanel/StandardActionsStack");
        if not SpyRepeat.IsSpy(unit) or unit:GetOwner() ~= Game.GetLocalPlayer() or
            not Visible(host) or not Visible(actions) or not Visible(standard) then return; end
        if standard:GetParent().CData ~= actions.CData then return; end
        if Visible(Lookup("EspionageOverview")) or Visible(Lookup("EspionageChooser")) or
            Visible(Lookup("EspionagePopup"), Lookup("EspionagePopup")) then return; end
        local dropdown = Lookup("UnitPanel/UnitListPopup");
        if Visible(dropdown) and dropdown:IsOpen() then return; end
        for _, child in ipairs(standard:GetChildren()) do
            -- Never delete an unfamiliar or older add-in's control to claim its slot.
            if child:GetID() == "SpyAction" and child.CData ~= Controls.SpyAction.CData then return; end
        end
        return {id=unit:GetID(), player=unit:GetOwner(), name=unit:GetName(), kind=unit:GetType(),
            native=standard.CData, parent=standard};
    end
    local function ActionFits(parent)
        local r = Rect(Controls.SpyToggle);
        if not Fits(r.x, r.y, r.w, r.h) then return; end
        for _, child in ipairs(parent:GetChildren()) do
            if child.CData ~= Controls.SpyAction.CData and Visible(child) then
                local b = Rect(child);
                if b.w > 0 and b.h > 0 and b.x < r.x+r.w and b.x+b.w > r.x and
                    b.y < r.y+r.h and b.y+b.h > r.y then return; end
            end
        end
        return r;
    end
    local function RenderUnitAction()
        selectedAction = nil;
        local ok, anchor = pcall(UnitActionHost);
        if not ok or not anchor then HideUnitAction(); return; end
        local success = pcall(function()
            ActionParent(anchor.parent);
            PlaceActionFirst(anchor.parent);
            if not actionShown then
                Controls.SpyAction:SetHide(false); actionShown = true; LayoutActions(anchor.parent);
            end
            local bounds = ActionFits(anchor.parent);
            if not bounds then HideUnitAction(); return; end
            anchor.x, anchor.y = bounds.x, bounds.y;
            local view = api.Inspect(anchor.id);
            Controls.SpyToggleIcon:SetIcon("ICON_UNITOPERATION_AUTO_EXPLORE");
            Controls.SpyToggleIcon:SetColorByName(view.enabled and "OperationChance_Yellow" or "White");
            Controls.SpyToggle:SetSelected(view.enabled);
            Controls.SpyToggle:SetDisabled(not view.canAct);
            Controls.SpyToggle:SetToolTipString(Text("TITLE") .. " · " .. view.actionText ..
                "[NEWLINE]" .. view.name .. " · " .. view.status .. "[NEWLINE]" .. view.mission .. " · " .. view.target ..
                "[NEWLINE][NEWLINE]" .. Text(view.reason == "ESCAPE" and "ESCAPE_HELP" or "DETAIL_HELP"));
            selectedAction = anchor;
        end);
        if not success then HideUnitAction(); end
    end
    Controls.SpyToggle:RegisterCallback(Mouse.eLClick, function()
        local shown = selectedAction;
        local ok, current = pcall(UnitActionHost);
        local fits, bounds = pcall(ActionFits, ok and current and current.parent);
        -- Selection/layout can change between polling and input delivery.
        if ok and fits and bounds and shown and current and current.id == shown.id and current.player == shown.player and
            current.name == shown.name and current.kind == shown.kind and current.native == shown.native and
            bounds.x == shown.x and bounds.y == shown.y then api.Act(current.id); end
        result.Refresh();
    end);
    -- Native rows expose no unit ID. Match only unique full roster labels,
    -- never order or substrings. Ambiguous rows fail closed; recheck on click.
    local function Identities()
        local identities = {};
        local player = Players[Game.GetLocalPlayer()];
        if not player then return identities; end
        for _, unit in player:GetUnits():Members() do
            if SpyRepeat.IsSpy(unit) then
                local label = Locale.ToUpper(unit:GetName());
                if identities[label] ~= nil then identities[label] = false;
                else identities[label] = unit:GetID(); end
            end
        end
        return identities;
    end
    local function OverviewRows()
        local tab = Lookup("EspionageOverview/OperativeTabContainer");
        local stack = Lookup("EspionageOverview/OperativeStack");
        local scroll = Lookup("EspionageOverview/OperativeScrollPanel");
        if not Visible(Lookup("EspionageOverview")) or not Visible(tab) or
            not Visible(stack) or not Visible(scroll) then return {}; end
        local viewport = Rect(scroll);
        local identities, counts, found = Identities(), {}, {};
        for _, native in ipairs(stack:GetChildren()) do
            if Visible(native) then
                local name, rank = Child(native, "OperativeName"), Child(native, "OperativeRank");
                if Visible(name) and Visible(rank) then
                    local label = name:GetText(); counts[label] = (counts[label] or 0) + 1;
                    local root = Rect(native);
                    local y = root.y + 6; local x = RowX(native, root, y);
                    if identities[label] and x and y >= viewport.y and
                        y + 26 <= viewport.y + viewport.h and x >= viewport.x and
                        x + 100 <= viewport.x + viewport.w and Fits(x, y, 100, 26) then
                        found[#found + 1] = {native = native, label = label, id = identities[label], x = x, y = y};
                    end
                end
            end
        end
        local unique = {};
        for _, item in ipairs(found) do if counts[item.label] == 1 then unique[#unique + 1] = item; end end
        return unique;
    end
    local function Act(row)
        local ok, current = pcall(OverviewRows);
        if not ok then return; end
        for _, item in ipairs(current) do
            if item.native.CData == row.native.CData and item.id == row.id and item.label == row.label then
                api.Act(item.id); result.Refresh(); return;
            end
        end
    end
    local function RenderRows()
        for _, row in pairs(rows) do row.controls.Root:SetHide(true); end
        local ok, current = pcall(OverviewRows);
        if not ok then return; end
        for _, item in ipairs(current) do
            local key = item.native.CData; local row = rows[key];
            if not row then
                row = {controls = manager:GetInstance()}; rows[key] = row;
                row.controls.Choice:RegisterCallback(Mouse.eLClick, function() Act(row); end);
                row.controls.Check:RegisterCheckHandler(function() Act(row); end);
            end
            row.native, row.id, row.label = item.native, item.id, item.label;
            local view = api.Inspect(item.id); local label = Text("ROW_REPEAT");
            if view.reason == "PROMOTION" then label = Text("ROW_PROMOTION");
            elseif view.reason == "ESCAPE" then label = Text("ROW_ESCAPE");
            elseif view.reason == "SAVE_FAILED" then label = Text("RETRY"); end
            row.controls.Root:SetOffsetVal(item.x, item.y);
            row.controls.Label:SetText(label); row.controls.Check:SetCheck(view.enabled);
            row.controls.Check:SetDisabled(not view.canAct); row.controls.Choice:SetDisabled(not view.canAct);
            local hint = view.name .. " · " .. view.status .. "[NEWLINE]" .. view.mission .. " · " .. view.target ..
                "[NEWLINE]" .. view.actionText .. "[NEWLINE]" .. Text("DETAIL_HELP");
            row.controls.Choice:SetToolTipString(hint); row.controls.Check:SetToolTipString(hint);
            row.controls.Root:SetHide(false);
        end
    end
    result.Refresh = function()
        local player = Game.GetLocalPlayer();
        if owner ~= player then owner = player; manager:ResetInstances(); rows = {}; end
        RenderRows(); RenderUnitAction();
    end;
    result.Update = function(delta)
        elapsed = elapsed + delta;
        if elapsed >= 0.1 then elapsed = 0; result.Refresh(); end
    end;
    result.Shutdown = function()
        HideUnitAction();
        manager:ResetInstances(); rows = {};
        if ExposedMembers.SpyRepeatUI == api then ExposedMembers.SpyRepeatUI = nil; end
    end;
    return result;
end
