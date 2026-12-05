# As + at the player: look like an allay to everyone else. Uses the Disguises
# server mod (see disguise/apply). The fairy's own client never gets the
# disguise, so nothing can get in their camera.
# The player's name, as plain text, goes into storage first: resolve
# {selector:"@s"} into an item name on a throwaway item display.
data remove storage fairy:tmp disguise
summon minecraft:item_display ~ ~ ~ {Tags:["fairy_namer"],item:{id:"minecraft:paper",count:1}}
item modify entity @e[type=item_display,tag=fairy_namer,limit=1] contents fairy:owner_name
data modify storage fairy:tmp disguise.name set from entity @e[type=item_display,tag=fairy_namer,limit=1] item.components."minecraft:custom_name".insertion
kill @e[type=item_display,tag=fairy_namer]
function fairy:disguise/apply with storage fairy:tmp disguise
