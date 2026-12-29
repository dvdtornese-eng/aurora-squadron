"""Scarica i pochi file CC0 di Craig Smith / USC che servono oltre a quelli di scarica.py: giungla, campane, interruttori,
e le voci dei capitoli (mostri, insetti, elettricità, dischi volanti).

La raccolta di fantascienza contiene anche suoni di film e telefilm famosi: quelli non si prendono, licenza o non licenza (vedi FILM)."""
import os
LAVORO=os.environ.get('AURORA_AUDIO','/tmp/aurora-audio')  # cartella di lavoro: registrazioni, modelli, prove
import json, os, urllib.request, urllib.parse
D=LAVORO+'/src/usc'
VOGLIO={
 'SSE_Library_AMBIENCE':['Jungle background 1','Jungle background 2','Jungle background 4','Night time jungle'],
 'SSE_Library_BELLS':['time bells','Submarine signal bell','Glass bell','Todd AO train bell','Bell buoy'],
 'SSE_Library_ELECTRICITY':['switch','Switch','arcing','electrical arcs','Tesla','space gun','sparks','lightning explosions'],
 'GOLD_TAPE_32_Electricity':['Discharge','Sparks','Buzz','Force Field','Arc Welding'],
 'SSE_Library_MACHINES':['switch','Switch','telegraph','Telegraph','typewriter','Typewriter','generator','Generator'],
 'SSE_Library_CLOCKS':['lock'],
 'SSE_Library_RAIN':['Rain','rain'],
 'SSE_Library_CREATURES':['alligator','Alligator','Mastodon','mastodon','beast','Dragon','dragon','monster','Monster','Panther','big cat','Elephant','mosquitos','tree groans','scream','wings','Mutant','Werewolf'],
 'SSE_Library_ANIMALS':['Bees','Mosquito','Lion','Panther','cat fight','Wolf','Pig','pig','boar'],
 'Red_Library_Animals_Misc':['Buzzing','Roar','Fantasy','Growling','Elephant','Crickets and Flies','Wall of Crickets','Frog'],
 'SSE_Library_SCIFI':['Flying saucer','Alien','Angry buzz','force field','space whine','Power drone','vacuum cleaners','low frequency thump','Classic s','Classic e','Fireball','overload','rocket crashes','laser','Laser','ray gun','Ray gun','gun','robot','Robot'],
 'SSE_Library_MAGIC':['ghost','Genie','Descending'],
 'SSE_Library_LIQUID_MUD':['Oil'],
 'SSE_Library_GEOTHERMAL':['lava'],
 'SSE_Library_ROCKS':['stone'],
 'SSE_Library_MOTORS':['generator','turbines','bearing'],
}
FILM=('Star Trek','War of the Worlds','Sinbad','2010','Magneto','Flash Gordon','Dune','Star Wars','Battlestar')
for i,chiavi in VOGLIO.items():
    m=json.load(urllib.request.urlopen('https://archive.org/metadata/'+i,timeout=60))
    lic=(m.get('metadata') or {}).get('licenseurl','')
    assert 'zero' in lic,(i,lic)
    for f in m['files']:
        n=f['name']
        if not n.lower().endswith('.wav') or not any(k in n for k in chiavi) or any(k in n for k in FILM) or int(f['size'])>30e6: continue
        p=os.path.join(D,i,n.replace('/','__')); os.makedirs(os.path.dirname(p),exist_ok=True)
        if os.path.exists(p) and os.path.getsize(p)==int(f['size']): continue
        for _ in range(4):
            try:
                with urllib.request.urlopen(f'https://archive.org/download/{i}/'+urllib.parse.quote(n),timeout=90) as r: b=r.read()
                if len(b)==int(f['size']): open(p,'wb').write(b); print(i,n,lic,flush=True); break
            except Exception as e: print('riprovo',n,e)
