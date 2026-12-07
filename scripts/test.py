from pathlib import Path
import subprocess,os
r=Path(__file__).resolve().parents[1];g=r/'tests/generated';g.mkdir(exist_ok=True)
node=os.environ.get('NODE','node');cli=os.environ.get('FENGARI_CLI',str(r/'node_modules/fengari-node-cli/src/lua-cli.js'))
def run(p,marker):
 result=subprocess.run([node,cli,str(p)],cwd=r,capture_output=True,text=True,encoding='utf8')
 assert result.returncode==0 and not result.stderr.strip() and marker in result.stdout,result.stdout+result.stderr
 print(marker)
(g/'syntax.lua').write_text('\n'.join('assert(loadfile("mod/'+p.name+'"));' for p in (r/'mod').glob('*.lua'))+'\nprint("Syntax passed");',encoding='utf8')
run(g/'syntax.lua','Syntax passed')
run(r/'tests/interaction.lua','SpyRepeat interaction regression passed')
fixture=(r/'tests/interaction.lua').read_text(encoding='utf8').split('local w = Fixture(); w:enable();')[0]
(g/'redesign.lua').write_text(fixture+(r/'tests/redesign.lua').read_text(encoding='utf8'),encoding='utf8')
run(g/'redesign.lua','SpyRepeat independent UI passed')
(g/'unit_action.lua').write_text(fixture+(r/'tests/unit_action.lua').read_text(encoding='utf8'),encoding='utf8')
run(g/'unit_action.lua','SpyRepeat unit-action regression passed')
(g/'release_matrix.lua').write_text(fixture+(r/'tests/release_matrix.lua').read_text(encoding='utf8'),encoding='utf8')
run(g/'release_matrix.lua','SpyRepeat release matrix passed')
(g/'old_saves.lua').write_text(fixture+(r/'tests/old_saves.lua').read_text(encoding='utf8'),encoding='utf8')
run(g/'old_saves.lua','SpyRepeat old-save regression passed')
run(r/'tests/outcome.lua','Spy outcome regression passed')
for name,marker in [('pending_escape','Spy pending-escape regression passed')]:
 source=(r/'mod/SpyRepeat.lua').read_text(encoding='utf8')
 (g/(name+'.lua')).write_text('SPY_REPEAT_SOURCE = [======[\n'+source+']======];\n'+(r/'tests'/(name+'.lua')).read_text(encoding='utf8'),encoding='utf8')
 run(g/(name+'.lua'),marker)

# This architectural boundary is the compatibility contract, not a list of mod names.
import xml.etree.ElementTree as ET
assert not ET.parse(r/'mod/SpyRepeat.modinfo').findall('.//ReplaceUIScript')
for p in (r/'mod').glob('*.lua'):
 source=p.read_text(encoding='utf8')
 for forbidden in ['DestroyChild(', 'LuaEvents.UnitPanel_', 'include("Espionage', 'Remove(base']:
  assert forbidden not in source,(p.name,forbidden)
 # Only the owned unit action button may be mounted. Native setters,
 # deletion and callbacks still throw; the action stack allows stable sorting/layout.
 mounts=['Controls.SpyAction:ChangeParent(parent);']
 if p.name=='SpyRepeat_Presentation.lua':
  for mount in mounts:
   assert source.count(mount)==1
   source=source.replace(mount,'')
 assert 'ChangeParent(' not in source,p.name
 if p.name!='SpyRepeat_Presentation.lua':
  assert 'LookUpControl(' not in source,p.name
print('UI boundary passed: no native replacement, deletion, geometry setters or callback hooks; one owned mount, stable sibling order and native layout')

ui=(r/'mod'/'SpyRepeat_Presentation.lua').read_text(encoding='utf8')
for forbidden in ['EspionagePopup/','EspionageChooser/','ShowMissionBriefing','MissionBriefingClosed','BriefingChoice','CounterChoice','api.Draft']:
 assert forbidden not in ui,forbidden
ids={e.get('ID') for e in ET.parse(r/'mod/SpyRepeat.xml').iter()}
assert not ids.intersection({'BriefingChoice','BriefingCheck','CounterChoice','CounterCheck'})
print('Assignment UI boundary passed: no added controls, internal anchors or mission-briefing event handlers')
