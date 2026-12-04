scoreboard players add #found fairy_tmp 1
execute if score #found fairy_tmp matches 2.. run return run function fairy:body/discard
# Slightly below the body so the box fully wraps the allay (0.35 x 0.6).
tp @s ~ ~0.45 ~
