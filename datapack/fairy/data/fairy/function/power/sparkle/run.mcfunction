# As the fairy, positioned at its allay. Particles for everyone else only.
tag @s add fairy_me
particle minecraft:end_rod ~ ~0.3 ~ 0.4 0.4 0.4 0.12 30 normal @a[tag=!fairy_me]
particle minecraft:wax_off ~ ~0.3 ~ 0.7 0.7 0.7 1 30 normal @a[tag=!fairy_me]
particle minecraft:electric_spark ~ ~0.3 ~ 0.5 0.5 0.5 0.3 15 normal @a[tag=!fairy_me]
tag @s remove fairy_me
playsound minecraft:block.amethyst_block.resonate player @a ~ ~ ~ 1 1.5
playsound minecraft:block.bell.use player @a ~ ~ ~ 0.4 2
