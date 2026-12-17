# Original 16-second music-box loop. Store locally so no third-party audio host is required.
import array, math, wave, pathlib
dest = pathlib.Path(__file__).resolve().parent.parent/'uniapp-qiqi/static/audio/bgm.wav'
dest.parent.mkdir(exist_ok=True)
rate=22050
song=[(48,55,64,67,72),(43,55,62,71,67),(45,52,60,64,72),(41,53,60,69,67),
      (48,55,64,72,76),(43,50,62,74,71),(41,48,60,69,65),(43,55,62,67,71)]
audio=[0.0]*(16*rate)
for bar,notes in enumerate(song):
    for offset, note, amp in zip([0,.5,.95,.05,1.45],notes,[.11,.065,.07,.095,.055]):
        base=int(rate*(bar*2+offset))
        freq=440*2**((note-69)/12)
        for i in range(3*rate):
            t=i/rate
            phase=2*math.pi*freq*t
            envelope=min(1,t/.028)*math.exp(-2.4*t)*min(1,(3-t)/.2)
            audio[(base+i)%len(audio)] += amp*envelope*(math.sin(phase)+.19*math.sin(2*phase)+.08*math.sin(3*phase))
with wave.open(str(dest),'wb') as f:
    f.setparams((1,2,rate,0,'NONE','not compressed'))
    f.writeframes(array.array('h',[round(a*32767) for a in audio]).tobytes())
