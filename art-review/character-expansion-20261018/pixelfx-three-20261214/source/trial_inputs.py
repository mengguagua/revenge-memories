"""Supply working copies for the offline preview from the installed game assets."""
import json
import shutil
from pathlib import Path


def prepare_inputs(review: Path):
    assets = review.parents[2] / 'actual/assets'
    effects = review / 'effects'
    manifest = json.loads((effects / 'manifest.json').read_text())
    for graphic in manifest['effects'].values():
        for filename in graphic['paths']:
            if not (effects / filename).exists():
                shutil.copyfile(assets / 'battle-fx' / filename, effects / filename)

    # The base exporter replaces charge and resolve for stone and sun.
    # Those four clips must always come from their separate approved masters.
    sfx = review / 'sfx'
    names = {'wind': 'eileen-wind', 'stone': 'rockspit', 'sun': 'suncrown'}
    for skill, cues in json.loads((sfx / 'cues.json').read_text()).items():
        for cue in cues:
            trial = sfx / (cue['key'] + '.wav')
            if trial.exists():
                continue
            phase = cue['key'].removeprefix('trial-' + skill + '-')
            if skill != 'wind' and phase != 'release':
                raise FileNotFoundError(trial)
            filename = f'{names[skill]}-{phase}.wav'
            shutil.copyfile(assets / 'sfx/battle-fx' / filename, trial)
