# /trigger fairy_nightvision - Night Vision on the streamer.
scoreboard players set @s fairy_nightvision 0
scoreboard players enable @s fairy_nightvision
execute if score @s fairy_cd_nightvision matches 1.. run return run function fairy:power/cooldown_msg {score:"fairy_cd_nightvision",name:"Night Vision"}
execute unless entity @a[tag=fairy_target,limit=1] run return run function fairy:power/no_target
execute if score #gcd fairy_timer matches 1.. run return run function fairy:power/global_msg
function fairy:power/nightvision/run
function fairy:power/start_cooldown {power:"nightvision"}
function fairy:power/start_global
