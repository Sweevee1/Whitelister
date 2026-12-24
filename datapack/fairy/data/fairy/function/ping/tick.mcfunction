# As + at a ping marker, once per second.
particle minecraft:end_rod ~ ~ ~ 0.2 0.2 0.2 0.02 4 force
scoreboard players remove @s fairy_timer 1
execute if score @s fairy_timer matches ..0 run kill @s
