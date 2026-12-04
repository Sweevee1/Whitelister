# Once a second: make sure nothing stripped our setup.
execute unless function fairy:player/has_modifiers run function fairy:player/attributes
team join fairies @s[team=!fairies]
function fairy:flight/air_second
