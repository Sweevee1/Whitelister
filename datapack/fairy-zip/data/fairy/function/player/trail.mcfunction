scoreboard players operation #q fairy_tmp = #tick fairy_tmp
scoreboard players operation #q fairy_tmp %= #trail_ticks fairy_cfg
execute unless score #q fairy_tmp matches 0 run return 0
tag @s add fairy_me
particle minecraft:end_rod ~ ~0.4 ~ 0.15 0.15 0.15 0.01 1 normal @a[tag=!fairy_me]
tag @s remove fairy_me
