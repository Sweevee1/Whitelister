# Stop at the first solid block, at unloaded terrain, or after 64 blocks.
execute unless loaded ~ ~ ~ run return run function fairy:ping/hit
execute unless block ~ ~ ~ #fairy:ray_passable run return run function fairy:ping/hit
scoreboard players remove #steps fairy_tmp 1
execute if score #steps fairy_tmp matches ..0 run return run function fairy:ping/hit
execute positioned ^ ^ ^0.5 run function fairy:ping/step
