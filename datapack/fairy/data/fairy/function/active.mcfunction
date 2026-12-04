# Runs every tick while at least one fairy is online.
scoreboard players operation #q4 fairy_tmp = #tick fairy_tmp
scoreboard players operation #q4 fairy_tmp %= #4 fairy_cfg
execute as @a[tag=fairy] at @s run function fairy:player/tick
# Dropped filler items vanish (checked every 5 ticks).
scoreboard players operation #q fairy_tmp = #tick fairy_tmp
scoreboard players operation #q fairy_tmp %= #5 fairy_cfg
execute if score #q fairy_tmp matches 0 run function fairy:filler/purge_drops
