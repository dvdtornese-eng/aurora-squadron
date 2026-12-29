"""Aspetto degli scenari: scrive resources/environments/<id>.tres. Uso: python3 themes.py (con lo stesso Python delle mappe)
`later` e' lo stesso teatro alla fine del livello."""
import os
from levels import ATLANTI
USCITA = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'resources', 'environments')
V=lambda *a:('V',)+a
def tema(id,later=None,**k):
    if id in ATLANTI:k['atlas']=ATLANTI[id]
    def f(v):
        if isinstance(v,tuple) and v and v[0]=='V':return 'Vector3(%s, %s, %s)'%v[1:]
        if isinstance(v,tuple):return 'Color(%s, %s, %s, 1)'%v
        if isinstance(v,bool):return 'true' if v else 'false'
        if isinstance(v,list) and v and isinstance(v[0],tuple):return 'PackedColorArray(%s)'%', '.join(str(x) for q in v for x in q)
        if isinstance(v,list):return 'PackedStringArray(%s)'%', '.join('"%s"'%x for x in v)
        if isinstance(v,str):return '&"%s"'%v
        return str(v)
    out='[gd_resource type="Resource" script_class="SceneryTheme" load_steps=%d format=3]\n\n[ext_resource type="Script" path="res://scripts/environments/scenery_theme.gd" id="1"]\n\n'%(3 if later else 2)
    if later: out+='[sub_resource type="Resource" id="later"]\nscript = ExtResource("1")\n'+''.join(f'{a} = {f(v)}\n' for a,v in {**k,**later}.items() if a not in('soils','atlas','glow_tints','strange','space'))+'\n'
    out+='[resource]\nscript = ExtResource("1")\n'+''.join(f'{a} = {f(v)}\n' for a,v in k.items())+('later = SubResource("later")\n' if later else '')
    open(f'{USCITA}/{id}.tres','w').write(out)
G=dict(grass_tint=(.92,.95,.90),grass_tint_b=(1.02,.98,.82))
giungla=dict(grass_tint=(.80,.92,.78),grass_tint_b=(.96,.98,.78),canopy_tint=(.92,1.0,.92),plant_tint=(.95,1.0,.94))
# Capitolo 1, il Pacifico prima dell'esplosione: tre luci ben diverse
# 1 mattina limpida, laguna turchese -> nuvole che crescono verso la battaglia
tema('coral_sea',**G,saturation=1.0,sun_tint=(1.08,1.05,.96),shade_tint=(.42,.52,.66),haze_color=(.72,.90,.96),water_absorb=V(.30,.060,.075),water_deep=(.018,.215,.375),water_shallow=(.12,.62,.62),sky_tint=(.62,.84,.94),sand_tint=(1.06,1.02,.96),whitecaps=.06,clouds=.35,
  later=dict(sun_tint=(1.10,1.0,.88),clouds=.6,high_clouds=.5,cloud_shadow=.36))
# 2 alba verde smeraldo sulla giungla, banchi di foschia -> pioggia
tema('port_moresby',grass_tint=(.66,.92,.62),grass_tint_b=(.94,1.0,.62),canopy_tint=(.74,1.04,.72),plant_tint=(.90,1.02,.88),sun_tint=(1.02,1.03,.90),shade_tint=(.26,.42,.48),haze_color=(.66,.84,.78),haze=.055,mist=.34,saturation=1.0,beach_width=9.0,clouds=.55,cloud_lit=(.94,.99,.95),cloud_dark=(.50,.62,.64),veil=.09,veil_color=(.78,.90,.86),water_shallow=(.10,.46,.38),water_deep=(.030,.190,.205),water_absorb=V(.36,.10,.14),sky_tint=(.60,.80,.76),
  later=dict(sun_tint=(.86,.95,.94),mist=.44,veil=.18,clouds=.7,weather='rain',cloud_shadow=.4,actor_light=(.94,.98,1.0)))
# 3 tramonto: l'ultimo cielo pulito prima del lampo; l'acqua resta blu, cosi' i colpi arancioni si vedono
tema('midway',**G,saturation=1.0,sun_tint=(1.16,.92,.74),shade_tint=(.36,.34,.58),haze_color=(.88,.62,.60),haze=.04,mist=.16,soils=['sand','grass_dry','rock','coral','canopy','reef'],water_deep=(.036,.105,.310),water_shallow=(.16,.42,.56),water_absorb=V(.28,.10,.06),sky_tint=(.80,.52,.60),glint=.85,glint_color=(1.0,.76,.56),whitecaps=.14,foam_color=(1.0,.90,.86),clouds=.5,cloud_lit=(1.0,.78,.66),cloud_dark=(.52,.40,.58),cloud_shadow=.30,high_clouds=.5,beach_width=16.0,night_lights=.25,actor_light=(1.05,.96,.90),
  later=dict(sun_tint=(1.02,.70,.66),shade_tint=(.27,.24,.50),haze_color=(.62,.40,.56),water_deep=(.040,.075,.255),sky_tint=(.62,.38,.56),glint=.7,glint_color=(1.0,.62,.50),clouds=.65,cloud_lit=(.98,.62,.58),cloud_dark=(.38,.28,.50),night_lights=.6,actor_light=(1.02,.90,.90)))
# 4 nebbia fredda, neve sulle cime
tema('aleutians',sun_tint=(.90,.95,1.0),shade_tint=(.40,.47,.58),haze_color=(.66,.75,.82),haze=.07,mist=.44,saturation=.78,soils=['sand_grey','tundra','rock_dark','mud','snow','reef'],snow_line=78.0,beach_width=7.0,rock_tint=(1.05,1.05,1.08),
  water_shallow=(.17,.36,.41),water_deep=(.055,.150,.225),water_absorb=V(.30,.11,.09),sky_tint=(.66,.72,.76),glint=.2,waves=1.35,whitecaps=.42,caustics=0.0,clouds=.7,cloud_alpha=.72,high_clouds=.55,cloud_lit=(.90,.93,.96),cloud_dark=(.58,.65,.72),veil=.18,veil_color=(.76,.84,.90),cloud_shadow=.2,actor_light=(.95,.98,1.0),
  later=dict(haze=.10,mist=.56,veil=.28,sun_tint=(.84,.90,.98)))
# 5 pomeriggio dorato
tema('guadalcanal',**giungla,sun_tint=(1.14,1.0,.80),shade_tint=(.42,.44,.56),haze_color=(.84,.80,.70),haze=.07,mist=.2,saturation=.86,beach_width=17.0,sand_tint=(.90,.89,.86),water_shallow=(.15,.44,.47),water_deep=(.05,.20,.30),glint=.9,glint_color=(1.0,.92,.74),clouds=.45,actor_light=(1.04,1.0,.93),weather='dust',
  later=dict(sun_tint=(1.13,.95,.76),shade_tint=(.38,.40,.55),haze_color=(.84,.76,.66)))
# 6 tramonto in mare
tema('eastern_solomons',**G,sun_tint=(1.06,.94,.84),shade_tint=(.36,.40,.56),haze_color=(.72,.68,.70),haze=.06,mist=.10,saturation=.92,water_shallow=(.17,.42,.48),water_deep=(.050,.185,.330),sky_tint=(.84,.72,.66),glint=.45,glint_color=(1.0,.88,.70),whitecaps=.14,foam_color=(1.0,.95,.90),clouds=.6,cloud_lit=(1.0,.84,.70),cloud_dark=(.52,.46,.60),cloud_shadow=.3,high_clouds=.45,actor_light=(1.04,.95,.88),
  later=dict(sun_tint=(.88,.74,.74),shade_tint=(.27,.30,.47),haze_color=(.50,.46,.58),sky_tint=(.70,.56,.60),glint=.32,glint_color=(1.0,.82,.68),cloud_lit=(.98,.70,.60),cloud_dark=(.36,.33,.50),night_lights=.55,actor_light=(.96,.87,.88)))
# 7 dopo la pioggia: aria velata, vapore sulla giungla
tema('henderson_field',**giungla,sun_tint=(.98,.99,.93),shade_tint=(.36,.44,.53),haze_color=(.74,.82,.82),haze=.045,mist=.26,saturation=.92,soils=['sand','grass','rock','mud','canopy','reef'],water_shallow=(.17,.42,.42),water_deep=(.06,.20,.27),water_absorb=V(.32,.11,.11),clouds=.55,veil=.08,cloud_shadow=.36,
  later=dict(sun_tint=(1.06,.95,.80),haze_color=(.74,.72,.68),mist=.28,weather='embers'))
# 8 burrasca
tema('santa_cruz',**G,sun_tint=(.78,.86,.92),shade_tint=(.28,.35,.47),haze_color=(.44,.55,.63),haze=.07,mist=.22,saturation=.84,water_shallow=(.17,.39,.44),water_deep=(.045,.135,.210),sky_tint=(.56,.64,.70),glint=.22,waves=1.65,whitecaps=.72,caustics=.15,clouds=.85,cloud_alpha=.86,cloud_lit=(.70,.75,.80),cloud_dark=(.32,.38,.46),veil=.24,veil_color=(.50,.59,.67),cloud_shadow=.45,high_clouds=.6,lightning=.35,weather='storm',actor_light=(.88,.93,.99),shadow_strength=.32,
  later=dict(sun_tint=(.66,.75,.86),lightning=.8,veil=.32,actor_light=(.84,.90,.98)))
# 9 notte di luna
tema('cape_esperance',**giungla,sun_tint=(.40,.52,.74),shade_tint=(.13,.18,.30),haze_color=(.16,.24,.38),haze=.08,mist=.3,saturation=.62,water_shallow=(.14,.34,.44),water_deep=(.040,.110,.210),sky_tint=(.42,.55,.78),glint=1.7,glint_color=(.72,.86,1.0),whitecaps=.08,caustics=.1,clouds=.5,cloud_lit=(.44,.54,.72),cloud_dark=(.13,.18,.30),cloud_shadow=.35,high_clouds=.35,night_lights=1.1,flares=.55,foam_color=(.82,.90,1.0),actor_light=(.78,.86,1.02),shadow_strength=.5,
  later=dict(sun_tint=(.34,.45,.67),clouds=.65,mist=.42,night_lights=1.25))
# 10 alba sulla costa di Papua
tema('buna_gona',**giungla,sun_tint=(1.10,.94,.78),shade_tint=(.33,.38,.55),haze_color=(.82,.78,.76),haze=.04,mist=.22,saturation=.96,soils=['sand_grey','grass','rock','mud','canopy','reef'],beach_width=10.0,sand_tint=(1.12,1.06,.98),water_shallow=(.18,.40,.41),water_deep=(.055,.180,.260),water_absorb=V(.32,.11,.11),sky_tint=(.86,.70,.64),glint=.9,glint_color=(1.0,.82,.64),clouds=.5,cloud_lit=(1.0,.90,.82),cloud_dark=(.58,.56,.66),night_lights=.35,
  later=dict(sun_tint=(1.12,1.04,.92),shade_tint=(.38,.45,.58),haze_color=(.80,.83,.82),mist=.2,night_lights=0.0,cloud_lit=(1.0,.97,.92),weather='ash'))
# 11 notte di tempesta, navi in fiamme
tema('ironbottom_sound',**G,sun_tint=(.52,.65,.84),shade_tint=(.17,.23,.36),haze_color=(.14,.21,.32),haze=.08,mist=.3,saturation=.72,water_shallow=(.14,.34,.43),water_deep=(.038,.115,.200),sky_tint=(.36,.46,.60),glint=.8,glint_color=(.75,.86,1.0),waves=1.5,whitecaps=.52,caustics=0.0,clouds=.8,cloud_lit=(.34,.42,.54),cloud_dark=(.10,.14,.22),veil=.34,veil_color=(.20,.26,.36),cloud_shadow=.4,high_clouds=.5,lightning=.5,flares=.8,night_lights=1.3,weather='storm',foam_color=(.78,.86,.95),actor_light=(.76,.84,1.0),shadow_strength=.4,
  later=dict(sun_tint=(.50,.58,.76),haze_color=(.17,.20,.30),lightning=1.0,veil=.38,weather='embers'))

# --- i mondi dopo l'esplosione ---
# Nel terreno `strange` lava, acido e vene fanno luce da soli: i suoli restano scuri e poco saturi, cosi' aerei e colpi nemici si vedono sempre.
MARE=dict(strange=True,crust=0.0,caustics=0.0,whitecaps=0.0)
# 12 vulcano: basalto nero e lava, cenere e braci nell'aria
tema('volcano',strange=True,molten=.92,crust=1.0,hot_color=(1.0,.27,.03),core_color=(1.0,.72,.20),crust_color=(.11,.08,.08),veins=.60,vein_color=(1.0,.28,.05),soils=['ash','basalt','rock_dark','ash','rock_dark','reef'],
  sun_tint=(1.0,.93,.92),shade_tint=(.34,.34,.46),haze_color=(.34,.28,.34),haze=.05,mist=.22,saturation=.86,shadow_strength=.55,beach_width=6.0,sand_tint=(.74,.74,.80),grass_tint=(.92,.94,1.04),grass_tint_b=(1.12,1.08,1.12),rock_tint=(.72,.72,.80),
  clouds=.30,cloud_alpha=.5,high_clouds=.25,cloud_lit=(.55,.50,.54),cloud_dark=(.20,.17,.22),cloud_shadow=.25,veil=.08,veil_color=(.36,.29,.32),night_lights=.75,glow_tints=[(1.0,.42,.10,.66),(1.0,.62,.22,.0),(1.0,.30,.08,1.0)],smoke_tint=(.95,.86,.86),weather='embers',actor_light=(1.03,.97,.95),
  later=dict(sun_tint=(.80,.70,.76),shade_tint=(.26,.24,.36),haze_color=(.36,.20,.22),molten=1.1,veins=1.0,weather='ash',actor_light=(1.0,.90,.88)))
# 4 baia tossica: mare d'acido verde, terra marcia, foschia gialla
tema('toxic_bay',**MARE,molten=.50,hot_color=(.26,.92,.10),core_color=(.80,1.0,.34),veins=.45,vein_color=(.40,1.0,.18),soils=['sand_grey','tundra','rock_dark','flesh','canopy','reef'],
  sun_tint=(1.02,1.04,.84),shade_tint=(.34,.42,.44),haze_color=(.60,.70,.36),haze=.06,mist=.34,saturation=.90,beach_width=11.0,sand_tint=(.80,.80,.66),grass_tint=(.86,.72,.80),grass_tint_b=(1.0,.82,.78),canopy_tint=(1.05,.62,1.10),rock_tint=(.86,.84,.94),
  water_absorb=V(.34,.16,.30),water_shallow=(.24,.46,.12),water_deep=(.028,.105,.075),sky_tint=(.62,.78,.42),glint=.45,glint_color=(.90,1.0,.62),foam_color=(.82,.96,.62),clouds=.45,cloud_alpha=.6,high_clouds=.3,cloud_lit=(.84,.90,.62),cloud_dark=(.36,.42,.30),veil=.06,veil_color=(.66,.74,.40),
  night_lights=.55,glow_tints=[(.62,1.0,.24,.0),(1.0,.80,.40,.0),(.36,1.0,.30,.4)],smoke_tint=(.80,.92,.62),weather='spores',actor_light=(1.0,1.02,.94),
  later=dict(sun_tint=(.80,.86,.70),shade_tint=(.24,.32,.36),haze_color=(.38,.52,.28),molten=.85,veins=.8,night_lights=.9,mist=.44,actor_light=(.92,.98,.90)))
# 5 giungla mutante: foresta viola, fiume turchese che brilla
tema('mutant_jungle',**MARE,molten=.60,hot_color=(.05,.78,.80),core_color=(.62,1.0,.92),veins=.30,vein_color=(1.0,.34,.86),soils=['mud','tundra','rock_dark','flesh','canopy','reef'],
  sun_tint=(1.0,.92,1.02),shade_tint=(.32,.30,.54),haze_color=(.56,.44,.72),haze=.05,mist=.36,saturation=1.0,beach_width=6.0,sand_tint=(.90,.78,.92),grass_tint=(.72,.66,1.0),grass_tint_b=(1.05,.68,.92),canopy_tint=(1.32,.60,1.62),rock_tint=(.80,.78,1.0),plant_tint=(1.0,.96,1.05),
  water_absorb=V(.46,.09,.07),water_shallow=(.07,.46,.50),water_deep=(.025,.150,.215),sky_tint=(.50,.72,.80),glint=.4,clouds=.40,cloud_alpha=.6,high_clouds=.25,cloud_lit=(.88,.80,.96),cloud_dark=(.42,.36,.56),veil=.05,veil_color=(.60,.50,.76),
  night_lights=.46,glow_tints=[(.40,1.0,.86,.0),(1.0,.80,.40,.0),(1.0,.40,.86,.3)],smoke_tint=(.90,.80,.96),weather='spores',actor_light=(1.0,.97,1.02),
  later=dict(sun_tint=(.66,.62,.86),shade_tint=(.20,.19,.40),haze_color=(.30,.24,.50),molten=.8,veins=.6,night_lights=.75,actor_light=(.92,.90,1.02)))
# 6 flotta morta: crepuscolo, mare color vino scuro con correnti rosa
tema('dead_fleet',**MARE,molten=.34,hot_color=(.92,.16,.44),core_color=(1.0,.62,.72),veins=.5,vein_color=(1.0,.30,.55),soils=['sand_grey','tundra','rock_dark','flesh','canopy','reef'],
  sun_tint=(1.02,.82,.80),shade_tint=(.26,.26,.44),haze_color=(.44,.32,.46),haze=.06,mist=.30,saturation=.92,beach_width=6.0,sand_tint=(.80,.72,.80),grass_tint=(.80,.70,.86),grass_tint_b=(.95,.72,.76),canopy_tint=(1.1,.6,.9),rock_tint=(.80,.76,.90),
  water_absorb=V(.22,.24,.13),water_shallow=(.24,.14,.30),water_deep=(.052,.046,.125),sky_tint=(.70,.46,.60),glint=.30,glint_color=(1.0,.74,.72),waves=1.1,foam_color=(.86,.74,.84),clouds=.55,cloud_alpha=.7,high_clouds=.4,cloud_lit=(.92,.62,.62),cloud_dark=(.32,.24,.40),veil=.10,veil_color=(.46,.32,.46),
  night_lights=.8,glow_tints=[(1.0,.52,.60,.0),(1.0,.80,.40,.0),(1.0,.34,.62,.3)],smoke_tint=(.70,.60,.70),weather='',actor_light=(1.0,.93,.96),
  later=dict(sun_tint=(.60,.50,.66),shade_tint=(.16,.16,.32),haze_color=(.24,.17,.32),molten=.5,night_lights=1.1,lightning=.35,actor_light=(.90,.86,.98)))
# 13 ghiacci: luce bassa e fredda, acqua blu fra le lastre, vene verdi nel ghiaccio
tema('glacier',strange=True,crust=0.0,molten=.18,hot_color=(.10,.80,.72),core_color=(.70,1.0,.92),veins=.42,vein_color=(.16,1.0,.62),soils=['ice','snow','rock_dark','ice','snow','reef'],
  sun_tint=(.86,.84,.89),shade_tint=(.37,.48,.72),haze_color=(.70,.82,.94),haze=.05,mist=.26,saturation=1.0,beach_width=9.0,sand_tint=(.96,1.0,1.04),grass_tint=(.90,.94,1.0),grass_tint_b=(.98,.99,1.02),rock_tint=(.92,.96,1.10),
  water_absorb=V(.34,.10,.06),water_shallow=(.10,.44,.56),water_deep=(.015,.105,.205),sky_tint=(.62,.76,.90),glint=.5,waves=.6,whitecaps=0.0,caustics=0.0,clouds=.35,cloud_alpha=.6,high_clouds=.3,cloud_lit=(.96,.98,1.0),cloud_dark=(.62,.72,.86),veil=.10,veil_color=(.86,.92,.98),
  night_lights=.5,glow_tints=[(.40,1.0,.92,.0),(1.0,.76,.40,.0),(1.0,.30,.20,1.0)],weather='snow',actor_light=(.97,1.0,1.04),
  later=dict(sun_tint=(.66,.72,.98),shade_tint=(.22,.32,.60),haze_color=(.36,.50,.72),veins=1.0,molten=.5,night_lights=1.1,actor_light=(.88,.94,1.06)))
# 7 deserto dei rottami: sole a picco, sabbia arancione
tema('scrap_desert',soils=['cracked','desert','rock','rust','canopy','reef'],sun_tint=(1.0,.92,.84),shade_tint=(.38,.34,.46),haze_color=(.82,.68,.56),haze=.06,mist=.10,saturation=.70,shadow_strength=.52,beach_width=30.0,sand_tint=(.80,.72,.70),grass_tint=(.78,.76,.82),grass_tint_b=(.88,.80,.78),rock_tint=(1.05,.74,.60),
  water_absorb=V(.9,.9,.9),water_shallow=(.10,.085,.075),water_deep=(.030,.027,.030),sky_tint=(.62,.48,.36),glint=.9,glint_color=(1.0,.86,.62),waves=.25,whitecaps=0.0,caustics=0.0,foam_color=(.34,.26,.20),clouds=.20,cloud_alpha=.45,high_clouds=.2,cloud_lit=(1.0,.92,.80),cloud_dark=(.72,.58,.48),cloud_shadow=.22,veil=.06,veil_color=(.92,.76,.54),
  night_lights=.0,smoke_tint=(.62,.54,.50),weather='dust',actor_light=(1.04,1.0,.95),
  later=dict(sun_tint=(.92,.68,.60),shade_tint=(.28,.23,.40),haze_color=(.66,.44,.40),haze=.09,veil=.16,night_lights=.5,actor_light=(1.03,.92,.86)))
# 8 citta' in rovina: sera blu e fumo, incendi arancioni
tema('ruined_city',strange=False,soils=['rubble','rubble','rock_dark','asphalt','canopy','reef'],sun_tint=(.80,.84,.92),shade_tint=(.24,.29,.42),haze_color=(.42,.48,.58),haze=.07,mist=.30,saturation=.82,shadow_strength=.58,beach_width=4.0,sand_tint=(.74,.76,.80),grass_tint=(.66,.68,.74),grass_tint_b=(.82,.80,.78),rock_tint=(.8,.8,.86),
  clouds=.30,cloud_alpha=.5,high_clouds=.3,cloud_lit=(.70,.74,.82),cloud_dark=(.30,.34,.44),cloud_shadow=.25,veil=.12,veil_color=(.44,.48,.56),night_lights=1.0,glow_tints=[(1.0,.56,.20,.8),(1.0,.80,.46,.0),(1.0,.20,.12,.5)],smoke_tint=(.60,.58,.60),weather='ash',actor_light=(.97,.98,1.03),
  later=dict(sun_tint=(.78,.56,.50),shade_tint=(.20,.18,.30),haze_color=(.46,.28,.26),night_lights=1.4,weather='embers',actor_light=(1.0,.90,.88)))
# 9 nucleo delle macchine: acciaio blu notte su un mare nero percorso da corrente rossa
tema('machine_core',**MARE,molten=.80,hot_color=(1.0,.16,.06),core_color=(1.0,.66,.36),veins=0.0,soils=['steel','steel','steel','steel','canopy','reef'],sun_tint=(.72,.80,.98),shade_tint=(.22,.27,.44),haze_color=(.16,.18,.30),haze=.05,mist=.14,saturation=.86,shadow_strength=.6,beach_width=2.0,sand_tint=(.62,.66,.76),grass_tint=(.74,.78,.88),grass_tint_b=(.86,.88,.96),
  water_absorb=V(.8,.9,.9),water_shallow=(.050,.045,.060),water_deep=(.018,.018,.030),sky_tint=(.30,.30,.42),glint=.4,glint_color=(1.0,.60,.45),waves=.5,foam_color=(.26,.10,.08),clouds=.22,cloud_alpha=.4,high_clouds=.2,cloud_lit=(.40,.42,.56),cloud_dark=(.12,.12,.20),cloud_shadow=.2,veil=.05,veil_color=(.24,.20,.32),
  night_lights=.75,glow_tints=[(1.0,.46,.12,.2),(1.0,.66,.24,.15),(.30,.75,1.0,.4)],smoke_tint=(.40,.38,.46),actor_light=(.98,.98,1.04),
  later=dict(sun_tint=(.58,.52,.72),shade_tint=(.18,.15,.28),haze_color=(.26,.10,.14),molten=1.1,night_lights=1.0,lightning=.3,weather='embers',actor_light=(1.0,.90,.94)))
# 14 Luna: niente aria, quindi niente nuvole ne' foschia; sole bianco e ombre quasi nere
tema('moon',soils=['regolith','regolith','regolith','regolith','canopy','reef'],sun_tint=(1.12,1.10,1.06),shade_tint=(.13,.15,.24),haze=0.0,mist=0.0,saturation=.75,shadow_strength=.80,beach_width=2.0,grass_tint=(.72,.73,.78),grass_tint_b=(.96,.95,.92),rock_tint=(.86,.86,.90),clouds=0.0,high_clouds=0.0,cloud_shadow=0.0,veil=0.0,
  night_lights=.7,glow_tints=[(.74,.36,1.0,.0),(1.0,.80,.50,.0),(.20,.86,1.0,.0)],actor_light=(1.0,1.0,1.03),later=dict(sun_tint=(.62,.76,1.04),shade_tint=(.07,.09,.19),night_lights=1.2,actor_light=(.92,.97,1.08)))
# 10 costa aliena: terra viva viola, fiume di luce azzurra, sole verde acqua
tema('alien_shore',**MARE,molten=.80,hot_color=(.10,.62,1.0),core_color=(.72,.96,1.0),veins=.62,vein_color=(.20,.90,1.0),soils=['regolith','flesh','rock_dark','rock_dark','canopy','reef'],sun_tint=(.94,1.02,1.02),shade_tint=(.28,.28,.52),haze_color=(.44,.50,.76),haze=.05,mist=.26,saturation=.95,shadow_strength=.5,beach_width=12.0,
  sand_tint=(.50,.72,.86),grass_tint=(.84,.80,1.02),grass_tint_b=(.70,.98,1.02),rock_tint=(.86,.72,1.12),water_absorb=V(.50,.14,.05),water_shallow=(.08,.40,.62),water_deep=(.020,.10,.24),sky_tint=(.46,.66,.92),glint=.5,foam_color=(.66,.92,1.0),clouds=.28,cloud_alpha=.5,high_clouds=.2,cloud_lit=(.78,.90,.98),cloud_dark=(.36,.36,.60),veil=.05,veil_color=(.50,.56,.82),
  night_lights=.7,glow_tints=[(1.0,.36,.84,.0),(.30,.80,1.0,.0),(.36,1.0,.80,.0)],smoke_tint=(.70,.66,.90),weather='spores',actor_light=(.98,1.0,1.03),
  later=dict(sun_tint=(.80,.66,.98),shade_tint=(.20,.17,.42),haze_color=(.40,.28,.62),veins=1.0,molten=1.1,night_lights=1.1,actor_light=(.96,.92,1.05)))
# 11 mondo alveare: mare viola con la rete di luce magenta, isole vive
tema('hive_world',**MARE,molten=.70,hot_color=(.66,.12,1.0),core_color=(1.0,.56,.98),veins=.8,vein_color=(1.0,.30,.80),soils=['flesh','flesh','rock_dark','rock_dark','canopy','reef'],sun_tint=(.86,.80,1.0),shade_tint=(.22,.18,.44),haze_color=(.30,.20,.50),haze=.05,mist=.24,saturation=1.0,shadow_strength=.55,beach_width=7.0,
  sand_tint=(.62,.52,.72),grass_tint=(.92,.70,.86),grass_tint_b=(.66,.80,1.05),rock_tint=(.80,.62,1.0),water_absorb=V(.30,.34,.10),water_shallow=(.20,.10,.42),water_deep=(.040,.022,.125),sky_tint=(.48,.34,.80),glint=.5,glint_color=(.94,.74,1.0),foam_color=(.74,.52,.96),clouds=.30,cloud_alpha=.5,high_clouds=.25,cloud_lit=(.66,.52,.86),cloud_dark=(.22,.16,.40),veil=.06,veil_color=(.34,.24,.56),
  night_lights=1.0,glow_tints=[(1.0,.34,.80,.0),(.36,.76,1.0,.0),(.34,1.0,.80,.0)],smoke_tint=(.56,.44,.76),actor_light=(.98,.95,1.05),
  later=dict(sun_tint=(.62,.50,.86),shade_tint=(.15,.11,.34),haze_color=(.34,.10,.36),molten=1.15,veins=1.2,night_lights=1.4,lightning=.45,actor_light=(.94,.88,1.06)))
# 15 spazio: niente terreno, vedi ground_space
tema('deep_space',space=True,hot_color=(.52,.12,.62),core_color=(.10,.56,.80),veins=1.0,vein_color=(1.0,.42,.12),soils=[],sun_tint=(.50,.52,.70),shade_tint=(.10,.11,.24),haze=0.0,mist=0.0,cloud_shadow=0.0,saturation=.95,shadow_strength=0.0,clouds=0.0,high_clouds=0.0,veil=0.0,
  night_lights=.9,glow_tints=[(1.0,.36,.80,.0),(.70,.90,1.0,.0),(.24,.80,1.0,.0)],later=dict(hot_color=(.80,.22,.16),core_color=(.90,.56,.16),sun_tint=(.62,.48,.54),actor_light=(1.0,.97,.97)))
# 26 castello giapponese: mattina di primavera fra ciliegi e pini, fossati verdi -> tramonto
tema('castle',soils=['rock','grass','rock','dirt','canopy','reef'],grass_tint=(.82,.90,.74),grass_tint_b=(1.02,.98,.80),canopy_tint=(.72,.90,.74),plant_tint=(1.0,.98,.98),sun_tint=(1.08,1.02,.96),shade_tint=(.36,.42,.60),haze_color=(.78,.84,.92),haze=.04,mist=.22,saturation=.98,shadow_strength=.54,beach_width=4.0,sand_tint=(.84,.82,.80),rock_tint=(.92,.90,.90),
  foam_color=(.24,.34,.30),water_absorb=V(.40,.12,.14),water_shallow=(.09,.30,.27),water_deep=(.022,.105,.135),sky_tint=(.58,.76,.90),waves=.35,whitecaps=0.0,caustics=0.0,clouds=.35,cloud_alpha=.55,high_clouds=.3,cloud_lit=(.98,.97,.98),cloud_dark=(.66,.70,.82),veil=.05,veil_color=(.86,.86,.94),night_lights=.0,weather='',actor_light=(1.02,1.0,.98),
  later=dict(sun_tint=(1.06,.82,.66),shade_tint=(.30,.26,.48),haze_color=(.82,.58,.52),haze=.06,veil=.10,veil_color=(.80,.56,.56),night_lights=.6,clouds=.5,actor_light=(1.04,.94,.90)))
# modalità a ondate: il mare del primo quadro dopo il disastro (stessa mappa, vedi SceneryMap.SAME_MAP); acqua malata sotto una notte verde
tema('rotten_skies',grass_tint=(.62,.66,.52),grass_tint_b=(.78,.70,.50),sand_tint=(.70,.70,.62),canopy_tint=(.50,.55,.42),plant_tint=(.55,.58,.42),sun_tint=(.62,.78,.60),shade_tint=(.15,.24,.24),haze_color=(.20,.33,.22),haze=.10,mist=.34,saturation=.62,
  water_shallow=(.26,.44,.16),water_deep=(.040,.120,.105),water_absorb=V(.34,.09,.20),sky_tint=(.38,.52,.36),glint=.5,glint_color=(.78,1.0,.60),waves=1.2,whitecaps=.28,caustics=0.0,foam_color=(.80,.95,.66),
  clouds=.7,cloud_alpha=.70,cloud_lit=(.34,.46,.32),cloud_dark=(.10,.16,.14),veil=.22,veil_color=(.24,.36,.24),cloud_shadow=.35,high_clouds=.35,lightning=.5,night_lights=.6,weather='ash',actor_light=(.86,.94,.84),shadow_strength=.36)
