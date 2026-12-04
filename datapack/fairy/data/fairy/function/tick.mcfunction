# fairy:tick - every game tick. Cheap when no fairies are online: just a
# counter, the global cooldown and a once-per-second housekeeping pass.
scoreboard players add #tick fairy_tmp 1
execute if score #gcd fairy_timer matches 1.. run scoreboard players remove #gcd fairy_timer 1

scoreboard players operation #sec fairy_tmp = #tick fairy_tmp
scoreboard players operation #sec fairy_tmp %= #20 fairy_cfg
execute if score #sec fairy_tmp matches 0 run function fairy:second

execute if entity @a[tag=fairy,limit=1] run function fairy:active
