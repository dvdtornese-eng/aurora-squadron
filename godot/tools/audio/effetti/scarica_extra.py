"""Scarica i pochi file CC0 di Craig Smith / USC che servono oltre a quelli di scarica.py (giungla, campane, interruttori)."""
import os
LAVORO=os.environ.get('AURORA_AUDIO','/tmp/aurora-audio')  # cartella di lavoro: registrazioni, modelli, prove
import json, os, urllib.request, urllib.parse
D=LAVORO+'/src/usc'
VOGLIO={
 'SSE_Library_AMBIENCE':['Jungle background 1','Jungle background 2','Jungle background 4','Night time jungle'],
 'SSE_Library_BELLS':['time bells','Submarine signal bell','Glass bell','Todd AO train bell','Bell buoy'],
 'SSE_Library_ELECTRICITY':['switch','Switch'],
 'SSE_Library_MACHINES':['switch','Switch','telegraph','Telegraph','typewriter','Typewriter','generator','Generator'],
 'SSE_Library_CLOCKS':['lock'],
 'SSE_Library_RAIN':['Rain','rain'],
}
for i,chiavi in VOGLIO.items():
    m=json.load(urllib.request.urlopen('https://archive.org/metadata/'+i,timeout=60))
    lic=(m.get('metadata') or {}).get('licenseurl','')
    assert 'zero' in lic,(i,lic)
    for f in m['files']:
        n=f['name']
        if not n.lower().endswith('.wav') or not any(k in n for k in chiavi) or int(f['size'])>30e6: continue
        p=os.path.join(D,i,n.replace('/','__')); os.makedirs(os.path.dirname(p),exist_ok=True)
        if os.path.exists(p) and os.path.getsize(p)==int(f['size']): continue
        for _ in range(4):
            try:
                with urllib.request.urlopen(f'https://archive.org/download/{i}/'+urllib.parse.quote(n),timeout=90) as r: b=r.read()
                if len(b)==int(f['size']): open(p,'wb').write(b); print(i,n,lic,flush=True); break
            except Exception as e: print('riprovo',n,e)
