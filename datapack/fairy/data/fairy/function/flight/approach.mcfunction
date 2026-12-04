# One tick of the creative curve: next = 0.6 v + 0.4 T  (snap to T when close).
function fairy:flight/target
scoreboard players operation #n fairy_tmp = @s fairy_v
scoreboard players operation #n fairy_tmp *= #6 fairy_cfg
scoreboard players operation #t4 fairy_tmp = #T fairy_tmp
scoreboard players operation #t4 fairy_tmp *= #4 fairy_cfg
scoreboard players operation #n fairy_tmp += #t4 fairy_tmp
scoreboard players operation #n fairy_tmp /= #10 fairy_cfg
scoreboard players operation #e fairy_tmp = #n fairy_tmp
scoreboard players operation #e fairy_tmp -= #T fairy_tmp
execute if score #e fairy_tmp matches -300..300 run scoreboard players operation #n fairy_tmp = #T fairy_tmp
# Already at the target: this tick's gravity is the one that holds it; done.
scoreboard players operation #e fairy_tmp = @s fairy_v
scoreboard players operation #e fairy_tmp -= #T fairy_tmp
execute if score #e fairy_tmp matches -2..2 run scoreboard players set @s fairy_boost 0
# Client physics: next = (v - g) * F   ->   g = v - next / F
scoreboard players operation #n fairy_tmp *= #10000 fairy_cfg
scoreboard players operation #n fairy_tmp /= #F fairy_cfg
scoreboard players operation #g fairy_tmp = @s fairy_v
scoreboard players operation #g fairy_tmp -= #n fairy_tmp
function fairy:flight/set_g
