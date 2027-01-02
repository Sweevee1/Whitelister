# Per-fairy cooldowns tick down. A cooldown on its last tick (1) ends first:
# its icon goes and its item's bar fills (see cooldown/done).
# A ping cooldown gives back one ping, and starts again while more are missing.
execute if score @s fairy_cd_heal matches 1 run function fairy:cooldown/done with storage fairy:powers heal
execute if score @s fairy_cd_speed matches 1 run function fairy:cooldown/done with storage fairy:powers speed
execute if score @s fairy_cd_haste matches 1 run function fairy:cooldown/done with storage fairy:powers haste
execute if score @s fairy_cd_nightvision matches 1 run function fairy:cooldown/done with storage fairy:powers nightvision
execute if score @s fairy_cd_light matches 1 run function fairy:cooldown/done with storage fairy:powers light
execute if score @s fairy_cd_ping matches 1 run function fairy:cooldown/done with storage fairy:powers ping
execute if score @s fairy_cd_sparkle matches 1 run function fairy:cooldown/done with storage fairy:powers sparkle
execute if score @s fairy_cd_speed matches 1 run attribute @s minecraft:movement_speed modifier remove fairy:speed_icon_cancel
scoreboard players remove @s[scores={fairy_cd_heal=1..}] fairy_cd_heal 1
scoreboard players remove @s[scores={fairy_cd_speed=1..}] fairy_cd_speed 1
scoreboard players remove @s[scores={fairy_cd_haste=1..}] fairy_cd_haste 1
scoreboard players remove @s[scores={fairy_cd_nightvision=1..}] fairy_cd_nightvision 1
scoreboard players remove @s[scores={fairy_cd_light=1..}] fairy_cd_light 1
scoreboard players remove @s[scores={fairy_cd_ping=1..}] fairy_cd_ping 1
scoreboard players remove @s[scores={fairy_cd_sparkle=1..}] fairy_cd_sparkle 1
execute if score @s fairy_cd_ping matches 0 if score @s fairy_ping_used matches 1.. run function fairy:power/ping/recharge
