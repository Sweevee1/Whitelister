# The fairy right-clicked a carrot on a stick (every ability item is one).
# Pass it on as the matching /trigger, so items and triggers share one path
# (cooldowns, the global cooldown and messages in power/<name>/try).
scoreboard players set @s fairy_use 0
execute if items entity @s weapon.mainhand *[custom_data~{fairy_power:"heal"}] run return run scoreboard players set @s fairy_heal 1
execute if items entity @s weapon.mainhand *[custom_data~{fairy_power:"speed"}] run return run scoreboard players set @s fairy_speed 1
execute if items entity @s weapon.mainhand *[custom_data~{fairy_power:"haste"}] run return run scoreboard players set @s fairy_haste 1
execute if items entity @s weapon.mainhand *[custom_data~{fairy_power:"nightvision"}] run return run scoreboard players set @s fairy_nightvision 1
execute if items entity @s weapon.mainhand *[custom_data~{fairy_power:"light"}] run return run scoreboard players set @s fairy_light 1
execute if items entity @s weapon.mainhand *[custom_data~{fairy_power:"ping"}] run return run scoreboard players set @s fairy_ping 1
execute if items entity @s weapon.mainhand *[custom_data~{fairy_power:"sparkle"}] run return run scoreboard players set @s fairy_sparkle 1
