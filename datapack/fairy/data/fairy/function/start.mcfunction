# ============================================================================
#  fairy:start - turn the executing player into a fairy.
#  Whitelister runs:  execute as <name> run function fairy:start
#  Safe to run more than once (it just re-applies everything).
# ============================================================================
execute unless entity @s[type=player] run return fail

# In case they were still floating down from last time.
execute if entity @s[tag=fairy_landing] run function fairy:landing/done

tag @s add fairy
execute unless score @s fairy_id matches 1.. store result score @s fairy_id run scoreboard players add #next fairy_id 1
scoreboard players set @s fairy_left 0
scoreboard players set @s fairy_deaths 0
# Right-clicks from before (the stat counts for everyone) must not fire a power.
scoreboard players set @s fairy_use 0

function fairy:player/effects
function fairy:player/attributes
function fairy:flight/enable
team join fairies @s
function fairy:filler/fill
function fairy:player/enable_triggers

# Look like an allay to everyone else (Disguises mod).
execute at @s run function fairy:disguise/on

# Hello!
execute at @s run particle minecraft:end_rod ~ ~1 ~ 0.4 0.6 0.4 0.05 40
execute at @s run particle minecraft:wax_off ~ ~1 ~ 0.5 0.6 0.5 1 20
execute at @s run playsound minecraft:block.amethyst_block.chime player @a ~ ~ ~ 1 1.4
execute at @s run playsound minecraft:entity.allay.ambient_without_item player @a ~ ~ ~ 0.8 1.2
function fairy:player/welcome
