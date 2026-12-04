# Context: as + at the owner fairy, #cur fairy_tmp = owner's fairy_id.
# Moves this fairy's allay body (and its click shield) to the owner. If the
# body is missing, a new one is summoned. Extra copies are removed.
scoreboard players set #found fairy_tmp 0
execute as @e[type=allay,tag=fairy_body] if score @s fairy_id = #cur fairy_tmp run function fairy:body/move
execute if score #found fairy_tmp matches 0 run function fairy:body/summon
scoreboard players set #found fairy_tmp 0
execute as @e[type=interaction,tag=fairy_shield] if score @s fairy_id = #cur fairy_tmp run function fairy:body/move_shield
execute if score #found fairy_tmp matches 0 run function fairy:body/summon_shield
