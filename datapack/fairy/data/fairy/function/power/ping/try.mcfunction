# /trigger fairy_ping - mark the block the fairy is looking at (up to 64 blocks).
# A fairy holds #ping_charges pings. The cooldown brings them back one at a time.
scoreboard players set @s fairy_ping 0
scoreboard players enable @s fairy_ping
execute if score @s fairy_cd_ping matches 1.. if score @s fairy_ping_used >= #ping_charges fairy_cfg run return run function fairy:power/cooldown_msg {score:"fairy_cd_ping",name:"Ping"}
function fairy:power/ping/run
scoreboard players add @s fairy_ping_used 1
execute unless score @s fairy_cd_ping matches 1.. run function fairy:power/start_cooldown {power:"ping"}
scoreboard players operation @s fairy_msg = #ping_charges fairy_cfg
scoreboard players operation @s fairy_msg -= @s fairy_ping_used
title @s actionbar [{text:"✦ Pings left: ",color:"gray"},{score:{name:"@s",objective:"fairy_msg"},color:"white"}]
