scoreboard players operation #body fairy_tmp = @s fairy_id
scoreboard players set #found fairy_tmp 0
execute as @a[tag=fairy] if score @s fairy_id = #body fairy_tmp run scoreboard players set #found fairy_tmp 1
execute if score #found fairy_tmp matches 0 run return run function fairy:body/discard
# Right-clicking an allay gives it the item: hand it back.
execute if items entity @s weapon.mainhand * run function fairy:body/give_back
