"""Scarica risorse CC0 da Poly Haven. Uso: python3 polyhaven.py modello ID ... | tex ID ...   (in $SCENARI/ph, altrimenti ~/scenari/ph)"""
import json,sys,os,urllib.request,concurrent.futures as cf
PH=os.path.join(os.environ.get('SCENARI', os.path.expanduser('~/scenari')),'ph')
def get(u,p):
    if os.path.exists(p) and os.path.getsize(p)>0:return p
    os.makedirs(os.path.dirname(p),exist_ok=True)
    r=urllib.request.Request(u,headers={'User-Agent':'asset-fetch/1.0'})
    open(p,'wb').write(urllib.request.urlopen(r,timeout=120).read());return p
def files(i):return json.loads(urllib.request.urlopen(urllib.request.Request(f'https://api.polyhaven.com/files/{i}',headers={'User-Agent':'asset-fetch/1.0'}),timeout=60).read())
def modello(i,res='1k',base=PH):
    f=files(i)['blend'][res]['blend'];d=f'{base}/{i}'
    jobs=[(f['url'],f'{d}/{i}.blend')]+[(v['url'],f'{d}/{k}') for k,v in f.get('include',{}).items()]
    with cf.ThreadPoolExecutor(8) as ex:list(ex.map(lambda a:get(*a),jobs))
    return f'{d}/{i}.blend'
def tex(i,res='1k',base=PH):
    f=files(i);o={}
    for k in('Diffuse','nor_gl','Displacement','AO','Rough'):
        if k in f and res in f[k]:
            e=f[k][res];fm='jpg' if 'jpg' in e else 'png';o[k]=get(e[fm]['url'],f'{base}/tex_{i}/{k}.{fm}')
    return o
if __name__=='__main__':
    for i in sys.argv[2:]:
        try:print(i,(modello if sys.argv[1]=='modello' else tex)(i))
        except Exception as e:print('ERRORE',i,e)
