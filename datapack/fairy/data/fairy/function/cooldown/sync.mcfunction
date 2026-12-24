# Once a second, before powers run: put back icons lost to death or milk, and
# move each running cooldown's bar along.
execute if score @s fairy_cd_heal matches 20.. unless predicate fairy:cd/heal run function fairy:cooldown/apply {power:"heal"}
execute if score @s fairy_cd_speed matches 20.. unless predicate fairy:cd/speed run function fairy:cooldown/apply {power:"speed"}
execute if score @s fairy_cd_haste matches 20.. unless predicate fairy:cd/haste run function fairy:cooldown/apply {power:"haste"}
execute if score @s fairy_cd_nightvision matches 20.. unless predicate fairy:cd/nightvision run function fairy:cooldown/apply {power:"nightvision"}
execute if score @s fairy_cd_light matches 20.. unless predicate fairy:cd/light run function fairy:cooldown/apply {power:"light"}
execute if score @s fairy_cd_ping matches 20.. unless predicate fairy:cd/ping run function fairy:cooldown/apply {power:"ping"}
execute if score @s fairy_cd_sparkle matches 20.. unless predicate fairy:cd/sparkle run function fairy:cooldown/apply {power:"sparkle"}
execute if score @s fairy_cd_heal matches 1.. run function fairy:cooldown/bar with storage fairy:powers heal
execute if score @s fairy_cd_speed matches 1.. run function fairy:cooldown/bar with storage fairy:powers speed
execute if score @s fairy_cd_haste matches 1.. run function fairy:cooldown/bar with storage fairy:powers haste
execute if score @s fairy_cd_nightvision matches 1.. run function fairy:cooldown/bar with storage fairy:powers nightvision
execute if score @s fairy_cd_light matches 1.. run function fairy:cooldown/bar with storage fairy:powers light
execute if score @s fairy_cd_ping matches 1.. run function fairy:cooldown/bar with storage fairy:powers ping
execute if score @s fairy_cd_sparkle matches 1.. run function fairy:cooldown/bar with storage fairy:powers sparkle
function fairy:cooldown/speed_fix
