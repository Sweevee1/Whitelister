# /trigger fairy_haste - Haste for the closest player (see power/pick_target).
scoreboard players set @s fairy_haste 0
scoreboard players enable @s fairy_haste
execute if score @s fairy_cd_haste matches 1.. run return run function fairy:power/cooldown_msg {score:"fairy_cd_haste",name:"Haste"}
execute unless function fairy:power/pick_target run return run function fairy:power/no_target
execute if entity @a[tag=fairy_recv,scores={fairy_recv_cd=1..}] run return run function fairy:power/recv_msg
function fairy:power/haste/run
function fairy:power/start_cooldown {power:"haste"}
function fairy:power/start_recv
