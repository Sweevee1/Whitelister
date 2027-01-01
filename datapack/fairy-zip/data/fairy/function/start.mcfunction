# Make @s a fairy. Safe to run again.
execute unless entity @s[type=player] run return fail
execute if entity @s[tag=fairy_landing] run function fairy:landing/done
execute unless score @s fairy_id matches 1.. store result score @s fairy_id run scoreboard players add #next fairy_id 1
# Remember where they stood: they go back there when the role ends, because a spectator can
# be inside a wall.
execute unless entity @s[tag=fairy] run function fairy:home/save
tag @s add fairy
gamemode spectator @s
team join fairies @s
function fairy:player/enable_triggers
execute at @s run playsound minecraft:block.amethyst_block.chime player @a ~ ~ ~ 1 1.4
execute at @s run playsound minecraft:entity.allay.ambient_without_item player @a ~ ~ ~ 0.8 1.2
function fairy:player/welcome
