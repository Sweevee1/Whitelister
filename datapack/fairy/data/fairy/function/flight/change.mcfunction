# Input changed: boost to the new target speed over exactly 3 ticks, then hold.
scoreboard players operation @s fairy_fly = #new fairy_tmp
scoreboard players set @s fairy_steady 0
scoreboard players set #T fairy_tmp 0
execute if score #new fairy_tmp matches 1 run scoreboard players operation #T fairy_tmp = #T fairy_cfg
execute if score #new fairy_tmp matches 2 run scoreboard players operation #T fairy_tmp -= #T fairy_cfg
# After 3 ticks of gravity g: v3 = F^3 v - g (F + F^2 + F^3)
#   ->  g = (F^3 v - T) / S
scoreboard players operation #g fairy_tmp = @s fairy_v
scoreboard players operation #g fairy_tmp *= #F3 fairy_cfg
scoreboard players operation #g fairy_tmp /= #10000 fairy_cfg
scoreboard players operation #g fairy_tmp -= #T fairy_tmp
scoreboard players operation #g fairy_tmp *= #10000 fairy_cfg
scoreboard players operation #g fairy_tmp /= #S fairy_cfg
scoreboard players set @s fairy_boost 3
# Positive gravity re-arms vanilla's "floating too long" kick (limit 80*0.08/g
# ticks, ~23 for the strongest boost at 8 b/s) with the air time counted so far,
# so reset that first.
execute if score #g fairy_tmp matches 1.. if score @s fairy_air matches 15.. run function fairy:flight/reset_float
function fairy:flight/set_g
