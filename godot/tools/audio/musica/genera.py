"""Generazione musicale con ACE-Step 1.5 XL turbo su CPU (bf16/AMX). Uso: genera.py lavori.json
Ogni lavoro: out, prompt, dur, bpm, key, seed; facoltativi guida (wav 48k), forza (0..1, quanto segue la guida), rumore (0..1: parte dalla guida sporcata)."""
import os
LAVORO=os.environ.get('AURORA_AUDIO','/tmp/aurora-audio')  # cartella di lavoro: registrazioni, modelli, prove
import json,sys,time,os,torch,soundfile as sf,numpy as np,logging
logging.disable(logging.WARNING); torch.set_num_threads(int(os.environ.get('FILI',4)))
from diffusers import AceStepPipeline
from diffusers.pipelines.ace_step.modeling_ace_step import AceStepAudioTokenizer,AceStepAudioTokenDetokenizer
t0=time.time(); P=LAVORO+'/modelli/xl-turbo'; bf=torch.bfloat16
pipe=AceStepPipeline.from_pretrained(P,torch_dtype=bf,audio_tokenizer=AceStepAudioTokenizer.from_pretrained(P+'/audio_tokenizer',torch_dtype=bf),
  audio_token_detokenizer=AceStepAudioTokenDetokenizer.from_pretrained(P+'/audio_token_detokenizer',torch_dtype=bf))
pipe.vae.to(torch.float32); pipe.set_progress_bar_config(disable=True)
_codifica=pipe.vae.encode
class Latenti:
    def __init__(s,m): s.m=m
    def mode(s): return s.m
    def sample(s,generator=None): return s.m
class Uscita:
    def __init__(s,m): s.latent_dist=Latenti(m)
def codifica(x,*a,L=400,C=40,H=1920,**k):
    # anche la codifica della guida va a pezzi: intera occupa diversi GB
    T=x.shape[-1]//H; o=[]
    for i in range(0,T,L):
        a0,b0=max(0,i-C),min(T,i+L+C); o.append(_codifica(x[...,a0*H:b0*H]).latent_dist.mode()[...,i-a0:min(T,i+L)-a0].clone())
    return Uscita(torch.cat(o,-1))
pipe.vae.encode=codifica
def tempi(s=3.0,n=8):
    t=torch.linspace(1,0,n+1)[:-1]; return (s*t/(1+(s-1)*t)).tolist()
def decodifica(z,L=400,C=40):
    # a pezzi di 16 s con 1,6 s di contorno: stesso risultato (rete convoluzionale), molta meno memoria
    o=[]; T=z.shape[-1]
    for i in range(0,T,L):
        a,b=max(0,i-C),min(T,i+L+C); y=pipe.vae.decode(z[...,a:b]).sample[0]; h=y.shape[-1]//(b-a); o.append(y[:,(i-a)*h:(min(T,i+L)-a)*h].numpy().copy())
    return np.concatenate(o,1)
for j in json.load(open(sys.argv[1])):
    if os.path.exists(j['out']): continue
    t=time.time(); g=torch.Generator().manual_seed(j.get('seed',1)); k={}
    if j.get('guida'):
        x,sr=sf.read(j['guida'],always_2d=True,dtype='float32'); assert sr==48000; n=int(j['dur']*sr); x=np.pad(x,((0,max(0,n-len(x))),(0,0)))[:n]
        k=dict(task_type='cover',src_audio=torch.from_numpy(x.T.copy()),audio_cover_strength=j.get('forza',1.0))
        if j.get('rumore'):
            with torch.inference_mode(): z=pipe.vae.encode(k['src_audio'][None]).latent_dist.mode().transpose(1,2)
            tt=[q for q in tempi() if q<=j['rumore']+1e-6]; q=tt[0]
            k['latents']=((1-q)*z+q*torch.randn(z.shape,generator=g)).to(bf); k['timesteps']=tt
    lat=pipe(prompt=j['prompt'],lyrics='[Instrumental]',audio_duration=j['dur'],bpm=j.get('bpm'),keyscale=j.get('key'),timesignature='4',guidance_scale=1.0,
      num_inference_steps=j.get('passi',8),generator=g,output_type='latent',**k).audios
    t1=time.time()
    with torch.inference_mode(): a=decodifica(lat.float().transpose(1,2))
    a=a/max(1,np.abs(a).max()/.97); os.makedirs(os.path.dirname(j['out']),exist_ok=True); sf.write(j['out'],a.T,48000,subtype='PCM_24')
    print(j['out'].split('/')[-1],'dit',round(t1-t),'vae',round(time.time()-t1),flush=True)
