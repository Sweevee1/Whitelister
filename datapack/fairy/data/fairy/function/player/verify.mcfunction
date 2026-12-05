# Once a second: make sure nothing stripped our setup.
execute unless function fairy:player/has_modifiers run function fairy:player/attributes
team join fairies @s[team=!fairies]
function fairy:flight/check
# Fairies never sleep; keep "time since rest" at 0 so no phantoms spawn for them.
scoreboard players set @s fairy_rest 0
