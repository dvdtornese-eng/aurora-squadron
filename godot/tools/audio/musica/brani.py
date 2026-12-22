"""Elenco delle musiche del gioco: da dove viene ogni brano e come si taglia.
Uso: brani.py scarica   prende gli originali e li mette in AURORA_AUDIO/brani/
     brani.py crediti   riscrive la sezione «Musica» di assets/audio/CREDITI.md
Quasi tutti sono brani già pubblicati dai loro autori con una licenza che permette di venderli dentro un gioco, modificarli e ripubblicarli
(CC BY 4.0 o CC0, letta sul sito dell'autore il 22/12/2026). Prima di aggiungerne uno si controlla la licenza sulla sua pagina: niente NC, ND
o licenze che vietano di ridistribuire il file. Un nome nuovo va anche nei crediti del gioco (scripts/ui/credits_screen.gd).
GENERATI sono i brani suonati da ACE-Step 1.5 (genera.py), con il metodo della sua skill `acestep-songwriting`."""
import json,os,re,subprocess,sys
from urllib.parse import quote
LAVORO=os.environ.get('AURORA_AUDIO','/tmp/aurora-audio')  # cartella di lavoro: registrazioni, modelli, prove
PROGETTO=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../..'))
BY='CC BY 4.0'
def macleod(titolo,bpm,isrc,**k): return dict(titolo=titolo,autore='Kevin MacLeod (incompetech.com)',licenza=BY,bpm=bpm,pagina=f'https://incompetech.com/music/royalty-free/index.html?isrc={isrc}',
    url='https://incompetech.com/music/royalty-free/mp3-royaltyfree/'+quote(k.pop('file',titolo+'.mp3')),**k)
def shaw(titolo,bpm,file,genere,**k): return dict(titolo=titolo,autore='Jason Shaw (audionautix.com)',licenza=BY,bpm=bpm,pagina=f'https://audionautix.com/free-music/{genere}',url=f'https://audionautix.com/Music/{file}.mp3',**k)
# da: secondi da cui cominciare a cercare il giro (o a tagliare, per quelli senza ciclo); a: dove smettere
BRANI={
 'teatro_01':macleod('Surf Shimmy',170,'USUAN1700018'),
 'boss_predoni':macleod('District Four',176,'USUAN1600039'),
 'menu':macleod('Aces High',102,'USUAN1100763'),
 'hangar':macleod('Funk Game Loop',104,'USUAN1100839'),
 'teatro_02':macleod('Hotrock',128,'USUAN1100201'),
 'teatro_03':shaw('Marathon Man',96,'MarathonMan','rock'),
 'teatro_12':shaw('Bustin Loose',145,'BustinLoose','rock'),
 'boss_mutanti':macleod('Mistake the Getaway',141,'USUAN1100699'),
 'teatro_04':shaw('Ectoplasm',112,'Ectoplasm','pop-funk'),
 'teatro_05':macleod('World Vice',134,'USUAN1100649'),
 'teatro_06':macleod('Spy Groove',115,'USUAN1100372'),
 'teatro_13':macleod('Laser Groove',140,'USUAN1700017'),
 'boss_macchine':shaw('Hard Bounce',145,'HardBounce','rock'),
 'teatro_07':macleod('Robo-Western',124,'USUAN1100675'),
 'teatro_08':macleod('Hot Pursuit',122,'USUAN1700084'),
 'teatro_09':dict(titolo='Brute Force',autore='vitalezzz (opengameart.org)',licenza='CC0 1.0',bpm=110,pagina='https://opengameart.org/content/brute-force',url='https://opengameart.org/sites/default/files/brute_force_loop.mp3'),
 'teatro_14':macleod('Fantasia Fantasia',118,'USUAN1800006'),
 'boss_alieni':shaw('Hi Fi Brutality',140,'HiFiBrutality','hard-rock'),
 'teatro_11':macleod('Obliteration',140,'USUAN1700042'),
 'teatro_15':macleod('Disco con Tutti',115,'USUAN1200091'),
 'boss_octopus':macleod('Clash Defiant',170,'USUAN1600003'),
 'teatro_20':macleod('Curse of the Scarab',190,'USUAN1600014',da=70),
 'finale':shaw('Groovy Baby',120,'GroovyBaby','pop-funk'),
 'allarme':macleod('Gustav Sting',132,'USUAN1100529'),
 'vittoria':macleod('The Curtain Rises',112,'USUAN1500011',da=16.4),
 'sconfitta':macleod('Greta Sting',66,'USUAN1100530'),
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
    return f'{LAVORO}/gen/{nome}.flac' if nome in GENERATI else f'{LAVORO}/brani/{nome}.'+BRANI[nome]['url'].rsplit('.',1)[1]
def testo(nome):
    """Le sezioni nel formato che ACE-Step si aspetta."""
    a,b,c=GENERATI[nome]['sezioni']; return f'[Instrumental]\n\n[Intro - {a}]\n\n[Verse - {b}]\n\n[Chorus - {c}]\n\n[Verse - {b}]\n\n[Chorus - {c}]\n\n[Solo]\n\n[Chorus - {c}]'
def lavori(seme=1):
    return [dict(nome=n,out=sorgente(n),prompt=g['descrizione'],testo=testo(n),dur=g['dur'],bpm=g['bpm'],key=g['tono'],seed=seme) for n,g in GENERATI.items()]
def scarica():
    os.makedirs(f'{LAVORO}/brani',exist_ok=True)
    for n,b in BRANI.items():
        o=sorgente(n)
        if not os.path.exists(o): subprocess.run(['curl','-fsSL','-A','Mozilla/5.0','-o',o,b['url']],check=True); print(n,os.path.getsize(o)//1000,'kB',flush=True)
def crediti():
    F=PROGETTO+'/assets/audio/CREDITI.md'; r=['## Musica','','I brani sono stati accorciati, chiusi in ciclo e portati alla stessa sonorità: gli originali interi sono alle pagine indicate.',
        'Testo delle licenze: CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ · CC0 1.0 https://creativecommons.org/publicdomain/zero/1.0/','','| Nel gioco | Titolo | Autore | Licenza | Pagina |','|---|---|---|---|---|']
    for n in NOMI:
        if n in BRANI: b=BRANI[n]; r.append(f"| `{n}` | «{b['titolo']}» | {b['autore']} | {b['licenza']} | {b['pagina']} |")
        else: r.append(f"| `{n}` | «{GENERATI[n]['titolo']}» | Generato con ACE-Step 1.5 (licenza MIT) da una descrizione del progetto | del progetto | https://github.com/ace-step/ACE-Step-1.5 |")
    r+=['','I brani generati sono contenuto realizzato con intelligenza artificiale: Steam chiede di dichiararlo nel questionario dei contenuti `[DA VERIFICARE]` al momento della scheda.','']
    t=open(F).read(); t=re.sub(r'## Musica\n.*?(?=\n## |\Z)',lambda m:'\n'.join(r),t,flags=re.S); open(F,'w').write(t)
if __name__=='__main__':
    c=sys.argv[1] if len(sys.argv)>1 else ''
    if c=='scarica': scarica()
    elif c=='crediti': crediti()
    elif c=='lavori': json.dump(lavori(*[int(s) for s in sys.argv[2:3]]),open(LAVORO+'/lavori.json','w'),indent=1)
    else: sys.exit(__doc__)
