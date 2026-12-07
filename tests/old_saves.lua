-- v1 registry fields are unchanged from the previous published UI versions.
local saved = {
    ['1']={Enabled=true,Reason='RUNNING',Operation='UNITOPERATION_SPY_SIPHON_FUNDS',Plot=1000,
        CityOwner=1,CityID=100,Name='Spy1',UnitType=7,Token='old-token',LastRequestTurn=10},
    ['2']={Enabled=false,Reason='OFF',Operation='UNITOPERATION_SPY_SIPHON_FUNDS',Plot=1000,
        CityOwner=1,CityID=100,Name='Spy2',UnitType=7,Token='old-off',LastRequestTurn=9},
    ['99']={Enabled=false,Reason='OFF_MAP',Operation='UNITOPERATION_SPY_SIPHON_FUNDS',Plot=1000,
        CityOwner=1,CityID=100,Name='Captured spy',UnitType=7,Token='old-away',LastRequestTurn=8}
};
local w=Fixture(saved);
assert(w.registry==saved and #ExposedMembers.SpyRepeatUI.List()==3, 'startup reset old records');
w:idle();w:tick();w:tick();assert(#w.requests==0, 'reload duplicated a same-turn request');
w.turn=11;w:tick();w:tick();assert(#w.requests==1 and w.registry['1'].Enabled);
assert(not w.registry['2'].Enabled and w.registry['99'].Name=='Captured spy');
local after=w.registry;w=Fixture(after);w.turn=11;w:idle();w:tick();w:tick();
assert(#w.requests==0, 'second reload lost the reserve guard');
w.a.name='Different spy';w:tick();w:tick();
assert(not w.registry['1'].Enabled and w.registry['1'].Reason=='OFF_MAP');
for _,reason in ipairs({'PROMOTION','ESCAPE','UNAVAILABLE','TARGET_CHANGED'}) do
    saved['1'].Enabled=false;saved['1'].Reason=reason;
    w=Fixture(saved);w:idle();w.turn=20;w:tick();w:tick();
    assert(#w.requests==0 and not w.registry['1'].Enabled, 'old pause resumed automatically');
end
print('SpyRepeat old-save regression passed: v1 schema, enabled/off/away records, turn guard, reloaded state, identity and explicit pause recovery');
