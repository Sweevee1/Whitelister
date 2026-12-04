# Approximates vanilla's floating counter (it only ever overcounts).
# Context: as + at the fairy, every tick.
execute if predicate fairy:on_ground run return run scoreboard players set @s fairy_air 0
scoreboard players add @s fairy_air 1
# Long slow sink (e.g. through water): reset before vanilla's limit.
execute if score @s fairy_fly matches 2 if score @s fairy_air >= #sink_air_max fairy_cfg run function fairy:flight/reset_float
