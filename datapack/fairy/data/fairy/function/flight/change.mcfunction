scoreboard players operation @s fairy_fly = #new fairy_tmp
scoreboard players set @s fairy_settle 0
execute if score @s fairy_fly matches 1 run return run function fairy:flight/rise with storage fairy:config derived
execute if score @s fairy_fly matches 2 run return run function fairy:flight/sink with storage fairy:config derived
# Hover: zero gravity, then settle any leftover vertical speed.
function fairy:flight/hover with storage fairy:config derived
execute store result score @s fairy_py run data get entity @s Pos[1] 10000
scoreboard players operation @s fairy_settle = #settle_ticks fairy_cfg
