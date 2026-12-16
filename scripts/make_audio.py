"""Synthesize the pier soundscape from scratch. Requires numpy, scipy and ffmpeg with libvorbis."""
from pathlib import Path
import subprocess
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

OUT = Path(__file__).resolve().parents[1] / 'game' / 'audio'
OUT.mkdir(parents=True, exist_ok=True)
SR = 44100
rng = np.random.default_rng(170619)
u = rng.uniform
tau = np.pi * 2
def clock(duration):
    return np.arange(round(SR * duration)) / SR
def noise(t, lo, hi):
    f = butter(2, (lo, hi), btype='bandpass', fs=SR, output='sos')
    a = sosfilt(f, rng.standard_normal(t.size))
    return a / max(a.std(), 1e-10)
def gate(t, attack, decay):
    return -np.expm1(-t / attack) * np.exp(-t / decay)
def pan(mono, x=0.0):
    # Constant power, including when summed to mono.
    a = (x+1) * np.pi / 4
    return np.column_stack((mono * np.cos(a), mono * np.sin(a)))
def put(mix, time, voice, x=0.0):
    i = int(SR * time)
    if i >= len(mix):
        return
    v = voice if voice.ndim == 2 else pan(voice, x)
    n = min(len(mix)-i, len(v))
    mix[i:i+n] += v[:n]
def space(a, amount, tail):
    # Early returns off walls and piles, followed by diffuse water reflections.
    t = clock(tail)
    for ch in range(2):
        ir = noise(t, 90, 4300)*np.exp(-6*t/tail)*(t > .051)
        ir *= amount / np.linalg.norm(ir)
        for dt, scale in ((.019,.73),(.048,.6),(.102,.29)):
            ir[int((dt+u(-.004,.004))*SR)] += amount*scale
        a[:,ch] += fftconvolve(a[:,ch], ir)[:len(a)]
    return a
def save(name, mix, peak, rms=None, overlap=0):
    if overlap:
        n = round(overlap * SR)
        # The last crossfade sample precedes the first retained sample in the source.
        a = np.linspace(0,np.pi/2,n)[:,None]
        mix[-n:] = mix[-n:]*np.cos(a)+mix[:n]*np.sin(a)
        mix = mix[n:]
    else:
        n = min(round(.069*SR),len(mix)//7)
        mix[-n:] *= np.linspace(1,0,n)[:,None]
        mix[:22] *= np.linspace(0,1,22)[:,None]
    mix -= mix.mean(axis=0)
    gain = peak / np.abs(mix).max()
    if rms:
        gain = min(gain, rms/np.sqrt(np.mean(mix*mix)))
    mix *= gain
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(SR),'-ac','2',
        '-i','pipe:0','-c:a','libvorbis','-q:a','5',str(OUT/(name+'.ogg'))],
        input=mix.astype('<f4').tobytes(),check=True)
    print(f'{name:14} {len(mix)/SR:6.2f} seconds',flush=True)
def droplet(scale, hard):
    # A tiny splash, a rising bubble resonance, a weak substrate resonance.
    life = u(.006,.024)*scale
    t = clock(.006+4.0*life)
    f = u(560,2650)/scale
    slap = rng.standard_normal(len(t))
    slap = .5*slap + .34*np.roll(slap,1) + .16*np.roll(slap,2)
    splash = slap * gate(t,.00027,life*.44)
    bubble = np.sin(tau*f*t*(1+.062*t/life)) * gate(t,.00065,life*.62)
    return splash + bubble*u(.065,.24) + hard*np.sin(tau*u(245,790)*t)*gate(t,.0004,life)
def rain():
    t = clock(19.7)
    wind = .89+.074*np.sin(.8*t)+.041*np.cos(1.72*t)+.038*np.cos(.33*t)
    out = np.zeros((t.size,2))
    for lo,hi,v in [(140,620,.112),(530,1900,.132),(1720,5350,.151),(4850,11500,.089)]:
        center = noise(t,lo,hi)
        for ch in (0,1):
            out[:,ch] += v*wind*(.57*center+.82*noise(t,lo,hi))
    for count, low, high, level in [(5200,.48,1.01,.37),(1120,.79,1.42,.68),(119,1.16,1.9,.95)]:
        for dt in u(.01,t[-1],count):
            v = droplet(u(low,high),u(.06,.2))*level*u(.33,1.22)
            put(out,dt,v,u(-.98,.98))
    # Occasional big drops breaking free of the eaves on the left.
    for dt in (1.6,2.1,4.89,8.26,8.41,10.23,13.61,15.48,18.9):
        put(out,dt,droplet(u(1.5,2.2),.32)*1.75,u(-.86,-.4))
    save('rain',out,.186,.025,2.4)
def water():
    t = clock(27.9)
    out = np.zeros((t.size,2))
    bass = noise(t,37,141)
    for ch in (0,1):
        out[:,ch] = .137*bass+.108*noise(t,57,297)+.057*noise(t,191,1046)
    # The swell, slap and receding froth have different attack and decay times.
    for dt in np.arange(.08,27.0,1.47):
        start = dt+u(0,.64)
        x = u(-.88,.88)
        d = u(2.2,4.12)
        v = clock(d)
        swell = noise(v,67,274)*gate(v,.17,d*.27)
        rush = noise(v,207,1100)*gate(v,.29,d*.22)
        fizz = noise(v,820,3970)*gate(v,.063,d*.159)
        vol = u(.6,1.04)
        put(out,start,vol*(swell*.83+rush*.51+fizz*.19),x)
        put(out,start+.14,vol*.19*rush,-x)
        for offset in rng.exponential(.43,66):
            put(out,start+offset,droplet(u(1.4,2.83),.09)*vol*u(.15,.46),np.clip(x+u(-.25,.25),-.99,.99))
    save('tide',out,.192,.029,3.7)
def step(index):
    out = np.zeros((len(clock(.67)),2))
    root = u(82,114)
    for j,dt in enumerate([.005,u(.079,.113)]):
        t = clock(.435)
        thud = np.zeros(t.size)
        for mult,weight,decay in [(1,.85,.071),(1.89,.51,.047),(3.26,.31,.04),(5.14,.14,.033),(7.44,.12,.022)]:
            f = root*mult*u(.975,1.033)
            thud += weight*np.sin(tau*f*(t-.22*t*t))*gate(t,.0016,decay)
        thud += .67*noise(t,75,470)*gate(t,.0009,.034)+.37*noise(t,440,2300)*gate(t,.0004,.014)
        thud += .115*noise(t,1790,6350)*gate(t,.0011,.028)
        put(out,dt,thud*(1 if j==0 else .51),0)
    for dt in rng.exponential(.058,37)+.016:
        put(out,dt,.22*droplet(u(.7,1.81),.014),u(-.48,.48))
    t = clock(.234)
    put(out,.128,.123*noise(t,850,4820)*gate(t,.015,.036))
    space(out,.14,.419)
    save(f'boot_{index}',out,.32)
def creak():
    out = np.zeros((len(clock(3.8)),2))
    for dt,f0,d in ((.1,138,.621),(.73,173,.327),(1.43,119,.75)):
        t = clock(d)
        f = f0*(1+.097*np.sin(6*t)+.021*np.sin(67*t)+.011*noise(t,3,12))
        phase = tau*np.cumsum(f)/SR
        voice = .28*noise(t,137,712)
        for j in (1,2,3,5,8):
            voice += np.sin(j*phase+u(0,tau))/j**.72
        pulse = .66+.27*np.sin(phase*.13)+.094*noise(t,4,23)
        put(out,dt,pulse*voice*gate(t,.097,d*.28)*np.sin(np.pi*t/d),.54)
    space(out,.34,1.31)
    save('timber',out,.121)
def clicks():
    for switch in [False,True]:
        out = np.zeros((len(clock(.57 if switch else .27)),2))
        for dt,weight in ([(.004,.49),(.078,1),(.111,.24)] if switch else [(.004,.98),(.039,.41)]):
            t = clock(.128)
            f = u(306,430) if switch else u(627,730)
            snap = noise(t,581,5809)*gate(t,.00018,.008)
            for k,d in ((1,.022),(2.3,.015),(3.81,.006)):
                snap += np.sin(tau*k*f*t)*gate(t,.00021,d)/k**.57
            put(out,dt,weight*snap)
        if switch:
            t = clock(.285)
            put(out,.091,.49*noise(t,84,420)*gate(t,.001,.042))
            put(out,.094,.057*noise(t,6701,9968)*gate(t,.004,.041))
        space(out,.138,.224)
        save('switch' if switch else 'click',out,.266 if switch else .189)
def bell(t,f):
    out = 0
    for ratio,v,d in ((.502,.43,1.2),(1,.89,1.04),(1.193,.213,.83),(1.502,.34,.721),
                      (2.015,.53,.494),(2.69,.21,.332),(3.018,.126,.207),(4.179,.138,.132)):
        out += v*(np.sin(tau*t*f*ratio)+.42*np.sin(tau*t*(f*ratio+1.98)))*gate(t,.001,d)
    return out+.17*noise(t,453,4936)*gate(t,.00043,.018)
def signals():
    t = clock(2.5)
    out = pan(bell(t,880),-.098)
    space(out,.26,1.245)
    save('chime',out,.179)
    t = clock(6.64)
    out = np.zeros((len(t),2))
    put(out,.013,bell(clock(5),440),.22)
    put(out,.417,bell(clock(5),440)*.57,.22)
    # Slight detuning and a slow pressure change in a distant two-note marine horn.
    v = clock(4.16)
    for freq,side in ((110,-.34),(164.505,-.16)):
        f = freq*(1-.024*np.exp(-v/.155)+.0019*np.sin(3.91*v)+.00071*noise(v,.87,3.28))
        ph = tau*np.cumsum(f)/SR
        horn = sum(w*np.sin(k*ph) for k,w in enumerate([0,1,.52,.229,.097,.041,.013]))
        env = (1-np.exp(-v/.173))/(1+np.exp((v-2.158)/.101))
        voice = (horn+.046*noise(v,82,511))*env
        put(out,.956,voice,side)
        put(out,1.294,voice*.196,-side)
    space(out,.31,2.39)
    save('harbor_bell',out,.352)
if __name__=='__main__':
    rain()
    water()
    for i in range(4):step(i)
    creak()
    clicks()
    signals()
