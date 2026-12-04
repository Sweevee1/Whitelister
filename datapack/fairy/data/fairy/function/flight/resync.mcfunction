# Every 4 ticks: compare the model with the fairy's real vertical speed. Packets
# and ticks don't line up perfectly, and ceilings stop you, so small errors
# happen; when the real speed is off by more than 0.006 blocks/tick, trust it
# and steer back toward the target. Only 8+ ticks after the last gravity
# change, so the (slightly delayed) positions don't include the change itself.
execute store result score #y fairy_tmp run data get entity @s Pos[1] 100000
scoreboard players operation #d fairy_tmp = #y fairy_tmp
scoreboard players operation #d fairy_tmp -= @s fairy_y4
scoreboard players operation @s fairy_y4 = #y fairy_tmp
execute unless score @s fairy_steady matches 8.. run return 0
execute if score @s fairy_boost matches 1 run return 0
scoreboard players operation #d fairy_tmp /= #4 fairy_cfg
scoreboard players operation #e fairy_tmp = #d fairy_tmp
scoreboard players operation #e fairy_tmp -= @s fairy_v
execute if score #e fairy_tmp matches -600..600 run return 0
scoreboard players operation @s fairy_v = #d fairy_tmp
function fairy:flight/target
scoreboard players operation #e fairy_tmp = @s fairy_v
scoreboard players operation #e fairy_tmp -= #T fairy_tmp
execute unless score #e fairy_tmp matches -600..600 run function fairy:flight/start_approach
