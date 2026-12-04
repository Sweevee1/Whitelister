effect give @a[tag=fairy_target] minecraft:speed 30 0
execute at @a[tag=fairy_target] run particle minecraft:cloud ~ ~0.2 ~ 0.4 0.1 0.4 0.02 10
function fairy:power/fx_at_body
title @a[tag=fairy_target] actionbar [{text:"✦ ",color:"light_purple"},{selector:"@s",color:"light_purple"},{text:" gave you Speed",color:"light_purple"}]
title @s actionbar {text:"✦ Speed sent!",color:"light_purple"}
