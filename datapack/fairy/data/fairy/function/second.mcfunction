# Once per second, whether or not fairies are online.
# 1) Allay bodies, click shields and anchors from older versions of this pack
#    (the Disguises mod draws the allay now).
execute as @e[type=allay,tag=fairy_body] run function fairy:body/discard
execute as @e[type=interaction,tag=fairy_shield] run function fairy:body/discard
execute as @e[type=marker,tag=fairy_anchor] run function fairy:body/discard
# 2) Timed light blocks and ping markers (count down in seconds).
execute as @e[type=marker,tag=fairy_light] at @s run function fairy:light/tick
execute as @e[type=text_display,tag=fairy_ping] at @s run function fairy:ping/tick
# 3) Hostile mobs near fairies ignore them (see fairy:mob/calm); mobs that are
#    no longer near any fairy go back to normal.
execute as @a[tag=fairy] at @s as @e[type=#fairy:calmable,distance=..24,team=] run function fairy:mob/calm
execute as @e[tag=fairy_calm] at @s unless entity @a[tag=fairy,distance=..32] run function fairy:mob/uncalm
# 4) Filler and ability items never belong to non-fairies or on the ground.
clear @a[tag=!fairy] *[custom_data~{fairy_filler:1b}]
clear @a[tag=!fairy] *[custom_data~{fairy_item:1b}]
function fairy:filler/purge_drops
