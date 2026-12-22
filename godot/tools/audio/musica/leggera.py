"""Le musiche leggere della versione web (assets/audio/musica_web/), rifatte dagli originali e non dagli Ogg già compressi.
Uso: leggera.py [brano...]   Serve oggenc (vorbis-tools): ffmpeg non accetta qualità sotto zero.
Che cosa cambia rispetto a monta.py:
- 32 kHz e qualità appena sotto zero: lì Vorbis cambia tabelle e con un quarto di bit in meno il disturbo che si sente non cresce;
- il lato dello stereo è un po' più stretto: dal telefono non si nota, e il codec ha più bit per il resto;
- in fondo a ogni ciclo c'è CODA secondi del suo inizio: il browser la sfuma sull'attacco, e la cucitura non scatta."""
import os,subprocess,sys,numpy as np,soundfile as sf
from scipy import signal
import monta,brani
from monta import SR,PROGETTO
D=os.environ.get('MUSICA_WEB',PROGETTO+'/assets/audio/musica_web')
FREQ=32000; QUALITA='-0.01'; LATO=.7; CODA=.05
def scrivi(nome,x,ciclo):
    m,s=(x[:,0]+x[:,1])/2,(x[:,0]-x[:,1])/2*LATO; y=np.stack([m+s,m-s],1); n=round(len(y)*FREQ/SR); c=round(CODA*FREQ)
    if ciclo: k=SR; y=signal.resample_poly(np.concatenate([y[-k:],y,y[:k]]),320,441,axis=0)[FREQ:FREQ+n+c]   # la coda riprende l'inizio
    else: y=signal.resample_poly(y,320,441,axis=0)
    w,o=f'/tmp/{nome}_web.wav',f'{D}/{nome}.ogg'; sf.write(w,y,FREQ,subtype='PCM_24'); subprocess.run(['oggenc','-Q','--serial','1','-q',QUALITA,'-o',o,w],check=True); os.remove(w)
    open(o+'.import','w').write('[remap]\n\nimporter="keep"\n')   # il file resta com'è: lo legge il browser
    assert sf.info(o).frames==len(y),nome; return os.path.getsize(o),len(y)/FREQ-(CODA if ciclo else 0)
def fai(nome):
    y,voce=monta.brano(nome,False); ciclo=voce['ciclo']; peso,durata=scrivi(f'{nome}_base',y,ciclo)
    print(f'{nome:14s}',round(peso/1000),'kB',flush=True); return nome,dict(voce,durata=round(durata,6),coda=CODA if ciclo else 0)
if __name__=='__main__':
    from concurrent.futures import ProcessPoolExecutor as PP
    os.makedirs(D,exist_ok=True); L=[n for n in brani.NOMI if (not sys.argv[1:] or n in sys.argv[1:]) and os.path.exists(brani.sorgente(n))]
    with PP(int(os.environ.get('FILI',4))) as ex: monta.indice(D,dict(ex.map(fai,L)))
    print(round(sum(os.path.getsize(D+'/'+f) for f in os.listdir(D) if f.endswith('.ogg'))/1e6,2),'MB')
