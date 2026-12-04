# Context: as body, at owner (position + rotation of the owner).
scoreboard players add #found fairy_tmp 1
execute if score #found fairy_tmp matches 2.. run return run function fairy:body/discard
# Just behind the owner's head, using yaw only. Anything behind the camera is
# never rendered in first person (whatever the pitch or FOV), so the fairy
# doesn't see their own allay, while other players and third person do.
# Tune: ^1.25 = height of the allay's feet above the player's feet (eyes are at
# 1.62), ^-0.7 = how far behind. Keep it >= 0.6 behind so no part of the model
# can reach the camera's front half.
execute rotated ~ 0 run tp @s ^ ^1.25 ^-0.7 ~ 0
