scoreboard players operation #cur fairy_tmp = @s fairy_id
gamemode spectator @s[gamemode=!spectator]
# Out of what is loaded, or falling out of the world: back to a real player.
scoreboard players set #lost fairy_tmp 0
execute positioned ~ 64 ~ unless loaded ~ ~ ~ run scoreboard players set #lost fairy_tmp 1
execute if dimension minecraft:overworld if entity @s[y=-4096,dy=3996] run scoreboard players set #lost fairy_tmp 1
execute unless dimension minecraft:overworld if entity @s[y=-4096,dy=4066] run scoreboard players set #lost fairy_tmp 1
execute if score #lost fairy_tmp matches 1 run return run function fairy:player/lost
# The allay that everyone else sees. It trails a little, so it flies below the fairy to stay
# out of their own view, except where that would put it in the ground.
execute as @e[type=minecraft:allay,tag=fairy_body] if score @s fairy_id = #cur fairy_tmp run tag @s add fairy_cur
execute unless entity @e[type=minecraft:allay,tag=fairy_cur] run function fairy:body/new
execute store result score #n fairy_tmp if entity @e[type=minecraft:allay,tag=fairy_cur]
execute if score #n fairy_tmp matches 2.. run kill @e[type=minecraft:allay,tag=fairy_cur,limit=1,sort=furthest]
execute if block ~ ~-0.5 ~ #minecraft:air run tp @e[type=minecraft:allay,tag=fairy_cur] ~ ~-0.5 ~ ~ 0
execute unless block ~ ~-0.5 ~ #minecraft:air run tp @e[type=minecraft:allay,tag=fairy_cur] ~ ~0.1 ~ ~ 0
tag @e[type=minecraft:allay,tag=fairy_cur] remove fairy_cur
function fairy:power/check
function fairy:power/countdown
execute if score #trail_ticks fairy_cfg matches 1.. run function fairy:player/trail
