# Macro: $(sink) comes from storage fairy:config derived.sink
attribute @s minecraft:gravity modifier remove fairy:gravity
$attribute @s minecraft:gravity modifier add fairy:gravity $(sink) add_value
