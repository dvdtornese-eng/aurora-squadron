"""Tutti i brani di Aurora Squadron: tema, tempo, tonalita', stile e descrizione per ACE-Step."""
import os
LAVORO=os.environ.get('AURORA_AUDIO','/tmp/aurora-audio')  # cartella di lavoro: registrazioni, modelli, prove
import json,os,sys; from componi import midi,rendi
G=LAVORO+'/guide'; O=LAVORO+'/gen'
CAL=[('A',8,1),('B',8,1),('A',8,1),('B',8,1),('A',8,1)]; BAT=[('A',8,2),('B',8,3),('A',8,3),('B',8,3),('A',8,2)]
def forme(nome):
    # dal teatro 4 in poi ciclo di 32 battute (ABAB): un minuto circa, meno memoria sul web
    return (CAL,BAT) if nome in('teatro_01','teatro_02','teatro_03') else (CAL[:4],BAT[:3]+[('B',8,2)])
FINE=", full symphony orchestra recorded in a large scoring stage, wide stereo, polished blockbuster film score mix, World War II Pacific 1942, instrumental, no vocals"
C="restrained, suspenseful, spacious, soft dynamics, no drum kit, "; E="epic, powerful, relentless, huge cinematic percussion with taiko, timpani and field snare, "
# brano: tema, bpm, tonalita, stile, calma, battaglia
TEATRI={
'teatro_01':('sky',132,'A minor','marcia',"noble naval adventure over a bright coral sea, solo french horn and oboe melody, pulsing staccato strings, harp","heroic naval air battle theme, soaring french horns and trumpets melody, driving string ostinato"),
'teatro_02':('jungle',122,'A minor','galoppo',"tropical jungle flight, breathy wooden flutes and alto flute melody, marimba, low hand drums, rainforest tension, pizzicato strings","jungle air battle, tribal log drums and taiko, wooden flutes doubled by horns, aggressive low brass, driving strings"),
'teatro_03':('march',126,'G minor','marcia',"solemn military march before dawn, muted trumpet call and clarinet melody, soft field snare, low strings","triumphant dark military march, full brass section melody, marching snare drums, cymbal crashes, the decisive carrier battle"),
'teatro_04':('glacier',116,'D minor','marcia',"icy northern fog and cold ocean, high sustained violins, celesta and glockenspiel, solo cello melody","storm over frozen islands, icy tremolo strings, bold horns melody, anvil and taiko hits, cold and majestic"),
'teatro_05':('surf',128,'A minor','galoppo',"marines landing at sunrise, clarinet and solo trumpet melody, gentle galloping strings, warm hope","amphibious landing assault, galloping strings and trombones, brave trumpet melody, courageous and urgent"),
'teatro_06':('peak',142,'E minor','marcia',"searching the open ocean for the enemy fleet, pizzicato and staccato strings, bassoon and flute melody, ticking pulse","fast carrier duel in the sky, virtuosic racing strings, stabbing brass, trumpets melody, breathless dogfight"),
'teatro_07':('dune',134,'D minor','galoppo',"night watch at a jungle airfield, low woodwinds, solo viola melody, distant drums, uneasy","desperate defence of an airfield, pounding toms and taiko, fierce horns melody, snarling trombones"),
'teatro_08':('tempest',144,'F# minor','galoppo',"dark storm clouds gathering over the sea, swirling strings, harp glissandi, english horn melody","violent thunderstorm sea battle, swirling string runs, roaring brass, wordless choir, thunderous percussion"),
'teatro_09':('neon',108,'C minor','marcia',"night stealth mission, dark pulsing low strings, muted horns, solo bass clarinet melody, deep sub pulse, moonlit sea","night naval convoy attack, dark hybrid orchestral, heavy low brass ostinato, ominous horns melody, massive slow drums"),
'teatro_10':('canyon',130,'E minor','marcia',"low flight along a jungle river, exotic phrygian mood, solo oboe melody, hand percussion, plucked strings","ground attack along the coast, phrygian brass melody, war drums, chopping strings, gritty and brutal"),
'teatro_11':('abyss',138,'C minor','galoppo',"the night before the final battle, solemn male choir humming, solo cello melody, tolling bell, low strings","final decisive battle, full latin choir and orchestra, colossal brass melody, apocalyptic percussion, heroic sacrifice")}
BOSS={
'boss_portaerei':('boss',150,'E minor','marcia',"boss battle against a giant aircraft carrier, menacing low brass riff, relentless snare and taiko, frantic strings, alarm-like trumpets"),
'boss_caccia':('boss2',164,'D minor','galoppo',"boss battle against an elite fighter ace squadron, lightning fast strings, sharp trumpet stabs, racing percussion, deadly dogfight"),
'boss_bombardieri':('xeno',124,'C minor','marcia',"boss battle against a formation of giant night bombers, ominous chromatic brass, droning low strings, tritones, menacing choir, heavy marching drums"),
'boss_corazzata':('acciaio',112,'F minor','marcia',"boss battle against a colossal battleship, crushing slow low brass, enormous anvil and taiko hits, dark choir, unstoppable steel giant")}
SEMI={'vittoria_base':2,'sconfitta_base':2,'teatro_02_base':2,'teatro_02_eroico':2}  # esecuzioni scelte fra più prove; le altre usano il seme 1
def tutti():
    L=[]; os.makedirs(G,exist_ok=True)
    def ag(nome,strato,tema,bpm,key,forma,stile,testo,pre=1,coda=1,trasp=0,extra=0.6,**k):
        b=f'{nome}_{strato}'; d=midi(tema,bpm,trasp,forma,stile,seme=len(L)+1,coda=coda,pre=pre,fuori=f'{G}/{b}.mid')
        L.append(dict(out=f'{O}/{b}.flac',guida=f'{G}/{b}.wav',mid=f'{G}/{b}.mid',dur=round(d+extra,2),bpm=bpm,key=key,prompt=testo+FINE,rumore=.95,seed=SEMI.get(b,1),nome=nome,strato=strato,battute=sum(x[1] for x in forma),pre=pre,**k))
    for n,(t,bpm,key,st,c,e) in TEATRI.items():
        cal,bat=forme(n); ag(n,'base',t,bpm,key,cal,st,C+c); ag(n,'eroico',t,bpm,key,bat,st,E+e)
    for n,(t,bpm,key,st,e) in BOSS.items(): ag(n,'base',t,bpm,key,[('A',8,3),('B',8,3),('A',8,2),('B',8,3)],st,E+e)
    ag('menu','base','maggiore',88,'C major',[('A',8,1),('B',8,2),('A',8,3)],'marcia',"noble main title theme, dawn over the Pacific, warm french horns melody, lush strings, gentle build to a proud heroic climax, emotional and majestic")
    ag('hangar','base','metro',124,'Bb major',[('A',8,1),('B',8,2)],'marcia',"1940s big band swing, muted trumpets and clarinet melody, saxophone section, walking upright bass, brushed drums, warm vintage dance hall, relaxed and optimistic")
    ag('finale','base','maggiore',96,'C major',[('A',8,2),('B',8,3),('A',8,3),('B',8,3)],'marcia',"end credits, victorious and moving, full orchestra and wordless choir, soaring melody, proud and grateful")
    ag('vittoria','base','vittoria',112,'C major',[('A',3,3)],'marcia',"very short victory fanfare, bright trumpets and horns, timpani roll, cymbal crash, final triumphant major chord",pre=0,coda=0,extra=3)
    ag('sconfitta','base','sconfitta',66,'A minor',[('A',5,1)],'marcia',"mournful farewell, solo trumpet over soft low strings, distant and sorrowful, slow fade",pre=0,coda=0,extra=2.5)
    ag('allarme','base','allarme',120,'D minor',[('A',4,3)],'marcia',"urgent danger alarm, rising brass clusters, tremolo strings, accelerating war drums, tension building to a hit",pre=0,coda=0,extra=2)
    return L
PRIMI=['teatro_01','boss_portaerei','vittoria','allarme','sconfitta','menu']
if __name__=='__main__':
    L=tutti(); L.sort(key=lambda j:(PRIMI.index(j['nome']) if j['nome'] in PRIMI else 99))
    from concurrent.futures import ThreadPoolExecutor as TP
    with TP(4) as ex: list(ex.map(lambda j:rendi(j['mid'],j['guida']),L))
    json.dump(L,open(LAVORO+'/lavori.json','w'),indent=0,ensure_ascii=False); print(len(L),'brani',round(sum(j['dur'] for j in L)/60,1),'minuti'); [print(j['nome'],j['strato'],j['dur']) for j in L]
