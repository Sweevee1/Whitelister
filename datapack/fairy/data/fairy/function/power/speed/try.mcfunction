# /trigger fairy_speed - Speed on the streamer.
scoreboard players set @s fairy_speed 0
scoreboard players enable @s fairy_speed
execute if score @s fairy_cd_speed matches 1.. run return run function fairy:power/cooldown_msg {score:"fairy_cd_speed",name:"Speed"}
execute unless entity @a[tag=fairy_target,limit=1] run return run function fairy:power/no_target
execute if score #gcd fairy_timer matches 1.. run return run function fairy:power/global_msg
function fairy:power/speed/run
function fairy:power/start_cooldown {power:"speed"}
function fairy:power/start_global
