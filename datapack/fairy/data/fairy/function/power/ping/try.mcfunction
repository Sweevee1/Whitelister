# /trigger fairy_ping - mark the block the fairy is looking at (up to 64 blocks).
scoreboard players set @s fairy_ping 0
scoreboard players enable @s fairy_ping
execute if score @s fairy_cd_ping matches 1.. run return run function fairy:power/cooldown_msg {score:"fairy_cd_ping",name:"Ping"}
function fairy:power/ping/run
function fairy:power/start_cooldown {power:"ping"}
