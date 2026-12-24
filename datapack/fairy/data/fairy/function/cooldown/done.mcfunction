# Macro: $(power), $(effect), $(slot). The cooldown ends this tick: remove the
# icon and fill the bar (fairy_cd_<power> is 1 here, 0 after the countdown).
$effect clear @s minecraft:$(effect)
data modify storage fairy:tmp bar set value 1.0f
$execute if items entity @s container.$(slot) *[custom_data~{fairy_power:"$(power)"}] run item modify entity @s container.$(slot) fairy:cd_bar
