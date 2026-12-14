import json, copy, sys
from pathlib import Path
w=Path(sys.argv[1]).resolve()
w.mkdir(exist_ok=True)
base=Path(__file__).resolve().parents[2]/'pixelfx-runtime-20261106/integrated-20261107'
jobs={v['id']:v for v in json.loads((base/'capture-fixtures.json').read_text())}
ids=['4e7caa4960c9','aac78e3c35ec','8dfde75f5769','2430c8c78422','29c40f3035ac','41c8848e1b49']
rows=[jobs[k] for k in ids]
def make(jid,k,role,dist,cid):
 r=copy.deepcopy(jobs[k])
 r['id']=jid
 r['target']['class_id']=cid
 r['exchange'].update(initiative_side=role,distance=dist)
 if r['actor']['side']!=role:
  r['exchange'].update(attacker=r['event']['defender'],defender=r['event']['attacker'])
 else:r['exchange'].update(attacker=r['event']['attacker'],defender=r['event']['defender'])
 r['event']['distance']=dist
 return r
rows += [make('wind-far','4e7caa4960c9','player',2,4),make('wind-counter','41c8848e1b49','enemy',2,6),make('sun-heavy','29c40f3035ac','enemy',1,4)]
(w/'all.json').write_text(json.dumps(rows,ensure_ascii=False))
src=(base/'capture.gd').read_text()
a=src.index('func capture(job:')
header, body=src[:a],src[a:]
assert 'CHRONO_BACKGROUND_GUARD_ACTIVE' in header
body=body.replace('var target_id :=', 'var ticks := []\n\tvar levels := []\n\tvar origins = [ui.battle_animation.origin(ui.game.find_unit(event.attacker),ui.combat).x,ui.battle_animation.origin(ui.game.find_unit(event.defender),ui.combat).x]\n\tvar target_id :=')
body=body.replace('timestamps.append(t)','timestamps.append(t)\n\t\t\tticks.append([anim.active_tick,anim.review_fx.clock])')
body=body.replace('last_hp = hp\n','last_hp = hp\n\t\t\tlevels.append(ui.audio._sfx_players[(ui.audio._next_sfx_voice + 1)%2].volume_db)\n')
body=body.replace('"times":timestamps','"levels":levels,"origins":origins,"ticks":ticks,"times":timestamps')
(w/'capture.gd').write_text(header+body)
