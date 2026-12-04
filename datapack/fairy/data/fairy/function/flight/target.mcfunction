# #T fairy_tmp = target vertical speed for the current state (1e-5 blocks/tick).
scoreboard players set #T fairy_tmp 0
execute if score @s fairy_fly matches 1 run scoreboard players operation #T fairy_tmp = #T fairy_cfg
execute if score @s fairy_fly matches 2 run scoreboard players operation #T fairy_tmp -= #T fairy_cfg
