# Raycast from the eyes in 0.5-block steps: 128 steps = 64 blocks.
scoreboard players set #steps fairy_tmp 128
execute anchored eyes positioned ^ ^ ^ run function fairy:ping/step
function fairy:power/fx_at_body
