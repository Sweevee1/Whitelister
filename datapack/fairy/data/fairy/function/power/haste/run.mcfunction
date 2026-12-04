effect give @a[tag=fairy_target] minecraft:haste 30 0
execute at @a[tag=fairy_target] run particle minecraft:wax_on ~ ~1.2 ~ 0.4 0.4 0.4 1 10
function fairy:power/fx_at_body
title @a[tag=fairy_target] actionbar [{text:"✦ ",color:"light_purple"},{selector:"@s",color:"light_purple"},{text:" gave you Haste",color:"light_purple"}]
title @s actionbar {text:"✦ Haste sent!",color:"light_purple"}
