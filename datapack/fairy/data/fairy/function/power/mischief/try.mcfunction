# Optional "mischief" power - DISABLED by default.
#
# The two files in this folder (try + run) are a template showing how to add your own
# power. mischief gives the streamer one second of Levitation.
#
# To enable it:
#  1. In fairy:load, add:
#       scoreboard objectives add fairy_mischief trigger
#       scoreboard objectives add fairy_cd_mischief dummy
#       execute unless score #cd_mischief fairy_cfg = #cd_mischief fairy_cfg run scoreboard players set #cd_mischief fairy_cfg 120
#  2. In power/check.mcfunction add:
#       execute if score @s fairy_mischief matches 1.. run function fairy:power/mischief/try
#     and in power/countdown.mcfunction:
#       scoreboard players remove @s[scores={fairy_cd_mischief=1..}] fairy_cd_mischief 1
#  3. Enable/disable the trigger next to the others in
#     player/enable_triggers.mcfunction and end.mcfunction.
#  4. Remove the leading "# " from the command lines below and in run.mcfunction.
#
# scoreboard players set @s fairy_mischief 0
# scoreboard players enable @s fairy_mischief
# execute if score @s fairy_cd_mischief matches 1.. run return run function fairy:power/cooldown_msg {score:"fairy_cd_mischief",name:"Mischief"}
# execute unless entity @a[tag=fairy_target,limit=1] run return run function fairy:power/no_target
# execute if score #gcd fairy_timer matches 1.. run return run function fairy:power/global_msg
# function fairy:power/mischief/run
# function fairy:power/start_cooldown {power:"mischief"}
# function fairy:power/start_global
