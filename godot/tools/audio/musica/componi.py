"""Partitura guida dai temi originali di Aurora Squadron: temi.json -> MIDI -> wav (fluidsynth, MuseScore General, MIT).
La forma e' divisa in sezioni; ogni sezione ha parte (A/B), battute e intensita' 0..3."""
import json,re,random,subprocess,os,mido
T=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'temi.json'))); SF='/usr/share/sounds/sf2/MuseScore_General_Full.sf2'
NN=dict(C=0,D=2,E=4,F=5,G=7,A=9,B=11)
def nota(s):
    if s=='R': return 0
    m=re.match(r'([A-G])([#b]?)(\d)$',s); return NN[m[1]]+{'#':1,'b':-1,'':0}[m[2]]+12*(int(m[3])+1)
def mel(t):
    out=[]
    for bar in t.split('|'):
        p=0;ev=[]
        for tok in bar.split():
            n,l=tok.split(':'); ev.append((p,nota(n),int(l))); p+=int(l)
        out.append(ev)
    return out
def acc(t):
    r=[]
    for c in t.split():
        m=re.match(r'([A-G])([#b]?)(m?)(\+?)',c); b=(NN[m[1]]+{'#':1,'b':-1,'':0}[m[2]])%12
        r.append((b,3 if m[3] else 4,8 if m[4] else 7))
    return r
FORMA=[('A',8,1),('A',8,2),('B',8,3),('A',8,1),('B',8,2),('A',8,3)]
def midi(tema,bpm,trasp=0,forma=FORMA,stile='marcia',seme=1,coda=1,pre=1,solo=None,fuori='/tmp/x.mid'):
    R=random.Random(seme); t=T[tema]; P={'A':(acc(t['A']),mel(t['a'])),'B':(acc(t['B']),mel(t['b']))}
    TK=120 # tick per sedicesimo
    prog=dict(viol=48,arco=44,bassi=43,corni=60,trombe=56,tromboni=57,coro=52,timp=47,taiko=116,legni=71,flauto=73,arpa=46,archi2=49)
    can={k:i if i<9 else i+1 for i,k in enumerate(prog)}; ev=[]
    def on(k,st,n,l,v):
        n=int(n); a=int(st*TK+R.uniform(0,6)); b=int(max(a+20,(st+l)*TK-10)); v=max(1,min(127,int(v+R.uniform(-5,5))))
        c=can.get(k,9)
        if solo and k not in solo: return
        ev.append((a,1,mido.Message('note_on',channel=c,note=n,velocity=v))); ev.append((b,0,mido.Message('note_off',channel=c,note=n)))
    dr=lambda st,n,v:on('drum',st,n,1,v)
    MELC=['legni','corni','archi','flauto','corni']; ns=len(forma); u=forma[-1]
    giro=[(ns-1,u[0],u[1]-1,u[1],u[2])]*pre+[(si,p,b,nb,I) for si,(p,nb,I) in enumerate(forma) for b in range(nb)]+[(0,forma[0][0],b,forma[0][1],forma[0][2]) for b in range(coda)]
    for bar,(si,p,b,nb,I) in enumerate(giro):
        ch,ml=P[p]
        if True:
            r,q3,q5=ch[b%8]; r=(r+trasp)%12; B=bar*16; S=lambda x:B+x
            lo=36+r if r<8 else 24+r; tr=[60+r if r<6 else 48+r]; tr+=[tr[0]+q3,tr[0]+q5]
            # bassi
            if I==1:
                on('bassi',S(0),lo,8,70); on('bassi',S(8),lo,8,62); on('archi2',S(0),tr[0],16,48); on('archi2',S(0),tr[1],16,48); on('archi2',S(0),tr[2],16,48)
                for x in range(0,16,2): on('arco',S(x),tr[[0,1,2,1][x//2%4]],1.3,54+8*(x%8==0))
            else:
                pat=[0,3,4,6,8,11,12,14] if stile=='galoppo' else [0,2,4,6,8,10,12,14]
                for x in pat: on('bassi',S(x),lo,1.6,84+14*(x%8==0)); on('tromboni',S(x),lo+12,1.2,62+20*(x%8==0)) if I==3 or x%4==0 else None
                for x in range(16): on('viol',S(x),tr[[0,2,1,2][x%4]]+12,.8,58+16*(x%4==0)+8*I)
                for n in tr: on('archi2',S(0),n,16,56+8*I)
                if I==3:
                    for n in tr: on('coro',S(0),n,15.5,84); on('corni',S(0),n-12 if n>64 else n,15,74)
            # melodia (senza il primo giro calmo: resta il motivo ai legni)
            for a,n,l in ml[b%8]:
                if not n: continue
                n+=trasp
                if I==1:
                    k=MELC[si%5]; k={'archi':'viol'}.get(k,k); on(k,S(a),n-12 if k!='flauto' else n,l*.97,82)
                elif I==2: on('corni',S(a),n-12,l*.95,104); on('viol',S(a),n,l*.95,84)
                else: on('trombe',S(a),n-12 if n>80 else n-12,l*.93,116); on('corni',S(a),n-12,l*.95,112); on('viol',S(a),n,l*.95,96)
            # percussioni
            if I==1:
                if b%2==0: on('timp',S(0),lo+0,3,60)
                if b==nb-1:
                    for x in range(8,16): dr(S(x),38,30+8*(x-8)); on('timp',S(x),lo,1,40+7*(x-8))
            else:
                for x,v in ((0,118),(6,84),(8,104),(14,90)): on('taiko',S(x),48,2,v)
                on('timp',S(0),lo,2,104); on('timp',S(8),lo+(7 if lo+7<54 else -5),2,92)
                sn=[0,3,4,6,8,10,11,12,14,15] if stile!='galoppo' else [4,7,12,14,15]
                for x in sn: dr(S(x),38,(92 if x%8==4 else 58)+6*I)
                if I==3:
                    for x in range(0,16,4): dr(S(x),36,108)
                if b==0: dr(S(0),49,112)
                if b==4 and I==3: dr(S(0),57,100)
                if b==nb-1:
                    for x in range(8,16): dr(S(x),38,62+7*(x-8)); on('taiko',S(x),48,1,72+5*(x-8))
    m=mido.MidiFile(ticks_per_beat=TK*4); tk=mido.MidiTrack(); m.tracks.append(tk); tk.append(mido.MetaMessage('set_tempo',tempo=mido.bpm2tempo(bpm)))
    vol=dict(viol=92,arco=88,bassi=104,corni=112,trombe=96,tromboni=88,coro=84,timp=112,taiko=118,legni=100,flauto=90,arpa=84,archi2=80); pan=dict(viol=40,arco=50,bassi=88,corni=44,trombe=78,tromboni=86,coro=64,timp=60,taiko=66,legni=58,archi2=76)
    for k,c in can.items(): tk+= [mido.Message('program_change',channel=c,program=prog[k]),mido.Message('control_change',channel=c,control=7,value=vol[k]),mido.Message('control_change',channel=c,control=10,value=pan.get(k,64))]
    tk+=[mido.Message('control_change',channel=9,control=0,value=0),mido.Message('program_change',channel=9,program=48),mido.Message('control_change',channel=9,control=7,value=104)]
    t0=0
    for a,_,msg in sorted(ev,key=lambda e:(e[0],e[1])): tk.append(msg.copy(time=a-t0)); t0=a
    m.save(fuori); return len(giro)*240/bpm
def rendi(mid,wav): subprocess.run(['fluidsynth','-ni','-q','-g','0.35','-r','48000','-o','synth.reverb.active=1','-o','synth.reverb.room-size=0.75','-o','synth.reverb.level=0.5','-F',wav,SF,mid],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
