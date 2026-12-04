# In water or lava: no fairy gravity, vanilla swimming moves you.
scoreboard players set @s fairy_v 0
scoreboard players set @s fairy_boost 0
execute if score @s fairy_fly matches 3 run return 0
scoreboard players set @s fairy_fly 3
scoreboard players set #g fairy_tmp 0
function fairy:flight/set_g
