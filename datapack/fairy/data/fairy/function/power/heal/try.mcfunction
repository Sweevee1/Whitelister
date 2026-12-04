# /trigger fairy_heal - Heal on the streamer.
scoreboard players set @s fairy_heal 0
scoreboard players enable @s fairy_heal
execute if score @s fairy_cd_heal matches 1.. run return run function fairy:power/cooldown_msg {score:"fairy_cd_heal",name:"Heal"}
execute unless entity @a[tag=fairy_target,limit=1] run return run function fairy:power/no_target
execute if score #gcd fairy_timer matches 1.. run return run function fairy:power/global_msg
function fairy:power/heal/run
function fairy:power/start_cooldown {power:"heal"}
function fairy:power/start_global
