# Quietly remove a body/shield: a little poof, then out of the world (no death
# animation, no drops).
execute at @s[type=allay] run particle minecraft:end_rod ~ ~0.3 ~ 0.2 0.2 0.2 0.03 8
tag @s remove fairy_body
tag @s remove fairy_shield
tp @s ~ -10000 ~
kill @s
