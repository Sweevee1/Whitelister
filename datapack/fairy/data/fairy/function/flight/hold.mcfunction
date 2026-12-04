# Boost done: hold the target speed (0 when hovering).
scoreboard players set #g fairy_tmp 0
execute if score @s fairy_fly matches 1 run scoreboard players operation #g fairy_tmp = #hold_up fairy_cfg
execute if score @s fairy_fly matches 2 run scoreboard players operation #g fairy_tmp = #hold_dn fairy_cfg
function fairy:flight/set_g
