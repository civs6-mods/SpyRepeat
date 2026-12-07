local function Ready()
    local w=Fixture();w.overview.visible=false;w:tick();return w;
end
local function Click() Controls.SpyToggle.click(); end
local function Shown() return not Controls.SpyAction.values.SetHide; end
local w=Ready();
local standard=w.anchors['UnitPanel/StandardActionsStack'];
assert(Shown() and Controls.SpyAction:GetParent()==standard and standard.children[1]==Controls.SpyAction,
    'right-aligned order must be plus, shortcut, existing actions');
assert(Controls.SpyToggle.x==1612 and Controls.SpyToggle.y==867);
assert(standard.children[2]==w.nativeActions[1] and standard.children[3]==w.nativeActions[2]);
assert(w.nativeActions[1].x==1658 and w.nativeActions[2].x==1704,'native right-hand slots changed');
local sorts=w.actionSorts;w:tick();w:tick();assert(w.actionSorts==sorts,'unchanged bar was sorted again');
assert(Controls.SpyToggleIcon.values.SetIcon=='ICON_UNITOPERATION_AUTO_EXPLORE');
Click();w:tick();
assert(w.registry['1'].Enabled and not w.registry['2'] and w.a.ending==14 and #w.requests==0);
assert(Controls.SpyToggleIcon.values.SetColorByName=='OperationChance_Yellow');
w.overview.visible=true;w:tick();assert(not Shown() and w.rowManager.rows[1].Check.values.SetCheck);
w.overview.visible=false;w:tick();Click();w:tick();
assert(not w.registry['1'].Enabled and w.a.op==45 and w.a.ending==14 and #w.requests==0);
assert(Controls.SpyToggleIcon.values.SetColorByName=='White');

-- A click delivered between selection change and polling cannot affect either spy.
w=Ready();w.selected=w.b;Click();assert(not next(w.registry));
Click();w:tick();assert(w.registry['2'].Enabled and not w.registry['1']);
w.selected=w.a;Events.UnitSelectionChanged.Fire();
assert(Shown() and not Controls.SpyToggle.values.SetSelected);
for _,change in ipairs({'none','nonspy','foreign','renamed'}) do
    w=Ready();
    if change=='none' then w.selected=nil;
    elseif change=='nonspy' then w.a.kind=8;
    elseif change=='foreign' then w.a.GetOwner=function()return 1 end;
    else w.a.name='Replacement spy';end
    Click();assert(not next(w.registry),change..' stale click changed a setting');
    if change~='renamed' then assert(not Shown(),change..' exposed the shortcut');end
end

-- Hidden ancestors and other native screens reject stale input immediately.
for _,screen in ipairs({'ancestor','overview','chooser','briefing'}) do
    w=Ready();
    if screen=='ancestor' then w.anchors['UnitPanel'].parent={IsVisible=function()return false end};
    elseif screen=='overview' then w.overview.visible=true;
    elseif screen=='chooser' then w.chooser.visible=true;
    else w.popup.visible=true;end
    Click();assert(not Shown() and not next(w.registry),screen..' allowed a hidden click');
end
w=Ready();w.unitPanel.visible=false;w:tick();assert(not Shown());
w.unitPanel.visible=true;w:tick();assert(Shown());

-- Native layout keeps the shortcut in the main group when '+' expands.
w=Ready();local extra=w.anchors['UnitPanel/ActionsStack'].children[2];
extra.width=176;w.anchors['UnitPanel/StandardActionsStack']:CalculateSize();w:tick();
assert(Shown() and Controls.SpyToggle.x==1612 and extra.x+extra.width<Controls.SpyToggle.x);
w.actionRight=2100;w.anchors['UnitPanel/StandardActionsStack']:CalculateSize();Click();
assert(not Shown() and not next(w.registry),'off-screen shortcut');
w=Ready();w.anchors['UnitPanel/StandardActionsStack']=nil;w:tick();assert(not Shown());
-- An additional mod's main action retains its instance, order and callback.
w=Ready();standard=w.anchors['UnitPanel/StandardActionsStack'];
local other=w.Native('OtherModButton',0,867,80,53);other.parent=standard;
local clicked=0;local callback=function()clicked=clicked+1 end;other.click=callback;
table.insert(standard.children,other);standard:CalculateSize();
Click();assert(not next(w.registry),'click on an outdated position changed repeat');
assert(Shown() and standard.children[1]==Controls.SpyAction and standard.children[4]==other);
assert(other.click==callback and standard.children[2]==w.nativeActions[1] and standard.children[3]==w.nativeActions[2]);
assert(Controls.SpyToggle.x+44<w.nativeActions[1].x,'native stack failed to reserve space');
other.click();w.nativeActions[1].click();assert(clicked==1 and w.nativeClicks==1);
w.selected.kind=8;w:tick();
assert(not Shown() and Controls.SpyAction:GetParent()==w.actionHome and #standard.children==3);
assert(standard.children[3]==other and other.click==callback and standard.width==172,'detaching damaged native layout');
-- Rebuilds may put pooled or third-party controls first. Move only our entry;
-- keep hidden siblings and the new mod's chosen order relative to native ones.
w=Ready();standard=w.anchors['UnitPanel/StandardActionsStack'];
local pooled=w.Native('HiddenPooledAction',0,0,44,53,function()return false end);pooled.parent=standard;
other=w.Native('OtherModFirst',0,867,44,53);other.parent=standard;other.click=callback;
table.insert(standard.children,1,pooled);table.insert(standard.children,2,other);
standard:CalculateSize();w:tick();
assert(Shown() and standard.children[1]==Controls.SpyAction and standard.children[2]==pooled and
    standard.children[3]==other and standard.children[4]==w.nativeActions[1] and standard.children[5]==w.nativeActions[2]);
assert(other.click==callback and not pooled:IsVisible());
w.selected.kind=8;w:tick();
assert(standard.children[1]==pooled and standard.children[2]==other and standard.children[3]==w.nativeActions[1]);
-- An unfamiliar owner of the same ID is preserved, never deleted or replaced.
w=Ready();standard=w.anchors['UnitPanel/StandardActionsStack'];
other=w.Native('SpyAction',0,867,44,53);other.parent=standard;
table.insert(standard.children,other);w:tick();
assert(not Shown() and #standard.children==3 and standard.children[3]==other);
-- A radically different hierarchy fails closed instead of assuming a standard stack.
w=Ready();w.anchors['UnitPanel/StandardActionsStack'].parent=w.anchors['UnitPanel'];w:tick();
assert(not Shown());
w=Ready();local dropdown=w.Native('UnitListPopup',1500,890,220,20);
local nameButton=w.Native('UnitName',1500,929,220,20);local opened=false;
dropdown.GetButton=function()return nameButton end;dropdown.IsOpen=function()return opened end;
table.insert(w.anchors['UnitPanel'].children,dropdown);w.anchors['UnitPanel/UnitListPopup']=dropdown;
w:tick();assert(Shown(),'closed pulldown virtual bounds hid the shortcut');
opened=true;Click();assert(not Shown() and not next(w.registry),'expanded unit list allowed a click through');

-- Same core rules apply: no preparation loops, modal hijacking or busy-engine writes.
for _,reason in ipairs({'promotion','escape','sources','travel','idle','busy','turn','saving'}) do
    w=Ready();
    if reason=='promotion' then w.a.promotion=true;
    elseif reason=='escape' then w.a.ending=0;
    elseif reason=='sources' then w.a.op=47;
    elseif reason=='travel' then w.a.op=48;
    elseif reason=='idle' then w.a.op=-1;
    elseif reason=='busy' then w.busy=true;
    elseif reason=='turn' then w.active=false;
    else w.delayed=true;Click();end
    w:tick();local before=#w.settings;
    assert(Shown() and Controls.SpyToggle.values.SetDisabled,reason..' not disabled');
    Click();assert(#w.settings==before and #w.requests==0 and not w.promotionUI and not w.queuedSelection);
end

-- Existing v1 data drives the icon; opening the shortcut never rewrites the record.
local saved={['1']={Enabled=true,Reason='RUNNING',Operation='UNITOPERATION_SPY_SIPHON_FUNDS',
    Plot=1000,CityOwner=1,CityID=100,Name='Spy1',UnitType=7,Token='legacy',LastRequestTurn=10}};
w=Fixture(saved);w.overview.visible=false;w:tick();
assert(Shown() and Controls.SpyToggle.values.SetSelected and w.registry==saved and #w.settings==0);
Click();w:tick();assert(not w.registry['1'].Enabled and w.registry['1'].LastRequestTurn==10 and w.a.ending==14);
w=Ready();standard=w.anchors['UnitPanel/StandardActionsStack'];w.shutdown();
assert(Controls.SpyAction:GetParent()==w.actionHome and not Shown() and #standard.children==2 and standard.width==90,
    'shutdown left an extra control or gap in the native stack');
w=Ready();Click();w:tick();
Controls.SpyAction.SetHide=function()error('third-party host was destroyed')end;
w.unitPanel.visible=false;w:idle();w:tick();w:tick();
assert(#w.requests==1,'a destroyed UI control stopped background automation');
print('SpyRepeat unit-action regression passed: native placement, direct toggles, stale selection, modal visibility, occupancy, core gates and old saves');
