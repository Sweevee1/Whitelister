# Context: as body, at owner (position + rotation of the owner).
scoreboard players add #found fairy_tmp 1
execute if score #found fairy_tmp matches 2.. run return run function fairy:body/discard
# Chest height, facing where the owner faces. (Tune the 0.6 to taste.)
tp @s ~ ~0.6 ~ ~ ~
