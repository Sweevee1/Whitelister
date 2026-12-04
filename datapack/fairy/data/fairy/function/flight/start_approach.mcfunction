scoreboard players set @s fairy_boost 1
# Slowing a rise or speeding a descent needs positive (downward) gravity, which
# re-arms vanilla's "floating too long" kick (limit 80*0.08/gravity ticks, ~21 at
# worst) with the air time counted so far. Reset that first.
function fairy:flight/target
execute if score @s fairy_v > #T fairy_tmp if score @s fairy_air matches 12.. run function fairy:flight/reset_float
