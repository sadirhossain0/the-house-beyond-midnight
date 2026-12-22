"""Voice-over for The House Beyond Midnight: every spoken line in the game, generated offline.

Finds the lines in the game's own scripts (dialogue in say() calls, choice questions, narration,
Audio.narrate() calls, objectives and hints in data.gd, static toasts), voices each one with
Kokoro (an open text-to-speech model, run locally), gives the ghosts a room sound, and writes
assets/audio/vo/<voice>/<id>.ogg, where id is the first 16 hex digits of the md5 of the line's text
exactly as the game shows it. The game looks a line up by the same hash, so a line that isn't here
(one built at runtime) simply falls back to the invented-language voice.

Casting (voices are Kokoro's, blended or treated per character):
  avery    a 60/40 blend of a British woman's and a British man's voice, about 160 Hz: Avery's
           bio uses they/them, and the voice shouldn't decide otherwise
  mara     a warm British performer's voice
  porter   an older British man, slowed, with a cloakroom's echo (a ghost)
  host     a theatrical British storyteller, slowed a touch, with a ballroom's echo (a ghost)
  pip      a light voice raised in pitch and formant to a boy's, with a small echo (a ghost)
  king     low, slow and far away, heard only through the watch
  narrator a calm British man: reads narration, objectives, hints and instructions

Run:  python3 tools/audio/vo.py [--only voice,voice] [--force] [--list]
Needs: pip install kokoro-onnx soundfile; ffmpeg. The model (~350 MB) downloads on first run to
~/.cache/house-beyond-midnight-tts (override with HBM_TTS_DIR).
"""
import hashlib, json, os, re, subprocess, sys, tempfile, urllib.request
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'audio', 'vo')
CACHE = os.environ.get('HBM_TTS_DIR', os.path.expanduser('~/.cache/house-beyond-midnight-tts'))
MODEL_URL = 'https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0/'
SR = 24000

VOICES = {
    'avery':    {'blend': [('bf_emma', 0.6), ('bm_daniel', 0.4)], 'lang': 'en-gb', 'speed': 1.0, 'fx': 'dry'},
    'mara':     {'blend': [('bf_isabella', 1.0)], 'lang': 'en-gb', 'speed': 1.0, 'fx': 'dry'},
    'porter':   {'blend': [('bm_george', 1.0)], 'lang': 'en-gb', 'speed': 0.9, 'fx': 'ghost'},
    'host':     {'blend': [('bm_fable', 0.8), ('bm_george', 0.2)], 'lang': 'en-gb', 'speed': 0.95, 'fx': 'ghost_hall'},
    'pip':      {'blend': [('bf_alice', 0.7), ('bf_lily', 0.3)], 'lang': 'en-gb', 'speed': 1.0, 'pitch': 1.18, 'fx': 'ghost_small'},
    'king':     {'blend': [('bm_daniel', 1.0)], 'lang': 'en-gb', 'speed': 0.86, 'pitch': 0.9, 'fx': 'far'},
    'narrator': {'blend': [('bm_lewis', 1.0)], 'lang': 'en-gb', 'speed': 0.97, 'fx': 'narrator'},
}
# how each character's mood changes their pace
MOOD_SPEED = {'surprised': 1.06, 'delighted': 1.05, 'happy': 1.02, 'smug': 0.97, 'sad': 0.92, 'worried': 1.03,
              'determined': 1.0, 'curious': 0.98, 'proud': 0.98, 'scared': 1.08, 'angry': 1.04}

# Room sound per voice, as ffmpeg filters. Ghosts sound like they're in the house with you; the
# living and the narrator stay close and dry.
FX = {
    'dry':         'highpass=f=70',
    'narrator':    'highpass=f=60,lowpass=f=11500',
    'ghost':       'highpass=f=95,aecho=0.9:0.55:38|83:0.22|0.12,chorus=0.8:0.9:48:0.3:0.22:1.5',
    'ghost_hall':  'highpass=f=80,aecho=0.9:0.6:62|131:0.25|0.15,chorus=0.85:0.9:52:0.25:0.18:1.3',
    'ghost_small': 'highpass=f=140,aecho=0.9:0.5:30|64:0.2|0.1,chorus=0.8:0.9:40:0.3:0.3:1.8',
    'far':         'highpass=f=120,lowpass=f=6500,aecho=0.8:0.7:140|290:0.35|0.22',
}
SPEAKERS = ['avery', 'porter', 'host', 'mara', 'pip', 'king']
EXPAND = {'inst': ['violin', 'cello', 'flute']}
# the Host's yelps when a flare catches him (picked from a list at runtime in chapter2.gd)
EXTRA_HOST = ['Ow! Rude!', 'My eyes! My monocle!', 'That was entirely uncalled for!']

# --------------------------------------------------------------------------------- finding lines
STR = r'"((?:[^"\\]|\\.)*)"'

def unescape(s):
    out, i = [], 0
    while i < len(s):
        c = s[i]
        if c == '\\' and i + 1 < len(s):
            n = s[i + 1]
            out.append({'n': '\n', 't': '\t', '"': '"', '\\': '\\', "'": "'"}.get(n, n)); i += 2
        else:
            out.append(c); i += 1
    return ''.join(out)

def lid(text):
    return hashlib.md5(text.encode('utf-8')).hexdigest()[:16]

def gd_files():
    for d, _, fs in os.walk(os.path.join(ROOT, 'src')):
        if os.sep + 'dev' in d: continue
        for f in fs:
            if f.endswith('.gd'): yield os.path.join(d, f)

def expand(text, line):
    """A line built with `% inst` becomes one line per instrument."""
    m = re.search(r'%\s*(\w+)\s*[,\])]', line[line.find(text) + len(text):] if text in line else '')
    if '%s' in text and m and m.group(1) in EXPAND:
        return [text.replace('%s', v) for v in EXPAND[m.group(1)]]
    return [] if '%' in text else [text]

def find_lines():
    lines = []   # (voice, text, mood)
    for path in gd_files():
        src = open(path, encoding='utf-8').read()
        ui = os.sep + 'ui' + os.sep in path
        for raw in src.split('\n'):
            if raw.strip().startswith('#'): continue
            for m in re.finditer(r'\[\s*"(' + '|'.join(SPEAKERS) + r'|)"\s*,\s*' + STR, raw):
                who, text = m.group(1), unescape(m.group(2))
                if ' ' not in text and not text.endswith(('.', '!', '?')): continue   # a list, not a line
                if who == '' and len(text) < 12: continue
                rest = raw[m.end():]
                end = rest.find(']')
                mood = re.search(r'"expr"\s*:\s*"(\w+)"', rest[:end if end >= 0 else 120])
                for t in expand(text, raw):
                    if who == 'avery':   # Avery's lines are spoken by Mara when you play as her
                        lines += [('avery', t, mood.group(1) if mood else ''), ('mara', t, mood.group(1) if mood else '')]
                    else:
                        lines.append((who or 'narrator', t, mood.group(1) if mood else ''))
            for m in re.finditer(r'choose\(\s*"(\w+)"\s*,\s*' + STR, raw):
                for t in expand(unescape(m.group(2)), raw):
                    lines += [('avery', t, 'curious'), ('mara', t, 'curious')]
            for m in re.finditer(r'_got_fragment\(\s*"\w+"\s*,\s*' + STR, raw):   # Avery remarks on a sheet of music
                t = unescape(m.group(1)); lines += [('avery', t, 'curious'), ('mara', t, 'curious')]
            for m in re.finditer(r'Audio\.narrate\(\s*' + STR, raw):
                lines.append(('narrator', unescape(m.group(1)), ''))
            for m in re.finditer(r'Audio\.line\(\s*"(\w+)"\s*,\s*' + STR, raw):
                lines.append((m.group(1), unescape(m.group(2)), ''))
            for m in re.finditer(r'Events\.toast\.emit\(\s*' + STR + r'\s*,\s*"(\w+)"\s*\)', raw):
                t, kind = unescape(m.group(1)), m.group(2)
                if not ui and '%' not in t and not t.startswith('"') and kind in ('hint', 'info', 'clue'): lines.append(('narrator', t, ''))
    # objectives and their hints, from the game's data
    data = open(os.path.join(ROOT, 'src', 'game', 'data.gd'), encoding='utf-8').read()
    block = data[data.index('const OBJECTIVES'):]
    block = block[:block.index('\nconst ', 10)]
    for m in re.finditer(r'"text"\s*:\s*' + STR, block):
        lines.append(('narrator', unescape(m.group(1)), ''))
    for hm in re.finditer(r'"hints"\s*:\s*\[(.*?)\]\}', block, re.S):
        for m in re.finditer(STR, hm.group(1)):
            lines.append(('narrator', unescape(m.group(1)), ''))
    lines += [('host', t, 'angry') for t in EXTRA_HOST]
    seen, out = set(), []
    for v, t, mood in lines:
        if (v, t) in seen: continue
        seen.add((v, t)); out.append((v, t, mood))
    return out

# --------------------------------------------------------------------------------- speaking
# names said the way the house says them: English place names in -combe end in "-cum"
RESPELL = {'Ashcombe': 'Ashcum', 'ASHCOMBE': 'Ashcum'}

ONES = 'zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen'.split()
TENS = 'twenty thirty forty fifty sixty seventy eighty ninety'.split()

def words(n):
    if n < 20: return ONES[n]
    if n < 100: return TENS[n // 10 - 2] + ('' if n % 10 == 0 else '-' + ONES[n % 10])
    if n < 1000: return ONES[n // 100] + ' hundred' + ('' if n % 100 == 0 else ' and ' + words(n % 100))
    return str(n)

def spoken(text):
    """How a line is said, as opposed to how it's written."""
    t = re.sub(r'\[/?[a-z]+[^\]]*\]', '', text)                   # BBCode
    t = t.replace('\n', '. ').replace('"', '').replace('“', '').replace('”', '')
    t = re.sub(r'\b(\d{1,2}):(\d{2})\b', lambda m: words(int(m.group(1))) + ' ' + (words(int(m.group(2))) if int(m.group(2)) >= 10 else 'oh ' + words(int(m.group(2)))), t)
    t = re.sub(r'\b(1[89])(\d{2})\b', lambda m: words(int(m.group(1))) + ' ' + words(int(m.group(2))), t)
    t = re.sub(r'\b(\d+)(st|nd|rd|th)\b', lambda m: {1: 'first', 2: 'second', 3: 'third', 31: 'thirty-first'}.get(int(m.group(1)), words(int(m.group(1))) + 'th'), t)
    t = re.sub(r'\b\d{1,3}\b', lambda m: words(int(m.group(0))), t)
    t = re.sub(r'\bMr\b\.?', 'Mister', t); t = re.sub(r'\bMrs\b\.?', 'Missus', t); t = re.sub(r'\bCapt\.', 'Captain', t)
    for word, say in RESPELL.items(): t = re.sub(r'\b' + word + r'\b', say, t)
    t = re.sub(r'\b([A-Z]{2,})\b', lambda m: m.group(1).capitalize(), t)   # signs in capitals, not acronyms
    t = re.sub(r'\.{3,}|…', '... ', t)
    return re.sub(r'\s+', ' ', t).strip()

def ensure_model():
    os.makedirs(CACHE, exist_ok=True)
    for f in ('kokoro-v1.0.onnx', 'voices-v1.0.bin'):
        p = os.path.join(CACHE, f)
        if not os.path.exists(p):
            print('downloading', f, flush=True)
            urllib.request.urlretrieve(MODEL_URL + f, p)
    from kokoro_onnx import Kokoro
    return Kokoro(os.path.join(CACHE, 'kokoro-v1.0.onnx'), os.path.join(CACHE, 'voices-v1.0.bin'))

def style(k, spec):
    return sum(k.get_voice_style(name) * w for name, w in spec['blend'])

def trim(a, thresh=0.008, pad=0.06):
    idx = np.where(np.abs(a) > thresh)[0]
    if len(idx) == 0: return a
    s = max(0, idx[0] - int(pad * SR)); e = min(len(a), idx[-1] + int(pad * 1.6 * SR))
    return a[s:e]

def render(k, voice, text, mood, path):
    spec = VOICES[voice]
    speed = spec['speed'] * MOOD_SPEED.get(mood, 1.0)
    audio, sr = k.create(spoken(text), voice=style(k, spec), speed=speed, lang=spec['lang'])
    audio = trim(np.asarray(audio, dtype=np.float32))
    fade = int(0.012 * sr)
    if len(audio) > 2 * fade:
        audio[:fade] *= np.linspace(0, 1, fade); audio[-fade:] *= np.linspace(1, 0, fade)
    import soundfile as sf
    with tempfile.NamedTemporaryFile(suffix='.wav', delete=False) as tmp:
        sf.write(tmp.name, audio, sr)
    chain = []
    p = spec.get('pitch', 1.0)
    if p != 1.0:   # resampling moves pitch and formants together: a smaller voice, not a sped-up one
        chain.append(f'asetrate={int(sr * p)},aresample={sr},atempo={1.0 / p:.4f}')
    chain.append(FX[spec['fx']])
    chain.append('apad=pad_dur=0.25' if spec['fx'].startswith(('ghost', 'far')) else 'anull')
    chain.append('loudnorm=I=-19:TP=-2:LRA=11')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', tmp.name, '-af', ','.join(chain),
                    '-ar', str(sr), '-ac', '1', '-c:a', 'libvorbis', '-q:a', '5', path], check=True)
    os.unlink(tmp.name)

def main():
    only = None
    for a in sys.argv[1:]:
        if a.startswith('--only'): only = set(a.split('=', 1)[1].split(',')) if '=' in a else set(sys.argv[sys.argv.index(a) + 1].split(','))
    force = '--force' in sys.argv
    lines = find_lines()
    if '--list' in sys.argv:
        for v, t, mood in lines: print(f'{v:9s} {lid(t)} {mood:10s} {spoken(t)}')
        print(len(lines), 'lines'); return
    man_path = os.path.join(OUT, 'manifest.json')
    manifest = json.load(open(man_path)) if os.path.exists(man_path) else {}
    k = ensure_model()
    done = 0
    for v, t, mood in lines:
        if only and v not in only: continue
        key = f'{v}/{lid(t)}'
        path = os.path.join(OUT, v, lid(t) + '.ogg')
        sig = json.dumps([spoken(t), mood, VOICES[v]], sort_keys=True)
        if not force and os.path.exists(path) and manifest.get(key, {}).get('sig') == sig: continue
        render(k, v, t, mood, path)
        manifest[key] = {'text': t, 'sig': sig}
        done += 1
        print(f'[{done}] {v}: {t[:70]}', flush=True)
    keep = {f'{v}/{lid(t)}' for v, t, _ in lines}
    for key in list(manifest):
        if key not in keep and (not only or key.split('/')[0] in only):
            p = os.path.join(OUT, key + '.ogg')
            if os.path.exists(p): os.unlink(p)
            del manifest[key]
    json.dump(manifest, open(man_path, 'w'), indent=1, sort_keys=True, ensure_ascii=False)
    print('done:', done, 'rendered;', len(keep), 'lines in the game')

if __name__ == '__main__':
    main()
