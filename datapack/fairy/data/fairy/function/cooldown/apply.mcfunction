# Macro: $(power) (+ slot, effect from storage fairy:powers). Show this power's
# running cooldown: its effect icon for the time left, and the item's bar.
# Used when a cooldown starts and by cooldown/sync.
$scoreboard players operation #t fairy_tmp = @s fairy_cd_$(power)
# A few ticks extra; cooldown/done removes the icon exactly on time.
scoreboard players add #t fairy_tmp 5
$execute store result storage fairy:powers $(power).ticks int 1 run scoreboard players get #t fairy_tmp
$function fairy:cooldown/show with storage fairy:powers $(power)
$function fairy:cooldown/bar with storage fairy:powers $(power)
function fairy:cooldown/speed_fix
