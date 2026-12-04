scoreboard players operation #q fairy_tmp = #tick fairy_tmp
scoreboard players operation #q fairy_tmp %= #trail_ticks fairy_cfg
execute unless score #q fairy_tmp matches 0 run return 0
execute as @e[type=allay,tag=fairy_body] if score @s fairy_id = #cur fairy_tmp at @s run particle minecraft:end_rod ~ ~0.3 ~ 0.15 0.15 0.15 0.01 1
