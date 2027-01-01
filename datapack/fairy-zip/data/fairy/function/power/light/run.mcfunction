# Context: as + at the fairy. The only power that places a block; its marker
# removes it again after #light_secs (see fairy:light/tick).
setblock ~ ~ ~ minecraft:light[level=15]
summon minecraft:marker ~ ~ ~ {Tags:["fairy_light","fairy_new"]}
scoreboard players operation @e[type=marker,tag=fairy_new] fairy_timer = #light_secs fairy_cfg
tag @e[type=marker,tag=fairy_new] remove fairy_new
particle minecraft:end_rod ~ ~0.5 ~ 0.3 0.3 0.3 0.02 12
function fairy:power/fx_at_body
title @s actionbar {text:"✦ Let there be light!",color:"yellow"}
