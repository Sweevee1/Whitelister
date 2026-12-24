# /trigger fairy_sparkle - just for fun.
scoreboard players set @s fairy_sparkle 0
scoreboard players enable @s fairy_sparkle
execute if score @s fairy_cd_sparkle matches 1.. run return run function fairy:power/cooldown_msg {score:"fairy_cd_sparkle",name:"Sparkle"}
execute positioned ~ ~1 ~ run function fairy:power/sparkle/run
function fairy:power/start_cooldown {power:"sparkle"}
