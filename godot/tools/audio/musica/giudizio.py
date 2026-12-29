"""Voto estetico (Meta Audiobox Aesthetics, solo come misura interna) e fedelta' alla guida (cromagramma, attacchi)."""
import os
LAVORO=os.environ.get('AURORA_AUDIO','/tmp/aurora-audio')  # cartella di lavoro: registrazioni, modelli, prove
import sys,json,numpy as np,soundfile as sf,torch,librosa
from audiobox_aesthetics.model.aes import AesMultiOutput
from safetensors.torch import load_file
torch.set_num_threads(4)
cfg=json.load(open(LAVORO+'/modelli/aes/config.json')); sd=load_file(LAVORO+'/modelli/aes/model.safetensors')
m=AesMultiOutput(**{k:v for k,v in cfg.items()}); r=m.load_state_dict(sd,strict=False); assert not r.missing_keys,r
m.eval()
def voto(f):
    x,sr=sf.read(f,always_2d=True,dtype='float32'); y=librosa.resample(x.mean(1),orig_sr=sr,target_sr=16000); n=160000; o=[]
    for i in range(0,max(1,len(y)-n//2),n*2 if len(y)>n*6 else n):
        s=np.pad(y[i:i+n],(0,max(0,n-len(y[i:i+n]))))
        with torch.inference_mode(): p=m({'wav':torch.from_numpy(s)[None,None],'mask':torch.ones(1,1,n,dtype=torch.bool)})
        o.append([float(p[k])*cfg['target_transform'][k]['std']+cfg['target_transform'][k]['mean'] for k in('PQ','CE','CU','PC')])
    return np.mean(o,0)
def crom(f):
    x,sr=sf.read(f,always_2d=True,dtype='float32'); y=librosa.resample(x.mean(1),orig_sr=sr,target_sr=22050)
    return librosa.feature.chroma_cqt(y=y,sr=22050,hop_length=2048),librosa.onset.onset_strength(y=y,sr=22050,hop_length=512)
if __name__=='__main__':
    a=sys.argv[1:]; g=None
    if a[0]=='-g': g=crom(a[1]); a=a[2:]
    for f in a:
        v=voto(f); s=f"{f.split('/')[-1]:28s} qualita {v[0]:.2f} piacere {v[1]:.2f} uso {v[2]:.2f} compless {v[3]:.2f}"
        if g:
            c=crom(f); n=min(c[0].shape[1],g[0].shape[1]); A=c[0][:,:n]-c[0][:,:n].mean(0);B=g[0][:,:n]-g[0][:,:n].mean(0)
            q=(A*B).sum(0)/np.sqrt((A**2).sum(0)*(B**2).sum(0)+1e-9); n=min(len(c[1]),len(g[1])); o1=c[1][:n]-c[1][:n].mean();o2=g[1][:n]-g[1][:n].mean()
            L=range(-12,13); cc=[np.corrcoef(np.roll(o1,k),o2)[0,1] for k in L]; i=int(np.argmax(cc))
            s+=f" | armonia {np.median(q):.2f} attacchi {cc[i]:.2f} sfasam {-L[i]*512/22.05:.0f}ms"
        print(s,flush=True)
