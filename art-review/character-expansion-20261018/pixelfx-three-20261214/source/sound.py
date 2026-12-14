"""Three isolated SFX sets. Author at 44100 stereo with deterministic per-event
envelopes over local Stable Audio 3 material. No game asset is overwritten."""
import json, sys, subprocess
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy import signal as sp

ROOT=Path(__file__).resolve().parents[1]
SFX=ROOT/'sfx'
SR=44100
PI=np.pi
SCRATCH=Path(sys.argv[1]).resolve()
MODEL=Path.home()/'gaocc/project/StableAudio3SmallSFX/optimized/mlx'
SOURCES={
  "crumble": [
    81317,
    "Rocks, large chunk of granite shatters with one heavy solid knock, then small pebbles clatter and scatter onto a rock floor, crisp granular rattling stone debris. Dry foley recording close up."
  ],
  "whirl": [
    81721,
    "One quick airy whoosh, fast light wind sweeping past the microphone with a high soft whistling edge. Swirling gust of air swishes through leaves and dies away. Clean isolated stereo foley."
  ],
  "burst": [
    71932,
    "A shimmering magical holy sun spell blooms, ethereal crystalline shimmer rings out with a soft radiant sparkling chime tail, bright glassy harmonics. Fantasy RPG one shot sound effect."
  ],
  "crack": [
    53101,
    "A single large rock smashing against a pile of small loose stones, deep chalky crunch, gravel breaking apart and falling on stone. Dry clean foley."
  ],
  "grind": [
    12888,
    "Heavy rocks grinding and rattling, several loose stones rolling together, close up gritty coarse gravel sound effect, dry foley."
  ],
  "shine": [
    73195,
    "Ethereal glassy resonant high sparkling magical energy charge rises and converges into a powerful bright beam of light with a shimmering tail, video game spell sound effect."
  ]
}

def textures():
    SCRATCH.mkdir(parents=True,exist_ok=True)
    for name,(seed,desc) in SOURCES.items():
        dest=SCRATCH/(name+'.wav')
        if not dest.exists():
            subprocess.run([str(MODEL/'.venv/bin/python'),'-B',str(MODEL/'scripts/sa3_mlx.py'),
                '--dit','sm-sfx','--decoder','same-s','--dit-dtype','fp32','--seconds','2.5',
                '--steps','8','--cfg','2','--seed',str(seed),'--prompt','TrackType: SFX. '+desc+
                ' Isolated on silence. No music or voices.','--negative-prompt',
                'music, dialogue, vocals, crowd, speech, background ambience, distortion, gunshot, drum beat, machine gun',
                '--out',str(dest)],check=True)
        a,sr=sf.read(dest)
        assert sr==SR and np.isfinite(a).all() and a.shape==(110250,2)
        yield name,a.mean(axis=1)

if '--generate' in sys.argv:
    list(textures())
    sys.exit(0)
assert all((SCRATCH/(s+'.wav')).exists() for s in SOURCES),'Run with --generate to prepare local materials'
sources=dict(textures())
rng=np.random.default_rng(20261214)

def samples(duration):
    return np.arange(round(duration*SR))/SR

def env(t,knots):
    return np.interp(t,*zip(*knots))

def bp(x,lo,hi,order=2):
    return sp.sosfilt(sp.butter(order,[lo,hi],btype='bandpass',fs=SR,output='sos'),x,axis=0)

def unit(x):
    return x/(np.sqrt(np.mean(x*x))+1.e-12)

def texture(name,t,start,rate,lo,hi):
    src=sources[name]
    y=np.interp((start+t*rate)*SR,np.arange(len(src)),src)
    return unit(bp(y,lo,hi))

def noise(t,lo,hi):
    return unit(bp(rng.normal(size=len(t)),lo,hi))

def osc(freq):
    return np.sin(2*PI*np.cumsum(freq)/SR)

def sweep(t,freq,spread):
    # Overlapping fixed bands interpolate a moving passband without filter clicks.
    centres=np.geomspace(max(55,np.min(freq)),np.max(freq),10)
    white=rng.normal(size=len(t))
    x=np.zeros_like(t)
    for c in centres:
        x+=unit(bp(white,c*(1-spread),c*(1+spread)))*np.exp(-.5*(np.log(freq/c)/.21)**2)
    return unit(x)

def edges(t,attack,release):
    return np.sin(.5*PI*np.clip(t/attack,0,1))**2*np.sin(.5*PI*np.clip((t[-1]-t)/release,0,1))**2

class Cue:
    def __init__(self,dur):
        self.t=samples(dur)
        self.mix=np.zeros((len(self.t),2))
    def layer(self,x,pan=0,start=0):
        i=round(start*SR)
        a=(1+np.asarray(pan))*PI/4
        out=np.column_stack([x*np.cos(a),x*np.sin(a)])
        self.mix[i:i+len(x)]+=out[:len(self.t)-i]
    def echo(self,duration,amplitude):
        t=samples(duration)
        for ch in range(2):
            ir=bp(rng.normal(size=len(t)),360,6900)*np.exp(-5*t/duration)*edges(t,.012,.01)
            self.mix[:,ch]+=sp.fftconvolve(self.mix[:,ch],ir/np.linalg.norm(ir))[:len(self.t)]*amplitude
    def master(self,level):
        a=bp(self.mix,49,14500)
        # Set short-term power independently of tail length. Preserve a single
        # transient at contact and retain headroom for overlapping voices.
        win=round(.045*SR)
        m=max(np.sqrt(np.mean(a[j:j+win]**2)) for j in range(0,len(a),win//4))
        a=.89*np.tanh(a*(10**(level/20)/m)/.89)
        return a*edges(self.t,.00065,.021)[:,None]

def wind():
    c=Cue(.726);t=c.t
    u=np.minimum(1,t/.667)
    rise=edges(t,.19,.09)*(.27+.67*u**1.4+.13*np.sin(2*PI*(2*t+1.9*t*t)))
    c.layer(rise*(.73*noise(t,180,750)+.48*texture('whirl',t,.17,1.18,145,1600)),.2)
    for j in (-1,1):
        phase=2*PI*(2*t+1.8*t*t)+j*1.4
        centre=(345+1020*u**2)*(1+.27*np.sin(phase))
        c.layer(rise*sweep(t,centre,.18)*.56,.16+.33*np.cos(phase))
    c.layer(rise**2*noise(t,3700,8200)*.17,.25)
    # Little flicks coincide with the leaf passing in front of the hand.
    for i,at in enumerate([.137,.309,.468,.573]):
        a=samples(.058)
        c.layer(.21*noise(a,2900,7100)*edges(a,.012,.042),(-1)**i*.21,at)
    c.echo(.085,.13)
    yield c.master(-13.9)
    c=Cue(.278);t=c.t
    u=np.clip(t/.234,0,1); pan=.26-.55*u
    centre=env(t,[(0,1020),(.062,2350),(.127,1760),(.22,890),(.28,640)])
    body=edges(t,.026,.084)*(.52+.45*np.sin(u*PI))
    c.layer((.56*sweep(t,centre,.44)+.8*sweep(t,centre*.27,.57)+.28*noise(t,3200,8400))*body,pan)
    c.layer(.22*sweep(t,centre*1.32,.08)*edges(t,.024,.17),pan)
    c.layer(.46*noise(t,105,340)*edges(t,.036,.19),0)
    c.echo(.11,.14)
    yield c.master(-11.6)
    c=Cue(.75);t=c.t
    centre=1200+2820*np.exp(-t/.091)
    c.layer((.45*sweep(t,centre,.25)+.27*noise(t,1350,5300))*np.exp(-t/.092),-.22)
    c.layer(osc(142+169*np.exp(-t/.026))*np.exp(-t/.052)*.54,-.07)
    c.layer(.42*noise(t,190,770)*np.exp(-t/.057),-.09)
    c.layer(.32*osc(1430+175*np.exp(-t/.053)+7*np.sin(88*t))*np.exp(-t/.112),-.16)
    c.layer(.17*osc(2120+175*np.exp(-t/.051))*np.exp(-t/.103),-.17)
    c.layer(.18*sweep(t,815+195*np.cos(t*15),.42)*edges(t,.045,.57),-.25+.18*np.sin(t*14))
    c.layer(.18*texture('whirl',t,.85,1.38,250,2100)*np.exp(-t/.23),-.14)
    for j,at in enumerate([.11,.189,.278,.336,.397,.485]):
        a=samples(.109)
        c.layer((.075-j*.012)*sweep(a,3500-1150*a/.11,.34)*edges(a,.021,.086),-.22+.16*(-1)**j,at)
    c.echo(.22,.18)
    yield c.master(-10.3)

def stone():
    c=Cue(.333);t=c.t
    c.layer(.82*texture('grind',t,.24,1.24,210,5700)*edges(t,.1,.038),-.24)
    c.layer(.52*texture('crumble',t,1.2,.78,82,445)*edges(t,.15,.04),-.15)
    c.layer(.55*noise(t,87,212)*edges(t,.23,.067),-.09)
    yield c.master(-16.4)
    c=Cue(.353);t=c.t
    pan=np.interp(t,[0,.297],[-.27,.29])
    breath=edges(t,.014,.17)*np.exp(-t*6)
    c.layer((noise(t,109,299)+.59*sweep(t,248+990*np.exp(-t/.06),.38))*breath,pan)
    c.layer(.63*osc(79+202*np.exp(-t/.025))*np.exp(-t/.062),-.22)
    c.layer(.27*texture('grind',t,1.17,1.32,410,4200)*edges(t,.015,.06)*(.7+.25*np.cos(t*61)),pan)
    c.layer(.42*sweep(t,133+244*np.sin(PI*t/.37),.32)*edges(t,.055,.1),pan)
    yield c.master(-12.8)
    c=Cue(.981);t=c.t
    c.layer(1.36*osc(61+149*np.exp(-t/.024)+82*np.exp(-t/.002))*np.exp(-t/.090),.07)
    c.layer(1.04*noise(t,77,237)*np.exp(-t/.065),.1)
    c.layer(.72*noise(t,270,880)*np.exp(-t/.04),.18)
    c.layer(.84*noise(t,1900,8300)*np.exp(-t/.013),.21)
    c.layer(.42*texture('crack',t,1.314,.80,155,7900)*np.exp(-t/.117),.26)
    c.layer(.29*texture('crumble',t,.2,1.34,260,8500)*np.exp(-t/.26)*edges(t,.025,.4),.21)
    # First contacts of the six large fragments from effects.mjs (120 Hz sim).
    for at,x,size in [(.3583,229,5),(.4333,180,4.8),(.4417,236,4.9),(.4833,188,3.5),(.5667,179,5),(.6833,237,3.5)]:
        for j in range(2):
            a=samples(.092)
            f=rng.uniform(370,520)*4.3/size
            knock=noise(a,530,3470)*np.exp(-a/.008)
            knock+=.49*noise(a,162,671)*np.exp(-a/.023)
            for r in (1,1.57,2.94,4.3):
                knock+=osc(f*r+18*np.exp(-a*144))*np.exp(-a/.016)*.46/r**.37
            c.layer(knock*(.185 if j==0 else .056)*size/4.5,(x-165)/150,at+j*.118)
    c.echo(.19,.11)
    yield c.master(-8.8)

def sun():
    c=Cue(.405);t=c.t
    u=np.minimum(t/.318,1)
    # Harmonic clusters begin apart, lock into a single overtone at launch.
    for i,(f,k) in enumerate([(392,.37),(588,.47),(784,.38),(1176,.22),(1568,.1)]):
        for side in (-1,1):
            tone=osc(f*(1-(.22+.08*side)*(1-u)**1.5)+side*2)
            c.layer(tone*edges(t,.29,.095)*k,-.14+side*.18)
    c.layer(.42*texture('shine',t,.17,.82,1100,7500)*edges(t,.235,.078),-.15)
    c.layer(.37*sweep(t,424+2250*u**3,.27)*edges(t,.248,.095),-.17)
    c.echo(.22,.25)
    yield c.master(-15.8)
    c=Cue(.383);t=c.t
    u=np.minimum(t/.284,1)
    pan=-.185+.47*u
    focus=edges(t,.009,.1)*(.87+.13*np.cos(t*2*PI*18))
    # Phase-modulated core, a falling luminous edge and a darker octave.
    f=196+82*np.exp(-t/.031)-39*u
    phase=2*PI*np.cumsum(f)/SR
    c.layer(.39*focus*np.sin(phase+1.12*np.sin(phase*2)+.36*np.sin(phase*3)),pan*.61)
    c.layer(.31*focus*osc(784+433*np.exp(-t/.04)-196*u+6*np.sin(t*110)),pan)
    c.layer(.37*focus*texture('burst',t,.51,1,810,7100),pan)
    c.layer(.35*focus*sweep(t,2400-1950*u,.36),pan)
    c.layer(.33*noise(t,100,332)*edges(t,.012,.3),.04)
    c.echo(.176,.2)
    yield c.master(-12.7)
    c=Cue(.941);t=c.t
    c.layer(.75*osc(98+273*np.exp(-t/.02))*np.exp(-t/.096),.06)
    c.layer(.69*noise(t,144,890)*np.exp(-t/.069),.06)
    c.layer(.41*noise(t,2200,9400)*np.exp(-t/.037),.15)
    c.layer(.27*texture('burst',t,1.04,1.07,1050,7400)*np.exp(-t/.199),.22)
    for j,(f,k) in enumerate([(392,.40),(588,.37),(784,.35),(1176,.22),(1568,.18),(2352,.092)]):
        c.layer(k*osc(f+f*.08*np.exp(-t/.008)+2.3*np.cos(t*31+j))*np.exp(-t/(.22+.047*np.sin(j))),.13+.14*(-1)**j)
    # Pinpoints across the fading sun disc. Keep its afterglow out of the UI band.
    for j,at in enumerate([.076,.144,.216,.352,.403]):
        a=samples(.306)
        c.layer(.11*osc([2352,1568,3136,2352,1764][j]+4*np.sin(a*70))*edges(a,.014,.24)*np.exp(-a*10),(-1)**j*.26+.18,at)
    c.echo(.37,.26)
    yield c.master(-10.3)

def run():
    SFX.mkdir(exist_ok=True)
    info={}
    for key,make,starts in [('wind',wind,[-.89804,-.23283,0]),('stone',stone,[-.56830,-.29468,0]),('sun',sun,[-.59076,-.28520,0])]:
        seq=[]
        for phase,at,pcm in zip(('charge','release','resolve'),starts,make(),strict=True):
            name='trial-'+key+'-'+phase
            dest=SFX/(name+'.wav')
            assert np.isfinite(pcm).all() and abs(pcm).max()<.90
            sf.write(dest,pcm,SR,subtype='PCM_16')
            seq.append(dict(key=name,time=at,on_hit=phase=='resolve',duration=len(pcm)/SR,gain=.93))
        info[key]=seq
    (SFX/'cues.json').write_text(json.dumps(info,indent=2)+'\n')
    tracks=json.loads((ROOT/'tracks.js').read_text().split('=',1)[1])['game']
    for key,sounds in info.items():
        v=tracks[key]
        out=np.zeros((len(v['frames'])*735,2))
        for s in sounds:
            x,sr=sf.read(SFX/(s['key']+'.wav'))
            i=v['hit']*735+round(s['time']*SR)
            out[i:i+len(x)]+=x*s['gain']*.65
        sf.write(SCRATCH/(key+'.wav'),out,SR)

if __name__=='__main__':
    run()
