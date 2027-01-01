execute if score @s fairy_cd_heal matches 1 run title @s actionbar {text:"✦ Heal is ready",color:"light_purple"}
scoreboard players remove @s[scores={fairy_cd_heal=1..}] fairy_cd_heal 1
execute if score @s fairy_cd_speed matches 1 run title @s actionbar {text:"✦ Speed is ready",color:"light_purple"}
scoreboard players remove @s[scores={fairy_cd_speed=1..}] fairy_cd_speed 1
execute if score @s fairy_cd_haste matches 1 run title @s actionbar {text:"✦ Haste is ready",color:"light_purple"}
scoreboard players remove @s[scores={fairy_cd_haste=1..}] fairy_cd_haste 1
execute if score @s fairy_cd_nightvision matches 1 run title @s actionbar {text:"✦ Night Vision is ready",color:"light_purple"}
scoreboard players remove @s[scores={fairy_cd_nightvision=1..}] fairy_cd_nightvision 1
execute if score @s fairy_cd_light matches 1 run title @s actionbar {text:"✦ Light is ready",color:"light_purple"}
scoreboard players remove @s[scores={fairy_cd_light=1..}] fairy_cd_light 1
execute if score @s fairy_cd_ping matches 1 run title @s actionbar {text:"✦ Ping is ready",color:"light_purple"}
scoreboard players remove @s[scores={fairy_cd_ping=1..}] fairy_cd_ping 1
execute if score @s fairy_cd_sparkle matches 1 run title @s actionbar {text:"✦ Sparkle is ready",color:"light_purple"}
scoreboard players remove @s[scores={fairy_cd_sparkle=1..}] fairy_cd_sparkle 1
