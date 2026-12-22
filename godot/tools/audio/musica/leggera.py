"""Le musiche leggere della versione web (assets/audio/musica_web/), rifatte dai FLAC generati e non dagli Ogg gia' compressi.
Uso: leggera.py [brano...]   Serve oggenc (vorbis-tools): ffmpeg non accetta qualita' sotto zero.
Che cosa cambia rispetto a monta.py:
- 32 kHz e qualita' appena sotto zero: li' Vorbis cambia tabelle e con un quarto di bit in meno il disturbo che si sente non cresce;
- il lato dello stereo e' un po' piu' stretto: dal telefono non si nota, e il codec ha piu' bit per il resto;
- i teatri durano 32 battute (ABAB), le percussioni 16 (AB) e in mono: ogni strato gira per conto suo e resta sugli stessi accordi;
- in fondo a ogni ciclo c'e' CODA secondi del suo inizio: il browser la sfuma sull'attacco, e la cucitura non scatta."""
import json,os,subprocess,sys,numpy as np,soundfile as sf
from scipy import signal
import monta,brani
from monta import SR,LAVORO,PROGETTO
D=os.environ.get('MUSICA_WEB',PROGETTO+'/assets/audio/musica_web'); os.makedirs(D,exist_ok=True)
FREQ=32000; QUALITA='-0.01'; LATO=.7; CODA=.05
def scrivi(nome,x,ciclo,mono):
    m,s=(x[:,0]+x[:,1])/2,(x[:,0]-x[:,1])/2*LATO; y=m[:,None] if mono else np.stack([m+s,m-s],1); n=round(len(y)*FREQ/SR); c=round(CODA*FREQ)
    if ciclo: k=SR; y=signal.resample_poly(np.concatenate([y[-k:],y,y[:k]]),320,441,axis=0)[FREQ:FREQ+n+c]   # la coda riprende l'inizio
    else: y=signal.resample_poly(y,320,441,axis=0)
    w,o=f'/tmp/{nome}_web.wav',f'{D}/{nome}.ogg'; sf.write(w,y,FREQ,subtype='PCM_24'); subprocess.run(['oggenc','-Q','--serial','1','-q',QUALITA,'-o',o,w],check=True); os.remove(w)
    open(o+'.import','w').write('[remap]\n\nimporter="keep"\n')   # il file resta com'e': lo legge il browser
    assert sf.info(o).frames==len(y),nome; return os.path.getsize(o),len(y)/FREQ-(CODA if ciclo else 0)
def brano(nome,js):
    bpm=js[0]['bpm']; teatro=nome.startswith('teatro'); ciclo=nome not in monta.UNA_VOLTA; battute=min(32,js[0]['battute']) if ciclo else 0; peso={}; strati=[]
    for j in js:
        y,*_=monta.strato(j,round(battute*SR*240/bpm)); peso[j['strato']],durata=scrivi(f"{nome}_{j['strato']}",y,ciclo,False); strati.append(j['strato'])
    if teatro:
        t=brani.TEATRI[nome]; n=int(nome[-2:]); from ritmo import rendi
        z=monta.finitura(rendi(t[0],bpm,16,monta.FIG.get(n,'marcia'),seme=n,forma=[('A',8,2),('B',8,3)]),monta.VOL['ritmo'],True); peso['ritmo'],_=scrivi(nome+'_ritmo',z,True,True); strati.append('ritmo')
    print(nome,{k:round(v/1000) for k,v in peso.items()},'kB',flush=True)
    return nome,dict(bpm=bpm,battute=battute or round(durata*bpm/240,3),strati=[s for s in('base','ritmo','eroico') if s in strati],ciclo=ciclo,durata=round(durata,6),coda=CODA if ciclo else 0)
if __name__=='__main__':
    B={}; [B.setdefault(j['nome'],[]).append(j) for j in json.load(open(LAVORO+'/lavori.json'))]; F=D+'/musica.json'; M=json.load(open(F)) if os.path.exists(F) else {}
    from concurrent.futures import ProcessPoolExecutor as PP
    with PP(4) as ex: M.update(ex.map(brano,*zip(*[(n,js) for n,js in B.items() if not sys.argv[1:] or n in sys.argv[1:]])))
    json.dump({k:M[k] for k in B if k in M},open(F,'w'),indent='\t',ensure_ascii=False); print(round(sum(os.path.getsize(D+'/'+f) for f in os.listdir(D) if f.endswith('.ogg'))/1e6,2),'MB')
