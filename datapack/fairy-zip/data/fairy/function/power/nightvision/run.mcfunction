effect give @a[tag=fairy_recv] minecraft:night_vision 60 0
execute at @a[tag=fairy_recv] run particle minecraft:glow ~ ~1.6 ~ 0.3 0.3 0.3 0 8
function fairy:power/fx_at_body
title @a[tag=fairy_recv] actionbar [{text:"✦ ",color:"light_purple"},{selector:"@s",color:"light_purple"},{text:" gave you Night Vision",color:"light_purple"}]
title @s actionbar {text:"✦ Night Vision sent!",color:"light_purple"}
