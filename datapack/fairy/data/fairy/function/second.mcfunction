# Once per second, whether or not fairies are online.
# 1) Remove bodies/shields whose owner is offline or no longer a fairy.
tag @e[type=allay,tag=fairy_body] add fairy_orphan
tag @e[type=interaction,tag=fairy_shield] add fairy_orphan
execute as @a[tag=fairy] run function fairy:body/claim
execute as @e[type=allay,tag=fairy_orphan] run function fairy:body/discard
execute as @e[type=interaction,tag=fairy_orphan] run function fairy:body/discard
# 2) Timed light blocks and ping markers (count down in seconds).
execute as @e[type=marker,tag=fairy_light] at @s run function fairy:light/tick
execute as @e[type=text_display,tag=fairy_ping] at @s run function fairy:ping/tick
# 3) Hostile mobs near fairies ignore them (see fairy:mob/calm); mobs that are
#    no longer near any fairy go back to normal.
execute as @a[tag=fairy] at @s as @e[type=#fairy:calmable,distance=..24,team=] run function fairy:mob/calm
execute as @e[tag=fairy_calm] at @s unless entity @a[tag=fairy,distance=..32] run function fairy:mob/uncalm
# 4) Filler items never belong to non-fairies or on the ground.
clear @a[tag=!fairy] *[custom_data~{fairy_filler:1b}]
function fairy:filler/purge_drops
