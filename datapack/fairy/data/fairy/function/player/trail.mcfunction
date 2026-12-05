scoreboard players operation #q fairy_tmp = #tick fairy_tmp
scoreboard players operation #q fairy_tmp %= #trail_ticks fairy_cfg
execute unless score #q fairy_tmp matches 0 run return 0
# At the allay (1 block up), for everyone but the fairy itself.
tag @s add fairy_me
particle minecraft:end_rod ~ ~1.3 ~ 0.15 0.15 0.15 0.01 1 normal @a[tag=!fairy_me]
tag @s remove fairy_me
