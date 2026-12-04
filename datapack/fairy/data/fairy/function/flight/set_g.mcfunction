# Sets total gravity to #g fairy_tmp (1e-5 blocks/tick^2).
# Modifier = gravity - 0.08 (vanilla base), add_value.
scoreboard players operation @s fairy_g = #g fairy_tmp
scoreboard players operation #m fairy_tmp = #g fairy_tmp
scoreboard players remove #m fairy_tmp 8000
execute store result storage fairy:tmp grav.v double 0.00001 run scoreboard players get #m fairy_tmp
function fairy:flight/apply with storage fairy:tmp grav
