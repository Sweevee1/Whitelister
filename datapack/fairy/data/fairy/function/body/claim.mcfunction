# As an online fairy: mark my body + shield as owned (not orphans).
scoreboard players operation #cur fairy_tmp = @s fairy_id
execute as @e[type=allay,tag=fairy_orphan] if score @s fairy_id = #cur fairy_tmp run tag @s remove fairy_orphan
execute as @e[type=interaction,tag=fairy_orphan] if score @s fairy_id = #cur fairy_tmp run tag @s remove fairy_orphan
