# fairy:tick - every game tick. Cheap when no fairies are online: just a
# counter, receive cooldowns and a once-per-second housekeeping pass.
scoreboard players add #tick fairy_tmp 1
# Per-player buff receive cooldowns (see power/start_recv).
scoreboard players remove @a[scores={fairy_recv_cd=1..}] fairy_recv_cd 1

scoreboard players operation #sec fairy_tmp = #tick fairy_tmp
scoreboard players operation #sec fairy_tmp %= #20 fairy_cfg
execute if score #sec fairy_tmp matches 0 run function fairy:second

# Ex-fairies on their way down.
execute as @a[tag=fairy_landing] at @s run function fairy:landing/tick

execute if entity @a[tag=fairy,limit=1] run function fairy:active
