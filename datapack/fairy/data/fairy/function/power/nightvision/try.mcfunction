# /trigger fairy_nightvision - Night Vision for the closest player (see power/pick_target).
scoreboard players set @s fairy_nightvision 0
scoreboard players enable @s fairy_nightvision
execute if score @s fairy_cd_nightvision matches 1.. run return run function fairy:power/cooldown_msg {score:"fairy_cd_nightvision",name:"Night Vision"}
execute unless function fairy:power/pick_target run return run function fairy:power/no_target
execute if entity @a[tag=fairy_recv,scores={fairy_recv_cd=1..}] run return run function fairy:power/recv_msg
function fairy:power/nightvision/run
function fairy:power/start_cooldown {power:"nightvision"}
function fairy:power/start_recv
