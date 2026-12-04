# Macro: $(power) - start this fairy's cooldown for the power.
$scoreboard players operation @s fairy_cd_$(power) = #cd_$(power) fairy_cfg
$scoreboard players operation @s fairy_cd_$(power) *= #20 fairy_cfg
