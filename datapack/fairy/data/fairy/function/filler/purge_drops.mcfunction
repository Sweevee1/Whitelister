# Dropped filler items disappear immediately (the empty slot gets refilled).
execute as @e[type=item] if items entity @s contents *[custom_data~{fairy_filler:1b}] run kill @s
