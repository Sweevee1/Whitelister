# Make @s a normal player again. Safe on players who were never fairies.
execute unless entity @s[type=player] run return fail
execute unless entity @s[tag=fairy] run return 0
execute if entity @s[gamemode=spectator] run function fairy:home/return
gamemode survival @s[gamemode=spectator]
gamemode survival @s[gamemode=adventure]
function fairy:landing/start
tag @s remove fairy
team leave @s[team=fairies]
scoreboard players reset @s fairy_heal
scoreboard players reset @s fairy_cd_heal
scoreboard players reset @s fairy_speed
scoreboard players reset @s fairy_cd_speed
scoreboard players reset @s fairy_haste
scoreboard players reset @s fairy_cd_haste
scoreboard players reset @s fairy_nightvision
scoreboard players reset @s fairy_cd_nightvision
scoreboard players reset @s fairy_light
scoreboard players reset @s fairy_cd_light
scoreboard players reset @s fairy_ping
scoreboard players reset @s fairy_cd_ping
scoreboard players reset @s fairy_sparkle
scoreboard players reset @s fairy_cd_sparkle

tellraw @s [{text:"✦ Your fairy magic fades. Thanks for visiting!",color:"light_purple"}]
