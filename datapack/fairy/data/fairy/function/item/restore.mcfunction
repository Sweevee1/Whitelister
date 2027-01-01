# Macro: $(power), $(slot). The item isn't in its slot: remove any stray copy
# (other slots, offhand, cursor, crafting grid) and put it back. A filler or
# another ability item in the slot is replaced (that one snaps back to its own
# slot too); the player's OWN item is never touched (then the power stays
# usable through /trigger only).
$clear @s *[custom_data~{fairy_power:"$(power)"}]
$execute if items entity @s container.$(slot) * unless items entity @s container.$(slot) *[custom_data~{fairy_filler:1b}] unless items entity @s container.$(slot) *[custom_data~{fairy_item:1b}] run return 0
$item replace entity @s container.$(slot) with minecraft:air
$function fairy:item/give/$(power)
$function fairy:cooldown/bar with storage fairy:powers $(power)
