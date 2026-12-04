# /trigger fairy_haste - Haste on the streamer.
scoreboard players set @s fairy_haste 0
scoreboard players enable @s fairy_haste
execute if score @s fairy_cd_haste matches 1.. run return run function fairy:power/cooldown_msg {score:"fairy_cd_haste",name:"Haste"}
execute unless entity @a[tag=fairy_target,limit=1] run return run function fairy:power/no_target
execute if score #gcd fairy_timer matches 1.. run return run function fairy:power/global_msg
function fairy:power/haste/run
function fairy:power/start_cooldown {power:"haste"}
function fairy:power/start_global
