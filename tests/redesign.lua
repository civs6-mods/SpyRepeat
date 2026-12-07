-- Read-only native rows are never reordered or modified by this add-in.
local function API() return ExposedMembers.SpyRepeatUI; end
local w = Fixture();
assert(#w.rowManager.rows == 2 and not w.rowManager.rows[1].Root.values.SetHide);
w.selected = w.b;
w.rowManager.rows[1].Choice.click(); w:tick();
assert(w.registry['1'].Enabled and not w.registry['2'], 'row used selected unit');
assert(w.rowManager.rows[1].Check.values.SetCheck);
w.rowManager.rows[1].Choice.click(); w:tick();
assert(not w.registry['1'].Enabled and w.a.op == 45, 'off cancelled the mission');
w = Fixture();w:enable();w:idle();w.delayed=true;w:tick();
assert(API().Inspect(1).action=='DISABLE' and API().Inspect(1).canAct);
API().Act(1);w:ack();w:tick();
assert(#w.requests==0 and w.settings[#w.settings].Action=='off');
w:tick(9);assert(API().Inspect(1).action=='RETRY_OFF');
w.delayed=false;API().Act(1);w:tick();
assert(not w.registry['1'].Enabled and #w.requests==0, 'retry off enabled repeat');

for _,reason in ipairs({'PROMOTION','ESCAPE'}) do
    w=Fixture();w:enable();
    if reason=='PROMOTION' then w.a.promotion=true;else w.a.ending=0;end
    w:tick();w:tick();
    assert(API().Inspect(1).reason==reason and not API().Inspect(1).canAct);
    API().Act(1);assert(not w.promotionUI and not w.queuedSelection, 'paused row hijacked another UI');
    w.a.promotion=false;w.a.ending=14;w:idle();w:tick();
    assert(API().Inspect(1).action=='RESUME' and #w.requests==0);
    API().Act(1);w:tick();w:tick();assert(#w.requests==1);
end

for _,op in ipairs({-1,47,48}) do
    w=Fixture();w.a.op=op;API().Act(1);w:tick();
    assert(not w.registry['1'] and #w.requests==0, 'idle/preparation/travel became a repeat task');
end
w=Fixture();w:enable();local old=w.registry;
w.layout=1;w:tick();assert(w.layout==1 and w.registry==old, 'header UI rewrote legacy layout or registry');


-- Reused/renamed native row cannot act on a stale ID, even before the next poll.
w=Fixture();local first=w.rowManager.rows[1];w.nativeRows[1].children[1].text='SPY2';
first.Choice.click();assert(not next(w.registry),'stale row controlled an unrelated spy');
w:tick();assert(first.Root.values.SetHide,'duplicate native names were accepted');
w=Fixture();w.b.name=w.a.name;w:tick();
for _,row in ipairs(w.rowManager.rows) do assert(row.Root.values.SetHide);end
w=Fixture();w.nativeRows[1].children[1].width=380;w:tick();
assert(w.rowManager.rows[1].Root.values.SetHide,'long name overlapped checkbox');
-- BES adds promotion icons in the header; unknown visible controls also reserve space.
w=Fixture();local promo=w.nativeRows[2].children[1];
promo.x=1637;promo.y=155;promo.width=185;
table.insert(w.nativeRows[1].children,promo);w.nativeRows[1].children[1].width=120;
w:tick();assert(w.rowManager.rows[1].Root.values.SetHide,'BES promotions were covered');
w=Fixture();w.nativeRows[1].y=130;w:tick();assert(w.rowManager.rows[1].Root.values.SetHide,'clipped row leaked');
w=Fixture();w:enable();w.overview.visible=false;w:tick();
for _,row in ipairs(w.rowManager.rows) do assert(row.Root.values.SetHide);end
w:idle();w:tick();w:tick();assert(#w.requests==1,'hidden overview stopped repeat');
w.overview.visible=true;w.overview.tabVisible=false;w:tick();
assert(w.rowManager.rows[1].Root.values.SetHide);
w.overview.tabVisible=true;w:tick();assert(not w.rowManager.rows[1].Root.values.SetHide);
w.overview.missing=true;w:tick();assert(w.rowManager.rows[1].Root.values.SetHide);
w.overview.missing=false;w:tick();assert(not w.rowManager.rows[1].Root.values.SetHide);

-- Diplomacy bulk-hides an ancestor while the overview stays locally visible.
-- The independent add-in must hide too, including stale clicks before polling.
w=Fixture();w:enable();local visible=true;
local group={IsVisible=function() return visible; end,GetParent=function() return nil; end};
w.nativeRows[1].parent=group;w.nativeRows[2].parent=group;
visible=false;w.rowManager.rows[1].Choice.click();
assert(w.registry['1'].Enabled,'hidden native ancestor allowed a stale click');
w:tick();for _,row in ipairs(w.rowManager.rows) do assert(row.Root.values.SetHide);end
w:idle();w:tick();w:tick();assert(#w.requests==1,'bulk-hidden UI stopped background repeat');
visible=true;w:tick();assert(not w.rowManager.rows[1].Root.values.SetHide,'return from diplomacy lost the row');

-- Assignment dialogs belong entirely to the native UI or its replacement.
-- Opening/cancelling them, then starting a mission, does not opt in by itself.
w=Fixture();w.a.op=-1;w.popup.visible=true;
local originalFrame=w.anchors['EspionagePopup'];
local footer=w.Native('OtherModFooter',664,694,190,28);footer.parent=originalFrame;
table.insert(originalFrame.children,footer);
local footerCallback=function()end;footer.click=footerCallback;
LuaEvents.EspionageChooser_ShowMissionBriefing.Fire(45,1);w:tick();
LuaEvents.EspionagePopup_MissionBriefingClosed.Fire();w.popup.visible=false;w:tick(3);
assert(#w.settings==0 and #w.requests==0 and not next(w.registry));
assert(#originalFrame.children==1 and originalFrame.children[1]==footer and footer.click==footerCallback,
    'native mission dialog or third-party footer was altered');
w.a.op=45;Events.UnitOperationStarted.Fire(0,1,45);w:tick();
assert(not next(w.registry),'accepting a native mission enabled repeat without an explicit switch');
w.rowManager.rows[1].Choice.click();w:tick();
assert(w.registry['1'].Enabled and w.registry['1'].Operation=='UNITOPERATION_SPY_SIPHON_FUNDS' and w.a.ending==14);
w:idle();w:tick();w:tick();assert(#w.requests==1,'overview opt-in failed to renew an offensive mission');

-- Counterspy uses the same after-assignment workflow; no chooser content is read.
w=Fixture();w.city.owner=0;w.a.op=-1;w.chooser.visible=true;
local panel=w.anchors['EspionageChooser/MissionPanel'];
footer=w.Native('OtherCounterFooter',28,438,250,30);footer.parent=panel;table.insert(panel.children,footer);
w:tick();w.a.op=39;Events.UnitOperationStarted.Fire(0,1,39);w:tick();
assert(not next(w.registry) and #panel.children==1 and panel.children[1]==footer);
w.chooser.visible=false;w.rowManager.rows[1].Choice.click();w:tick();
assert(w.registry['1'].Enabled and w.registry['1'].Operation=='UNITOPERATION_SPY_COUNTERSPY' and w.registry['1'].Plot==1000);
w:idle();w:tick();w:tick();assert(#w.requests==1 and w.a.op==39);

-- A replacement may destroy the mission dialog's internal controls.
-- Poison the old anchors and controls to expose any accidental dependency.
w=Fixture();w:enable();
local poison=setmetatable({}, {__index=function()error('destroyed assignment UI accessed')end});
for _,path in ipairs({'EspionagePopup/MissionTitle','EspionagePopup/AcceptButton',
    'EspionageChooser/MissionPanel','EspionageChooser/MissionStack','EspionageChooser/MissionScrollPanel'}) do
    w.anchors[path]=poison;
end
for _,name in ipairs({'BriefingChoice','BriefingCheck','CounterChoice','CounterCheck'}) do Controls[name]=poison;end
w.popup.visible=true;w.chooser.visible=true;
LuaEvents.EspionageChooser_ShowMissionBriefing.Fire(45,1);
LuaEvents.EspionagePopup_MissionBriefingClosed.Fire();
w:idle();w:tick();w:tick();assert(#w.requests==1,'destroyed assignment UI stopped background renewal');
w.shutdown();

-- An enabled spy retains that choice through native same-city mission changes.
w=Fixture();w:enable();w.a.op=46;Events.UnitOperationStarted.Fire(0,1,46);w:tick();w:tick();
assert(w.registry['1'].Enabled and w.registry['1'].Operation=='UNITOPERATION_SPY_STEAL_TECH_BOOST');
API().Act(1);w:tick();w.a.op=45;Events.UnitOperationStarted.Fire(0,1,45);w:tick();
assert(not w.registry['1'].Enabled,'manual assignment re-enabled an explicitly disabled spy');
print('SpyRepeat independent UI passed: inline identity, clipping, read-only hosts, native assignment isolation, counterspy and legacy state');
