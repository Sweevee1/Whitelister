# As the player: remove my body + shield.
scoreboard players operation #cur fairy_tmp = @s fairy_id
execute as @e[type=allay,tag=fairy_body] if score @s fairy_id = #cur fairy_tmp run function fairy:body/discard
execute as @e[type=interaction,tag=fairy_shield] if score @s fairy_id = #cur fairy_tmp run function fairy:body/discard
