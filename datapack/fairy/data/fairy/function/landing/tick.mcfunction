# As + at a player who is floating down (see fairy:landing/start).
# Down on the ground, in a liquid or on a ladder or vine; or somebody lets them fly.
execute if predicate fairy:on_ground run return run function fairy:landing/done
execute if block ~ ~ ~ minecraft:water run return run function fairy:landing/done
execute if block ~ ~ ~ minecraft:lava run return run function fairy:landing/done
execute if block ~ ~ ~ #minecraft:climbable run return run function fairy:landing/done
execute if entity @s[gamemode=creative] run return run function fairy:landing/done
execute if entity @s[gamemode=spectator] run function fairy:landing/done
