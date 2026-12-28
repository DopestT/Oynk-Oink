"""Render the original Oynkopolis score. No samples, network or runtime dependencies."""
import math
from pathlib import Path
import sys
import wave
import numpy as np

RATE = 24000
# Dorian night theme, minor industrial, swung alley, major sunrise, fanfare
CHARTS = [
    (112, 50, [0,2,3,5,7,9,10], [0,0,3,3,5,4,3,6], [4,6,7,9,8,7,4,3], 0.1),
    (124, 45, [0,2,3,5,7,8,10], [0,0,5,5,3,3,6,4], [0,4,7,2,4,3,1,6], 0),
    (118, 48, [0,2,3,5,7,9,10], [0,3,0,3,5,4,3,4], [7,6,4,2,1,3,4,6], 0.22),
    (140, 50, [0,2,4,5,7,9,11], [0,4,5,3,0,4,1,3], [2,4,7,9,11,8,7,4], 0),
    (104, 53, [0,2,4,5,7,9,11], [0,2,3,4,5,3,4,0], [0,2,4,7,8,9,11,14], 0.08),
]

def render(k, dest):
    bpm, root, scale, chords, hook, swing = CHARTS[k]
    grid = round(RATE * 15 / bpm)
    length = grid * 16 * 16
    rng = np.random.default_rng(k+19)
    audio = np.zeros((length, 2))
    def pitch(n):
        octaves, degree = divmod(n, 7)
        return 440*2**((root-69+octaves*12+scale[degree])/12)
    def note(step, span, degree, kind, gain, pan=0.):
        start = round((step + (swing if step%2==1 else 0))*grid)
        t = np.arange(int(span*grid))/RATE
        phase = math.tau*pitch(degree)*t
        tail = (len(t)-np.arange(len(t)))/RATE
        env = np.minimum(1, t/0.006)*np.minimum(1, tail/0.025)
        if kind=='bass':
            v = (np.sin(phase)+0.30*np.sin(2*phase)+0.16*np.sin(3*phase))*np.exp(-4*t)
        elif kind=='marimba':
            v = (np.sin(phase+1.3*np.sin(phase*2)*np.exp(-23*t))+0.16*np.sin(3*phase))*np.exp(-7*t)
        elif kind=='keys':
            v = (np.sin(phase)+0.42*np.sin(phase*1.003)+0.15*np.sin(2*phase))*np.exp(-4*t)
        elif kind=='pad':
            v = np.sin(phase+0.33*np.sin(phase*2+2*t))*np.minimum(t*5,1)*np.minimum(tail*3,1)
        elif kind=='kick':
            v = np.sin(math.tau*(54*t+4.1*(1-np.exp(-39*t))))*np.exp(-15*t)
        elif kind=='clap':
            v = (0.44*rng.normal(size=len(t))+0.32*np.sin(1160*t))*np.exp(-23*t)
        else:
            v = np.diff(rng.normal(size=len(t)+1))*np.exp(-54*t)
        ids = (start+np.arange(len(t)))%length
        block = (v*env*gain)[:,None]*np.sqrt([1-pan,1+pan])
        audio[ids] += block
        if kind in ['marimba','keys']:
            audio[(ids+3*grid)%length] += block[:,::-1]*0.205
            audio[(ids+6*grid)%length] += block*0.074
    for bar in range(16):
        chord = chords[bar%8]
        pos = 16*bar
        for idx,interval in enumerate([0,2,4,8]):
            n = chord+interval+(7 if chord+interval<5 else 0)
            note(pos,16.5,n,'pad',.036,[-.65,-.28,.36,.7][idx])
            for start in ([2,10] if k in [0,2] else [0,6,12]):
                note(pos+start,2.45,n,'keys',.057,-.28)
        for j, at in enumerate([0,3,6,10,12,14] if k in [1,3] else [0,6,8,11,14]):
            n = chord-7
            if j==3: n += 4
            if j==4 and bar%2: n += 7
            note(pos+at,2.8,n,'bass',.25)
        if bar%8!=7 or k==3:
            for at in ([0,4,8,12] if k in [1,3] else [0,6,10]):
                note(pos+at,2.5,0,'kick',.40)
            for at in [4,12]: note(pos+at,2,0,'clap',.24,.1)
            for at in range(0,16,2): note(pos+at,1,0,'hat',.048 if at%4 else .018,(-1)**(at//2)*.45)
        if bar in [3,7,11,15]:
            for at in [12,13,14,15]: note(pos+at,1,0,'clap',.065+(at-12)*.025)
        pattern = [[0,3,6,10,12],[2,6,8,11],[0,2,5,8,12,14],[2,6,12]][bar%4]
        for j,at in enumerate(pattern):
            degree = hook[(j+2*(bar%4))%8]+(2 if bar>=8 and bar%4==2 else 0)
            if j==0: degree=chord+4
            if bar==15 and at==12: degree=7
            if degree<5: degree+=7
            note(pos+at,4.6,degree,'marimba',.152 if j==0 else .122,.23)
            if bar>=8 and j%2==0: note(pos+at,2.4,degree-2,'keys',.046,-.52)
    audio = np.tanh(audio*1.46)
    audio *= 0.89/np.max(abs(audio))
    with wave.open(str(dest/f'track{k}.wav'),'wb') as player:
        player.setparams((2,2,RATE,0,'NONE','not compressed'))
        player.writeframes(np.rint(audio*32767).astype('<i2').tobytes())
    print(k,bpm,round(length/RATE,2),'s',round(20*np.log10(np.sqrt(np.mean(audio**2))),1),'dB RMS')

if __name__=='__main__':
    for number in range(len(CHARTS)): render(number,Path(sys.argv[1]))
