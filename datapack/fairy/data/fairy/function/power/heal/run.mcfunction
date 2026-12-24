effect give @a[tag=fairy_recv] minecraft:regeneration 10 0
execute at @a[tag=fairy_recv] run particle minecraft:heart ~ ~1.2 ~ 0.5 0.5 0.5 0 8
execute at @a[tag=fairy_recv] run playsound minecraft:block.amethyst_block.chime player @a ~ ~ ~ 1 1.2
function fairy:power/fx_at_body
title @a[tag=fairy_recv] actionbar [{text:"✦ ",color:"light_purple"},{selector:"@s",color:"light_purple"},{text:" healed you",color:"light_purple"}]
title @s actionbar {text:"✦ Heal sent!",color:"light_purple"}
