# A hostile mob near a fairy joins the fairies team. Vanilla mobs never target
# players on their own team, so it ignores fairies but still attacks everyone
# else. Only mobs that had no team are touched. Context: as the mob.
team join fairies @s
tag @s add fairy_calm
