# /trigger fairy_heal - Heal for the closest player (see power/pick_target).
scoreboard players set @s fairy_heal 0
scoreboard players enable @s fairy_heal
execute if score @s fairy_cd_heal matches 1.. run return run function fairy:power/cooldown_msg {score:"fairy_cd_heal",name:"Heal"}
execute unless function fairy:power/pick_target run return run function fairy:power/no_target
execute if entity @a[tag=fairy_recv,scores={fairy_recv_cd=1..}] run return run function fairy:power/recv_msg
function fairy:power/heal/run
function fairy:power/start_cooldown {power:"heal"}
function fairy:power/start_recv
