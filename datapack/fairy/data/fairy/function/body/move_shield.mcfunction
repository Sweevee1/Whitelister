scoreboard players add #found fairy_tmp 1
execute if score #found fairy_tmp matches 2.. run return run function fairy:body/discard
# Same spot as the body, slightly lower so the box fully wraps the allay.
execute rotated ~ 0 run tp @s ^ ^1.1 ^-0.7
