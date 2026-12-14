"""Build a temporary capture harness. Never write to res:// or the old review."""
from pathlib import Path
import sys, json
from trial_inputs import prepare_inputs
here = Path(__file__).resolve().parent
prepare_inputs(here.parent)
base = here.parents[1] / 'pixelfx-runtime-20261106/integrated-20261107'
tmp = Path(sys.argv[1]).resolve()
tmp.mkdir(exist_ok=True)
ids = ['4e7caa4960c9', 'aac78e3c35ec', '8dfde75f5769']
jobs = {i['id']: i for i in json.loads((base/'capture-fixtures.json').read_text())}
(tmp/'jobs.json').write_text(json.dumps([jobs[k] for k in ids],ensure_ascii=False))

capture = (base/'capture.gd').read_text()
start = capture.index('func capture(job:')
header, body = capture[:start], capture[start:]
assert 'CHRONO_BACKGROUND_GUARD_ACTIVE' in header
body = body.replace('\tvar target_id :=', '\tinstall_preview(job, chosen, event)\n\tvar ticks := []\n\tvar target_id :=',1)
body = body.replace('timestamps.append(t)', 'timestamps.append(t)\n\t\t\tticks.append([anim.active_tick,anim.review_fx.clock])')
body = body.replace('"times":timestamps', '"ticks":ticks,"times":timestamps')
(tmp/'capture.gd').write_text(header + body + '\n' + (here/'preview.gd').read_text())
