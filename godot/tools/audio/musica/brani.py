"""Elenco delle musiche del gioco: da dove viene ogni brano e come si taglia.
Uso: brani.py scarica   prende gli originali e li mette in AURORA_AUDIO/brani/
     brani.py crediti   riscrive la sezione «Musica» di assets/audio/CREDITI.md
Quasi tutti sono brani già pubblicati dai loro autori con una licenza che permette di venderli dentro un gioco, modificarli e ripubblicarli
(CC0, letta sulla pagina di ogni brano il 29/12/2026). Prima di aggiungerne uno si controlla la licenza sulla sua pagina: solo CC0, senza
voci né pezzi di opere altrui. Un nome nuovo va anche nei crediti del gioco (scripts/ui/credits_screen.gd).
GENERATI sono i brani suonati da ACE-Step 1.5 (genera.py), con il metodo della sua skill `acestep-songwriting`."""
import json,os,re,subprocess,sys,zipfile
from urllib.parse import quote
LAVORO=os.environ.get('AURORA_AUDIO','/tmp/aurora-audio')  # cartella di lavoro: registrazioni, modelli, prove
PROGETTO=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../..'))
CC0='CC0 1.0'
def fma(titolo,autore,bpm,pagina,file,**k): return dict(titolo=titolo,autore=f'{autore} (freemusicarchive.org)',licenza=CC0,bpm=bpm,pagina='https://freemusicarchive.org/music/'+pagina,
    url=f'https://files.freemusicarchive.org/storage-freemusicarchive-org/tracks/{file}.mp3',**k)
def bartmann(titolo,bpm,pagina,file,**k): return fma(titolo,'John Bartmann',bpm,'John_Bartmann/'+pagina,file,**k)
def oga(titolo,autore,bpm,pagina,file,**k): return dict(titolo=titolo,autore=f'{autore} (opengameart.org)',licenza=CC0,bpm=bpm,pagina='https://opengameart.org/content/'+pagina,url='https://opengameart.org/sites/default/files/'+quote(file),**k)
# bpm: il tempo del brano finito. svelto: quante volte va più veloce dell'originale, senza cambiare tono. da: secondi (già accelerati) da cui
# cominciare a cercare il giro, o a tagliare per quelli senza ciclo; a: dove smettere. dentro: il file da prendere se l'indirizzo è uno zip.
BRANI={
 'teatro_01':dict(titolo='Ghost Surf Rock',autore='Loyalty Freak Music (loyaltyfreakmusic.com)',licenza=CC0,bpm=180,pagina='https://loyaltyfreakmusic.com/music/witchy-batty-spooky-halloween-in-september/',
    url='https://loyaltyfreakmusic.com/wp-content/uploads/2020/09/Loyalty-Freak-Music-WITCHY-BATTY-SPOOKY-HALLOWEEN-IN-SEPTEMBER-.zip',dentro='Ghost Surf Rock.mp3',da=10),
 'boss_predoni':oga('Heavy Boss Battle 1','MintoDog',200,'heavy-boss-battle-1','heavy_boss_battle_1_bpm200.ogg'),
 'menu':bartmann("Let's Hit The Bar Fridge",120,'sounds-like-a-dad-band/lets-hit-the-bar-fridge/','AbXflfaNLcAdXOCAjikrXS831jLozAa6mippdQjb',svelto=1.05),
 'hangar':bartmann('Bad Sexy Dad Vibes',101,'sounds-like-a-dad-band/bad-sexy-dad-vibes/','7le6bBTtCPiCME5elIEhGvLfap5x7z2L2BnMGba4'),
 'teatro_02':oga('Wednesday Night','Zane Little Music',140,'wednesday-night-funk-fusion','wednesday_night.ogg'),
 'teatro_03':oga('Action Track','LushoGames',123,'action-track','actionTrack_0.mp3',svelto=1.08),
 'teatro_12':oga('Bravery Run','MintoDog',170,'bravery-run','bravery_run_bpm170.flac'),
 'boss_mutanti':oga('Urban Battle','MintoDog',146,'urban-battle','urban_battle_bpm135_0.ogg',svelto=1.08),
 'teatro_04':oga('Vintage Menu','iamoneabe',120,'vintage-menu','vintage_menu.mp3'),
 'teatro_05':oga('A Flawless Getaway','vitalezzz',136.5,'a-flawless-getaway','a_flawless_getaway.flac',svelto=1.05),
 'teatro_06':bartmann('Disturbing Odor',114,'sounds-like-a-dad-band/disturbing-odor/','dbcQMMxAqQSi1G6m0gSIvcIZk42Uq2Au72CwqHLZ',svelto=1.15),
 'teatro_13':oga('Let the Games Begin','section31',140.4,'let-the-games-begin-0','S31-Let the Games Begin.ogg',svelto=1.08),
 'boss_macchine':oga('Heavy Battle 2','MintoDog',185,'heavy-battle-2','heavy_battle_2_bpm185_0.ogg'),
 'teatro_07':oga('Spaghetti Western','Spring Spring',140,'spaghetti-western','spagetti western_0.ogg'),
 'teatro_08':oga('Chase!','Wolfgang_',150,'chase','Chase.ogg'),
 'teatro_09':dict(titolo='Brute Force',autore='vitalezzz (opengameart.org)',licenza=CC0,bpm=110,pagina='https://opengameart.org/content/brute-force',url='https://opengameart.org/sites/default/files/brute_force_loop.mp3'),
 'teatro_14':oga('Rhythm Garden','congusbongus',122,'rhythm-garden','rhythm_garden_0.ogg',svelto=1.05),
 'boss_alieni':oga('Fight for Better Future','nene',163,'fight-for-better-future-rockmetal','fight_for_better_future.wav',svelto=1.05),
 'teatro_11':oga('Space Boss Battle','MintoDog',175,'space-boss-battle','space_boss_battle_bpm175_0.ogg'),
 'teatro_15':oga('Urban Theme','MintoDog',115,'urban-theme','urban_theme_bpm115_0.ogg'),
 'boss_octopus':oga('Determined Pursuit','Emma_MA',166.4,'determined-pursuit-epic-orchestra-loop','determined_pursuit_loop.wav',svelto=1.04),
 'teatro_20':oga('Outrunners','OOG37',176,'outrunners','outrunners.mp3',svelto=1.1),
 'finale':bartmann('Afro Sax Freakout',122,'audio-drama-soundtracks-album-four/afro-sax-freakout-1/','jzXrDnFi3dmyZGk471tq62xcue10RnkvqApG7bP9',da=176,a=246),
 'allarme':oga('Dramatic Boss Encounter','cynicmusic',128,'dramatic-boss-encounter','Heavy Concept A Bass Master.wav'),
 'vittoria':oga('Funky Victory Loop','Archonic',120,'funky-victory-loop','funky-victory-loop_0.mp3'),
 'sconfitta':bartmann('Sad Dad',78,'sounds-like-a-dad-band/sad-dad/','vOYHaGio70uRbFjldoeUn25DOLuSxoMTBhUbLWMW',da=221),
}
GENERATI={
 'teatro_10':dict(titolo='Alien Shore',bpm=130,dur=92,tono='E minor',sezioni=('bubbly moog bass','cosmic funk groove','gliding synth melody'),
  descrizione='Funky 90s Japanese arcade game music, instrumental jazz fusion, slap bass groove, punchy brass section hits, funky electric guitar, tight live drums, '
   'cosmic p-funk synthesizers, gliding alien synth lead, bubbly moog bass, strange alien shore, wondrous and weird, bright crisp mix, polished studio production'),
}
UNA_VOLTA=('allarme','vittoria','sconfitta')  # senza ciclo
NOMI=['teatro_01','boss_predoni','menu','hangar','teatro_02','teatro_03','teatro_12','boss_mutanti','teatro_04','teatro_05','teatro_06','teatro_13','boss_macchine','teatro_07','teatro_08','teatro_09',
    'teatro_14','boss_alieni','teatro_10','teatro_11','teatro_15','boss_octopus','teatro_20','finale','allarme','vittoria','sconfitta']
def voce(nome): return BRANI.get(nome) or GENERATI[nome]
def sorgente(nome):
    return f'{LAVORO}/gen/{nome}.flac' if nome in GENERATI else f'{LAVORO}/brani/{nome}.'+(BRANI[nome].get('dentro') or BRANI[nome]['url']).rsplit('.',1)[1]
def testo(nome):
    """Le sezioni nel formato che ACE-Step si aspetta."""
    a,b,c=GENERATI[nome]['sezioni']; return f'[Instrumental]\n\n[Intro - {a}]\n\n[Verse - {b}]\n\n[Chorus - {c}]\n\n[Verse - {b}]\n\n[Chorus - {c}]\n\n[Solo]\n\n[Chorus - {c}]'
def lavori(seme=1):
    return [dict(nome=n,out=sorgente(n),prompt=g['descrizione'],testo=testo(n),dur=g['dur'],bpm=g['bpm'],key=g['tono'],seed=seme) for n,g in GENERATI.items()]
def scarica():
    os.makedirs(f'{LAVORO}/brani',exist_ok=True)
    for n,b in BRANI.items():
        o=sorgente(n)
        if os.path.exists(o): continue
        arrivo=o+'.parte'; subprocess.run(['curl','-fsSL','-A','Mozilla/5.0','-o',arrivo,b['url']],check=True)
        if 'dentro' in b:      # uno solo dei file dell'archivio, qualunque sia la sua cartella
            with zipfile.ZipFile(arrivo) as z: open(o,'wb').write(z.read(next(f for f in z.namelist() if f.endswith(b['dentro']))))
            os.remove(arrivo)
        else: os.rename(arrivo,o)
        print(n,os.path.getsize(o)//1000,'kB',flush=True)
def crediti():
    F=PROGETTO+'/assets/audio/CREDITI.md'; r=['## Musica','','I brani sono stati accorciati, chiusi in ciclo, portati alla stessa sonorità e in qualche caso resi più veloci: gli originali interi sono alle pagine indicate.',
        'Testo della licenza CC0 1.0: https://creativecommons.org/publicdomain/zero/1.0/','','| Nel gioco | Titolo | Autore | Licenza | Pagina |','|---|---|---|---|---|']
    for n in NOMI:
        if n in BRANI: b=BRANI[n]; r.append(f"| `{n}` | «{b['titolo']}» | {b['autore']} | {b['licenza']} | {b['pagina']} |")
        else: r.append(f"| `{n}` | «{GENERATI[n]['titolo']}» | Generato con ACE-Step 1.5 (licenza MIT) da una descrizione del progetto | del progetto | https://github.com/ace-step/ACE-Step-1.5 |")
    r+=['','I brani generati sono contenuto realizzato con intelligenza artificiale: alcuni negozi chiedono di dichiararlo.','']
    t=open(F).read(); t=re.sub(r'## Musica\n.*?(?=\n## |\Z)',lambda m:'\n'.join(r),t,flags=re.S); open(F,'w').write(t)
if __name__=='__main__':
    c=sys.argv[1] if len(sys.argv)>1 else ''
    if c=='scarica': scarica()
    elif c=='crediti': crediti()
    elif c=='lavori': json.dump(lavori(*[int(s) for s in sys.argv[2:3]]),open(LAVORO+'/lavori.json','w'),indent=1)
    else: sys.exit(__doc__)
