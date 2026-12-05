# Dropped filler and ability items disappear (their slot gets refilled).
execute as @e[type=item] if items entity @s contents *[custom_data~{fairy_filler:1b}] run kill @s
execute as @e[type=item] if items entity @s contents *[custom_data~{fairy_item:1b}] run kill @s
