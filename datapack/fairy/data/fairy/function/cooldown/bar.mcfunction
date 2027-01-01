# Macro: $(power), $(slot). Set the item's recharge bar (its durability bar):
# empty when the cooldown starts, growing until it's full and disappears.
$scoreboard players operation #b fairy_tmp = @s fairy_cd_$(power)
scoreboard players operation #b fairy_tmp *= #1000 fairy_cfg
$scoreboard players operation #tot fairy_tmp = #cd_$(power) fairy_cfg
scoreboard players operation #tot fairy_tmp *= #20 fairy_cfg
execute if score #tot fairy_tmp matches ..0 run scoreboard players set #tot fairy_tmp 1
scoreboard players operation #b fairy_tmp /= #tot fairy_tmp
# #f = part recharged, in thousandths (1..1000; 1000 = ready, no bar).
scoreboard players operation #f fairy_tmp = #1000 fairy_cfg
scoreboard players operation #f fairy_tmp -= #b fairy_tmp
execute if score #f fairy_tmp matches ..0 run scoreboard players set #f fairy_tmp 1
execute if score #f fairy_tmp matches 1001.. run scoreboard players set #f fairy_tmp 1000
execute store result storage fairy:tmp bar float 0.001 run scoreboard players get #f fairy_tmp
$execute if items entity @s container.$(slot) *[custom_data~{fairy_power:"$(power)"}] run item modify entity @s container.$(slot) fairy:cd_bar
