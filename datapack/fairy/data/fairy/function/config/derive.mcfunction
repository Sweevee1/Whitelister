# Turns config gravity/drag values into attribute modifier amounts.
# Gravity modifier = target gravity - 0.08 (vanilla base), add_value.
# Values are handled in millionths (1e-6) on the scoreboard.
execute store result score #v fairy_tmp run data get storage fairy:config rise_gravity 1000000
# Minimum strength 0.0031 (see the note in fairy:load).
execute if score #v fairy_tmp matches -3099.. run scoreboard players set #v fairy_tmp -3100
scoreboard players remove #v fairy_tmp 80000
execute store result storage fairy:config derived.rise double 0.000001 run scoreboard players get #v fairy_tmp

execute store result score #v fairy_tmp run data get storage fairy:config sink_gravity 1000000
execute if score #v fairy_tmp matches ..3099 run scoreboard players set #v fairy_tmp 3100
scoreboard players remove #v fairy_tmp 80000
execute store result storage fairy:config derived.sink double 0.000001 run scoreboard players get #v fairy_tmp

data modify storage fairy:config derived.hover set value -0.08d

# Air drag modifier = air_drag - 1, add_multiplied_base.
execute store result score #v fairy_tmp run data get storage fairy:config air_drag 1000000
scoreboard players remove #v fairy_tmp 1000000
execute store result storage fairy:config derived.drag double 0.000001 run scoreboard players get #v fairy_tmp
