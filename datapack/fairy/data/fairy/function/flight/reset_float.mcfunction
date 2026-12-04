# Resets vanilla's "kicked for floating too long" counter. Any /tp does that, and
# a relative tp keeps position, facing and velocity, so the player barely notices.
# Context: as + at the fairy.
tp @s ~ ~ ~
scoreboard players set @s fairy_air 0
