# Every tick, before filler/fill: each ability item stays in its own hotbar slot.
# fairy_v = item version: bump it in item/give/* and here when the items change,
# and older copies are swapped for the new ones.
# If it was moved (dragged, shift-clicked, swapped, dropped, sent to the
# offhand) it snaps back. See item/restore.
execute unless items entity @s container.1 *[custom_data~{fairy_power:"heal",fairy_v:3}] run function fairy:item/restore with storage fairy:powers heal
execute unless items entity @s container.2 *[custom_data~{fairy_power:"speed",fairy_v:3}] run function fairy:item/restore with storage fairy:powers speed
execute unless items entity @s container.3 *[custom_data~{fairy_power:"haste",fairy_v:3}] run function fairy:item/restore with storage fairy:powers haste
execute unless items entity @s container.4 *[custom_data~{fairy_power:"nightvision",fairy_v:3}] run function fairy:item/restore with storage fairy:powers nightvision
execute unless items entity @s container.5 *[custom_data~{fairy_power:"light",fairy_v:3}] run function fairy:item/restore with storage fairy:powers light
execute unless items entity @s container.6 *[custom_data~{fairy_power:"ping",fairy_v:3}] run function fairy:item/restore with storage fairy:powers ping
execute unless items entity @s container.7 *[custom_data~{fairy_power:"sparkle",fairy_v:3}] run function fairy:item/restore with storage fairy:powers sparkle
