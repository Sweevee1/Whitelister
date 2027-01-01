scoreboard players add #tick fairy_tmp 1
scoreboard players remove @a[scores={fairy_recv_cd=1..}] fairy_recv_cd 1
scoreboard players operation #sec fairy_tmp = #tick fairy_tmp
scoreboard players operation #sec fairy_tmp %= #20 fairy_cfg
execute if score #sec fairy_tmp matches 0 run function fairy:second
execute as @a[tag=fairy_landing] at @s run function fairy:landing/tick
# Allays whose fairy has left.
execute as @e[type=minecraft:allay,tag=fairy_body] at @s run function fairy:body/check
execute as @a[tag=fairy] at @s run function fairy:player/tick
