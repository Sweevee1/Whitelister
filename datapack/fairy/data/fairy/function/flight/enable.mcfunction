# Real flight from the Survival Fly server mod (required for flying; viewers
# keep a vanilla client). If the mod is missing this function fails to load and
# fairies simply can't fly; everything else keeps working.
flight enable @s
function fairy:flight/speed with storage fairy:config
