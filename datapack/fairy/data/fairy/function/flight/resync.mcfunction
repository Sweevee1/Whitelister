# Every 4 ticks: if the fairy's real vertical speed is far from the model (they
# bumped a ceiling, got pushed, ...), trust the real one. Only while input has
# been steady long enough for ping not to matter.
execute store result score #y fairy_tmp run data get entity @s Pos[1] 100000
scoreboard players operation #d fairy_tmp = #y fairy_tmp
scoreboard players operation #d fairy_tmp -= @s fairy_y4
scoreboard players operation @s fairy_y4 = #y fairy_tmp
execute unless score @s fairy_steady matches 12.. run return 0
execute if score @s fairy_boost matches 1.. run return 0
scoreboard players operation #d fairy_tmp /= #4 fairy_cfg
scoreboard players operation #e fairy_tmp = #d fairy_tmp
scoreboard players operation #e fairy_tmp -= @s fairy_v
execute if score #e fairy_tmp matches -3000..3000 run return 0
scoreboard players operation @s fairy_v = #d fairy_tmp
