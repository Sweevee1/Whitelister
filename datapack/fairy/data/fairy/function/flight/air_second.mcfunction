# Once a second. Vanilla stops counting while you drop faster than 0.03125
# blocks/tick; if we fell more than 1 block in the last second, do the same.
execute store result score #y fairy_tmp run data get entity @s Pos[1] 100
scoreboard players operation #d fairy_tmp = @s fairy_ay
scoreboard players operation #d fairy_tmp -= #y fairy_tmp
scoreboard players operation @s fairy_ay = #y fairy_tmp
execute if score #d fairy_tmp matches 100.. run scoreboard players set @s fairy_air 0
