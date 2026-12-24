# Older versions of this pack teleported a real allay (plus a click shield and
# an anchor marker) after each fairy. The Disguises mod replaced them; any left
# in the world are removed quietly (see fairy:second).
tag @s remove fairy_body
tag @s remove fairy_shield
tag @s remove fairy_anchor
tp @s ~ -10000 ~
kill @s
