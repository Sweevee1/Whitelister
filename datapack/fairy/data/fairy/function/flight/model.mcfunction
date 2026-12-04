# Mirror the client's vertical physics (LivingEntity):
#   |v| < 0.003 -> 0, then v = (v - gravity) * F
execute if score @s fairy_v matches -299..299 run scoreboard players set @s fairy_v 0
scoreboard players operation @s fairy_v -= @s fairy_g
scoreboard players operation @s fairy_v *= #F fairy_cfg
scoreboard players operation @s fairy_v /= #10000 fairy_cfg
