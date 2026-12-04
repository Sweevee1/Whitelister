# As the fairy: play the cast flourish at my allay body.
execute as @e[type=allay,tag=fairy_body] if score @s fairy_id = #cur fairy_tmp at @s run function fairy:power/fx_cast
