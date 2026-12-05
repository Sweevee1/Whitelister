# /trigger fairy_speed - Speed for the closest player (see power/pick_target).
scoreboard players set @s fairy_speed 0
scoreboard players enable @s fairy_speed
execute if score @s fairy_cd_speed matches 1.. run return run function fairy:power/cooldown_msg {score:"fairy_cd_speed",name:"Speed"}
execute unless function fairy:power/pick_target run return run function fairy:power/no_target
execute if entity @a[tag=fairy_recv,scores={fairy_recv_cd=1..}] run return run function fairy:power/recv_msg
function fairy:power/speed/run
function fairy:power/start_cooldown {power:"speed"}
function fairy:power/start_recv
