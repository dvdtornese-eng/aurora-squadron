"""Aspetto degli undici teatri: scrive resources/environments/<id>.tres. Uso: python3 themes.py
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
        if isinstance(v,list) and isinstance(v[0],tuple):return 'PackedColorArray(%s)'%', '.join(str(x) for q in v for x in q)
        if isinstance(v,list):return 'PackedStringArray(%s)'%', '.join('"%s"'%x for x in v)
        if isinstance(v,str):return '&"%s"'%v
        return str(v)
    out='[gd_resource type="Resource" script_class="SceneryTheme" load_steps=%d format=3]\n\n[ext_resource type="Script" path="res://scripts/environments/scenery_theme.gd" id="1"]\n\n'%(3 if later else 2)
    if later: out+='[sub_resource type="Resource" id="later"]\nscript = ExtResource("1")\n'+''.join(f'{a} = {f(v)}\n' for a,v in {**k,**later}.items() if a not in('soils','atlas','glow_tints','strange'))+'\n'
    out+='[resource]\nscript = ExtResource("1")\n'+''.join(f'{a} = {f(v)}\n' for a,v in k.items())+('later = SubResource("later")\n' if later else '')
    open(f'{USCITA}/{id}.tres','w').write(out)
G=dict(grass_tint=(.92,.95,.90),grass_tint_b=(1.02,.98,.82))
giungla=dict(grass_tint=(.80,.92,.78),grass_tint_b=(.96,.98,.78),canopy_tint=(.92,1.0,.92),plant_tint=(.95,1.0,.94))
# 1 mattina limpida -> nuvole che crescono verso la battaglia
tema('coral_sea',**G,saturation=.86,water_deep=(.040,.190,.330),water_shallow=(.13,.45,.52),whitecaps=.06,later=dict(sun_tint=(1.08,1.0,.89),clouds=.62,high_clouds=.5,cloud_shadow=.36))
# 2 mattina di foschia nella valle -> pioggerella
tema('port_moresby',**giungla,sun_tint=(1.0,1.0,.95),shade_tint=(.36,.45,.55),haze_color=(.74,.82,.84),haze=.05,mist=.24,saturation=.90,beach_width=9.0,clouds=.55,veil=.07,water_shallow=(.16,.42,.42),water_deep=(.06,.20,.27),water_absorb=V(.34,.12,.12),
  later=dict(sun_tint=(.90,.95,.96),mist=.36,veil=.15,clouds=.7,weather='rain',cloud_shadow=.4,actor_light=(.94,.97,1.0)))
# 3 mezzogiorno in mare aperto
tema('midway',**G,saturation=.88,sun_tint=(1.10,1.07,1.0),shade_tint=(.46,.52,.64),soils=['sand','grass_dry','rock','coral','canopy','reef'],water_deep=(.030,.150,.320),water_shallow=(.14,.46,.55),glint=.9,whitecaps=.16,clouds=.5,cloud_shadow=.34,beach_width=16.0,
  later=dict(sun_tint=(1.12,1.0,.84),clouds=.65,whitecaps=.24))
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
# 12 vulcano: basalto nero e lava, cenere e braci nell'aria
tema('volcano',strange=True,molten=1.0,crust=1.0,hot_color=(1.0,.30,.04),core_color=(1.0,.84,.36),crust_color=(.13,.09,.085),veins=.75,vein_color=(1.0,.30,.05),soils=['ash','basalt','rock_dark','ash','rock_dark','reef'],
  sun_tint=(1.06,.92,.84),shade_tint=(.42,.36,.42),haze_color=(.50,.34,.30),haze=.05,mist=.30,saturation=.95,shadow_strength=.55,beach_width=7.0,sand_tint=(.80,.76,.76),grass_tint=(1.0,.96,.96),grass_tint_b=(1.35,1.18,1.10),rock_tint=(.80,.74,.76),
  clouds=.35,cloud_alpha=.55,high_clouds=.25,cloud_lit=(.62,.52,.50),cloud_dark=(.24,.19,.22),cloud_shadow=.25,veil=.10,veil_color=(.42,.30,.28),night_lights=1.0,glow_tints=[(1.0,.42,.10,.66),(1.0,.62,.22,.0),(1.0,.30,.08,1.0)],smoke_tint=(1.0,.90,.86),weather='embers',actor_light=(1.04,.95,.90),
  later=dict(sun_tint=(.86,.70,.68),shade_tint=(.32,.26,.34),haze_color=(.42,.22,.18),molten=1.25,veins=1.1,weather='ash',actor_light=(1.0,.88,.82)))
