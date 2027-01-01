# /trigger fairy_light - a temporary light block (level 15) where the fairy is.
scoreboard players set @s fairy_light 0
scoreboard players enable @s fairy_light
execute if score @s fairy_cd_light matches 1.. run return run function fairy:power/cooldown_msg {score:"fairy_cd_light",name:"Light"}
execute unless block ~ ~ ~ #minecraft:air run return run title @s actionbar {text:"✦ No room for a light here (needs open air)",color:"gray"}
function fairy:power/light/run
function fairy:power/start_cooldown {power:"light"}
