import os
LAVORO=os.environ.get('AURORA_AUDIO','/tmp/aurora-audio')  # cartella di lavoro: registrazioni, modelli, prove
import json,urllib.request,urllib.parse,os,sys,concurrent.futures as cf
D=LAVORO+'/src/usc'
ITEMS='''GOLD_TAPE_04_Aircraft-WWII_Fighters GOLD_TAPE_33_Explosions_and_War SSE_Library_GUNS SSE_Library_EXPLOSIONS SSE_Library_AIRCRAFT Red_Library_Guns_Machine Red_Library_Guns_Artillery Red_Library_Explosions Red_Library_Aircraft_Props SSE_Library_BULLETS SSE_Library_DESTRUCTION SSE_Library_METAL SSE_Library_SWOOSHES SSE_Library_WATER SSE_Library_WEAPONS SSE_Library_ALARMS SSE_Library_BEEPS SSE_Library_COMMUNICATIONS SSE_Library_WEATHER SSE_Library_WIND SSE_Library_BOATS SSE_Library_MECHANICAL SSE_Library_FIRE SSE_Library_HORNS GOLD_TAPE_44_Sirens GOLD_TAPE_46_Thunderstorm_Rain GOLD_TAPE_43_Seismic_Effects GOLD_TAPE_05_06_Aircraft-2_Engine_Props Red_Library_Impacts Red_Library_Sirens SSE_Library_DOORS SSE_Library_OBJECTS'''.split()
def meta(i):
    for _ in range(4):
        try: return i,json.load(urllib.request.urlopen('https://archive.org/metadata/'+i,timeout=50))
        except Exception as e: err=e
    return i,{'files':[],'err':str(err)}
jobs=[]
with cf.ThreadPoolExecutor(8) as ex:
    for i,m in ex.map(meta,ITEMS):
        lic=(m.get('metadata')or{}).get('licenseurl','?')
        w=[f for f in m['files'] if f['name'].lower().endswith('.wav')]
        print(i,lic,len(w),round(sum(int(f['size']) for f in w)/1e6),flush=True)
        assert 'zero' in lic or lic=='?',(i,lic)
        jobs+=[(int(f['size']),i,f['name']) for f in w]
jobs=[j for j in jobs if j[0]<26e6]
def get(j):
    s,i,n=j; p=os.path.join(D,i,n.replace('/','__')); os.makedirs(os.path.dirname(p),exist_ok=True)
    if os.path.exists(p) and os.path.getsize(p)==s: return 0
    for _ in range(5):
        try:
            with urllib.request.urlopen(f'https://archive.org/download/{i}/'+urllib.parse.quote(n),timeout=90) as r: b=r.read()
            if len(b)==s: open(p,'wb').write(b); return s
        except Exception: pass
    print('PERSO',i,n,flush=True); return 0
with cf.ThreadPoolExecutor(8) as ex: tot=sum(ex.map(get,jobs))
print('FATTO',len(jobs),tot//10**6,'MB')
