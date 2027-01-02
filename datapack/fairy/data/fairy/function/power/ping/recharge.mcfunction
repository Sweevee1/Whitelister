# One ping is back. Start the cooldown again if more are missing.
scoreboard players remove @s fairy_ping_used 1
execute if score @s fairy_ping_used matches 1.. run function fairy:power/start_cooldown {power:"ping"}
