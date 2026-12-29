import os
LAVORO=os.environ.get('AURORA_AUDIO','/tmp/aurora-audio')  # cartella di lavoro: registrazioni, modelli, prove
import torch
from safetensors.torch import load_file
from diffusers.pipelines.ace_step.modeling_ace_step import AceStepAudioTokenizer,AceStepAudioTokenDetokenizer
sd={k:v for k,v in load_file(LAVORO+'/modelli/orig/4.safetensors').items() if k.startswith(('tokenizer.','detokenizer.'))}
R=[('self_attn.q_proj','self_attn.to_q'),('self_attn.k_proj','self_attn.to_k'),('self_attn.v_proj','self_attn.to_v'),('self_attn.o_proj','self_attn.to_out.0'),('self_attn.q_norm','self_attn.norm_q'),('self_attn.k_norm','self_attn.norm_k')]
for C,p,o in((AceStepAudioTokenizer,'tokenizer.','audio_tokenizer'),(AceStepAudioTokenDetokenizer,'detokenizer.','audio_token_detokenizer')):
    m=C(); d={}
    for k,v in sd.items():
        if k.startswith(p):
            k=k[len(p):]
            for a,b in R: k=k.replace(a,b)
            d[k]=v.to(torch.float32)
    r=m.load_state_dict(d,strict=False); print(o,'mancano',r.missing_keys,'in piu',r.unexpected_keys)
    m.save_pretrained(LAVORO+'/modelli/xl-turbo/'+o)
