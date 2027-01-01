# Fairies as a plain data pack (no mods)

An alternative to [`fairies.jar`](../mods/fairyworld) for Minecraft Java 26.3. Use one **or** the other, never both:
they share the same function names. Whitelister works with either.

| | This pack (`fairies.zip`) | `fairies.jar` |
|---|---|---|
| Upload to | `<world>/datapacks/` | `mods/` |
| Flying | Spectator mode: through walls, and they can see caves | Like creative, walls are solid |
| Powers | Menu on the **G** key, or clickable in chat | Hotbar items |
| Allay | A real allay that trails slightly behind | Moves exactly with the fairy |
| Range | Where land is loaded around a real player | Anywhere already explored |

## Install

1. Back up the world.
2. Put `fairies.zip` (not unzipped) in `<world>/datapacks/`. Build it with
   `python tools/build_datapack.py --pack fairy-zip --out dist/fairies.zip`.
3. Restart the server. The G menu only appears after a restart; `/reload` is not enough for it.

The pack sets the gamerule `spectators_generate_chunks` to false, so fairies never create new land.
When the role ends they go back to where they stood when they became a fairy.
