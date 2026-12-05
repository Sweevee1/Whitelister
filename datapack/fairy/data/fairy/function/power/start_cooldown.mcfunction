# Macro: $(power) - start this fairy's cooldown for the power, and show it
# (effect icon top right + the item's recharge bar).
$scoreboard players operation @s fairy_cd_$(power) = #cd_$(power) fairy_cfg
$scoreboard players operation @s fairy_cd_$(power) *= #20 fairy_cfg
$function fairy:cooldown/apply {power:"$(power)"}
