# Once a second: if flight got switched off (gamemode change, another admin,
# a mod reload ...), turn it back on.
execute unless entity @s[nbt={abilities:{mayfly:1b}}] run function fairy:flight/enable
