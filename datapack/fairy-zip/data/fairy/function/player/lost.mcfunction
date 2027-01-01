execute unless entity @a[tag=!fairy,gamemode=!spectator,limit=1] run return 0
scoreboard players set #lost fairy_tmp 2
execute if entity @p[tag=!fairy,gamemode=!spectator] run scoreboard players set #lost fairy_tmp 3
execute if score #lost fairy_tmp matches 3 at @p[tag=!fairy,gamemode=!spectator] run tp @s ~ ~2 ~
execute if score #lost fairy_tmp matches 2 at @a[tag=!fairy,gamemode=!spectator,limit=1] run tp @s ~ ~2 ~
title @s actionbar {text:"✦ Too far from the other players",color:"light_purple"}
