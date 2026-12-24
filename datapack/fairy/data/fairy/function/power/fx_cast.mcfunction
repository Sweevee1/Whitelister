# As the fairy, positioned at its allay: a little "spell" flourish. The
# particles go to everyone but the fairy, so they never cover its own view.
tag @s add fairy_me
particle minecraft:wax_off ~ ~0.3 ~ 0.3 0.3 0.3 1 12 normal @a[tag=!fairy_me]
particle minecraft:end_rod ~ ~0.3 ~ 0.2 0.2 0.2 0.05 6 normal @a[tag=!fairy_me]
tag @s remove fairy_me
playsound minecraft:entity.allay.item_given player @a ~ ~ ~ 0.8 1.3
