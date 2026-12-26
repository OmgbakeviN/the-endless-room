"""Original procedural horror and gentle door assets; no external recordings."""
from pathlib import Path
import numpy as np
from scipy.signal import butter,sosfilt
import wave
SR=22050
def generate(out):
 out=Path(out); out.mkdir(parents=True,exist_ok=True)
 rng=np.random.default_rng(78912)
 def t(d):return np.arange(int(SR*d))/SR
 def noise(d,lo,hi):
  x=sosfilt(butter(2,[lo,hi],btype='bandpass',fs=SR,output='sos'),rng.normal(size=len(t(d))))
  return x/(np.std(x)+1e-9)
 def envelope(q,d,a=.06):return np.minimum(1,q/a)*np.minimum(1,(d-q)/.12)*np.exp(-q/d)
 def save(name,x,peak):
  x=x.copy(); k=min(220,len(x)//2);x[:k]*=np.linspace(0,1,k);x[-k:]*=np.linspace(1,0,k)
  x*=peak/max(abs(x).max(),1e-8)
  with wave.open(str(out/(name+'.wav')),'wb') as f:
   f.setparams((1,2,SR,0,'NONE','not compressed'));f.writeframes(np.int16(x*32767).tobytes())
 for name,d in [('door_open',.65),('door_close',.65),('door_latch',.20)]:
  q=t(d); e=np.sin(np.pi*q/d)**2
  x=(noise(d,65,420)*.42+noise(d,270,1250)*.13)*e
  if name!='door_latch': x+=.06*np.sin(2*np.pi*np.cumsum(125+18*np.sin(q*5))/SR)*e
  save(name,x,.24 if name!='door_latch' else .17)
 for name,d in [('breath',3.3),('whisper',2.7),('cry',3.8),('hum',4.2),('drag',2.5),('knock',1.8),('sting',.85),('glass',.7),('door_rattle',1.3),('phone',2.6),('gramophone',6.0),('laugh',2.1)]:
  q=t(d)
  if name=='phone':
   x=(np.sin(q*2*np.pi*410)+.35*np.sin(q*2*np.pi*635))*np.sin(q*2*np.pi*16)**2*(np.sin(q*2*np.pi*.85)>.0)*np.sin(np.pi*q/d)**.5
  elif name=='gramophone':
   melody=[220,261.63,293.66,246.94,196,220,164.81,196]
   f=np.array([melody[min(7,int(i/.75))] for i in q]); f*=1+.018*np.sin(q*2*np.pi*2.1)
   ph=2*np.pi*np.cumsum(f)/SR
   x=(np.sin(ph)+.35*np.sin(2*ph)+.12*noise(d,500,2700))*np.exp(-(q%.75)*2.1)*np.sin(np.pi*q/d)**.6
  elif name=='laugh':
   f=220+40*np.sin(q*8);ph=2*np.pi*np.cumsum(f)/SR
   x=(np.sin(ph)+.2*noise(d,200,1800))*np.sin(q*10)**6*np.sin(np.pi*q/d)**2
  elif name=='breath': x=noise(d,130,1100)*np.sin(np.pi*q/d)**2*(.25+.75*np.sin(q*2.8)**2)
  elif name=='whisper': x=(noise(d,250,2400)*.55+noise(d,1800,4200)*.15)*np.sin(np.pi*q/d)**1.2*(.18+.82*np.sin(q*9.7)**4)
  elif name in ('cry','hum'):
   f=(190 if name=='cry' else 130)+24*np.sin(q*4.3)+3*np.sin(q*29)
   ph=2*np.pi*np.cumsum(f)/SR;x=(np.sin(ph)+.24*np.sin(ph*2)+.1*noise(d,180,1600))*np.sin(np.pi*q/d)**2*(.4+.6*np.sin(q*3)**2)
  elif name in ('knock','door_rattle'):
   x=np.zeros_like(q)
   for start in ([.15,.57,1.05] if name=='knock' else [.1,.32,.51,.83]):
    p=t(.20);i=int(start*SR);x[i:i+len(p)]+=(noise(.20,70,620)*.7+np.sin(2*np.pi*94*p)*.2)*np.minimum(1,p/.015)*np.exp(-p/.048)
  elif name=='drag':x=noise(d,100,850)*np.sin(np.pi*q/d)**2*(.5+.5*np.sin(q*8)**2)
  elif name=='glass':x=(noise(d,350,2700)*.6+np.sin(q*2*np.pi*420)*.12)*envelope(q,d,.025)
  else:
   f=180+420*np.exp(-q*4);ph=2*np.pi*np.cumsum(f)/SR
   x=(noise(d,130,2800)*.5+np.sin(ph)*.25+np.sin(ph*1.42)*.15)*envelope(q,d,.025)
  save('horror_'+name,x,.55 if name=='sting' else .35)
if __name__=='__main__':generate(Path(__file__).resolve().parents[2]/'assets/audio/level_01')
