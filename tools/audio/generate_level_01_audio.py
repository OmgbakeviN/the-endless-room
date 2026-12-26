import numpy as np, wave
from pathlib import Path
from scipy.signal import butter,sosfilt
sr=22050
out=Path(__file__).resolve().parents[2]/'assets/audio/level_01'
out.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(1578)
def n(d): return int(sr*d)
def time(d): return np.arange(n(d))/sr
def noise(d,lo=100,hi=8000,periodic=False):
 x=rng.standard_normal(n(d))
 if periodic:
  f=np.fft.rfftfreq(len(x),1/sr);spec=np.fft.rfft(x)
  filt=(1-np.exp(-(f/max(lo,1))**4))*np.exp(-(f/hi)**4)
  x=np.fft.irfft(spec*filt,n=len(x))
 else:x=sosfilt(butter(2,[lo,hi],btype='bandpass',fs=sr,output='sos'),x)
 return x/(np.sqrt(np.mean(x*x))+1e-9)
def env(t,attack=.005,decay=.1):return np.minimum(1,t/attack)*np.exp(-t/decay)
def fade(x,d=.025):
 k=min(n(d),len(x)//2);x[:k]*=np.linspace(0,1,k);x[-k:]*=np.linspace(1,0,k);return x
def save(name,x,peak=.7,loop=False):
 x=np.asarray(x,dtype=float)
 if not loop:x=fade(x,.011)
 x=x/(max(np.max(np.abs(x)),1e-8))*peak
 with wave.open(str(out/(name+'.wav')),'wb') as w:
  w.setnchannels(1);w.setsampwidth(2);w.setframerate(sr);w.writeframes(np.int16(x*32767).tobytes())
def mix_at(x,y,start,circular=False):
 j=n(start)
 if circular:np.add.at(x,(np.arange(len(y))+j)%len(x),y)
 elif j<len(x):x[j:j+min(len(y),len(x)-j)]+=y[:len(x)-j]
# Seamless loop, drops rain on glass
d=18; t=time(d)
rain=.14*noise(d,550,6800,True)+.10*noise(d,160,1700,True)
rain*=.89+.11*np.sin(2*np.pi*t/d)
for _ in range(330):
 q=time(.07);drop=(noise(.07,1600,8500)*.12+np.sin(2*np.pi*rng.uniform(850,1800)*q)*.045)*env(q,.002,.012)
 mix_at(rain,drop*rng.uniform(.4,1.3),rng.uniform(0,d),True)
save('rain_window',rain,.66,True)
d=20;t=time(d);wind=noise(d,65,650,True)*(.55+.23*np.sin(2*np.pi*t/d)+.11*np.cos(4*np.pi*t/d+1.4))+.11*noise(d,650,1500,True)
save('wind_exterior',wind,.62,True)
d=8;t=time(d);hum=.8*np.sin(2*np.pi*50*t)+.34*np.sin(2*np.pi*100*t+.5)+.13*np.sin(2*np.pi*150*t)+.06*noise(d,80,950,True);hum*=.95+.05*np.sin(2*np.pi*t/d)
save('electric_hum',hum,.48,True)
d=12; t=time(d);room=noise(d,32,180,True)*.65+noise(d,160,430,True)*.22;save('room_tone',room,.52,True)
# ticking mechanical movement, precisely periodic 2s loop
def tick(f):
 t=time(.18);return (.50*noise(.18,1000,8200)+.22*np.sin(2*np.pi*f*t)+.12*np.sin(2*np.pi*f*1.69*t))*env(t,.001,.022)
for name,f in [('clock_mantel',1660),('clock_longcase',940)]:
 x=np.zeros(n(2));mix_at(x,tick(f),0);mix_at(x,tick(f*.78)*.85,1);save(name,x,.68,True)
# distinct player steps, heel-to-toe transients with wood resonances / cloth
for surf,count in [('wood',4),('rug',4),('corridor',4)]:
 for i in range(count):
  d=.36;t=time(d)
  if surf=='rug':
   x=(.45*noise(d,120,1000)+.12*noise(d,800,2800))*env(t,.012,.055)+.16*np.sin(2*np.pi*rng.uniform(70,100)*t)*env(t,.009,.052)
  else:
   f=rng.uniform(90,140)
   x=(.25*noise(d,120,3800)+.48*np.sin(2*np.pi*f*t)+.18*np.sin(2*np.pi*f*2.31*t))*env(t,.006,.045)
   x+=.08*noise(d,1200,5100)*env(t,.002,.018)
   if surf=='corridor':
    x+=.12*noise(d,600,3300)*env(t,.006,.09)
  j=.082+rng.uniform(-.015,.015);q=time(.15);toe=(.16*noise(.15,300,2400)+.11*np.sin(2*np.pi*150*q))*env(q,.009,.03)
  mix_at(x,toe,j)
  save(f'step_{surf}_{i+1}',x,.70 if surf!='rug' else .62)
# floorboard: irregular, short friction and subdued wood resonance
for k in range(3):
 d=.85;t=time(d);f=180+90*np.sin(t*5.4+k)+45*np.sin(t*22)
 phase=2*np.pi*np.cumsum(f)/sr
 x=(.3*np.sin(phase)+.11*np.sin(phase*2.4)+.22*noise(d,300,2500))*np.sin(np.pi*t/d)**2*(.6+.4*np.sin(t*28)**2)
 save(f'wood_creak_{k+1}',x,.52)
# doors: latch and woody hinge, with mechanical close sound and separate end latch
for opening in [True,False]:
 d=.65;t=time(d);f=165+60*np.sin(t*4.7+(0 if opening else 1.2))+17*np.sin(t*28)
 ph=2*np.pi*np.cumsum(f)/sr
 x=(.3*np.sin(ph)+.12*np.sin(ph*2.6)+.16*noise(d,300,2200))*np.sin(np.pi*t/d)**1.7
 q=time(.15);click=(.43*noise(.15,700,6900)+.19*np.sin(2*np.pi*430*q))*env(q,.001,.028);mix_at(x,click,.015)
 save('door_open' if opening else 'door_close',x,.78)
q=time(.24);latch=(.45*noise(.24,230,3500)+.38*np.sin(2*np.pi*94*q)+.1*np.sin(2*np.pi*326*q))*env(q,.002,.055);save('door_latch',latch,.74)
# paper rustle
d=.34;t=time(d);x=noise(d,380,7600)*(.2+.8*np.sin(t*33)**2)*np.sin(np.pi*t/d)**2;save('paper_note',x,.50)
# mechanical counter ratchet, only after decision (no anticipation)
def gear(d=.18):
 t=time(d);return (.55*noise(d,750,6500)+.26*np.sin(2*np.pi*685*t)+.16*np.sin(2*np.pi*1135*t))*env(t,.001,.034)
x=np.zeros(n(.49));mix_at(x,gear(),.01);mix_at(x,gear()*.78,.16);save('counter_up',x,.69)
x=np.zeros(n(.84))
for k in range(6):mix_at(x,gear()*(1-.045*k),.035+k*.09)
q=time(.22);mix_at(x,(.36*noise(.22,130,1800)+.47*np.sin(2*np.pi*92*q))*env(q,.004,.06),.62);save('counter_reset',x,.74)
x=np.zeros(n(1.35));mix_at(x,gear(),.02);mix_at(x,gear()*.8,.17)
q=time(1.05);bell=(.65*np.sin(2*np.pi*435*q)+.22*np.sin(2*np.pi*1105*q)+.1*np.sin(2*np.pi*1610*q))*env(q,.003,.28);mix_at(x,bell,.25);save('counter_complete',x,.68)
from generate_soft_steps import generate_soft_steps
generate_soft_steps(out)
print(len(list(out.glob('*.wav'))),'original mono WAV effects')
from generate_horror_audio import generate as generate_horror
generate_horror(out)
