# As + at a fairy_light marker, once per second. When time is up, remove the
# light, but only if it is still our light block (never touch a changed block).
scoreboard players remove @s fairy_timer 1
execute if score @s fairy_timer matches 1.. run return 0
execute if block ~ ~ ~ minecraft:light[level=15,waterlogged=false] run setblock ~ ~ ~ minecraft:air
execute if block ~ ~ ~ minecraft:light[level=15,waterlogged=true] run setblock ~ ~ ~ minecraft:water
kill @s
