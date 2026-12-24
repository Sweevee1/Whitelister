# Fairy World 1.0.0

A small server-side Fabric mod for Minecraft 26.3 (CC0). Players with the entity tag
`fairy` (set by the fairy data pack) never generate chunks. What that looks like for
them is in the data pack's README, *Where fairies can fly*.

## How it works

- `ChunkMapMixin` uses vanilla's switch for spectators when `spectators_generate_chunks`
  is off: a fairy loads nothing by themselves.
- `FairyWorld` gives each fairy chunk tickets (one to load what they see, a smaller one to
  keep it running), and only while every chunk they
  load, including the extra ring that clients get, has the status `full`. `GeneratedChunks` answers that from
  memory or from the region files, off the server thread.
- `Wall` sends barrier blocks for the nearby border to that fairy's client only, and draws
  the faint sparkles on it (`SHIMMER_*` in the source sets how far and how dense). The real
  world is never changed. If a fairy gets past it (lag), they are put back.
- `/tp` and portals are checked before they load their destination, and ender pearls thrown
  by fairies don't load chunks.
- The rules stay on for 5 seconds after the role ends (and while an ex-fairy floats down),
  so that nothing is generated just before Whitelister kicks them.
- `QuietSteps` cuts off a fairy's own footsteps. Their client plays those itself, so while
  a fairy moves near the ground the server keeps sending it "stop" for the step sounds of the
  blocks around them. About one frame of each step is left: next to nothing on grass, a faint
  tick on stone. Movement is untouched.
- It resets fairies' `time_since_rest` statistic (phantoms), and adds the allay that
  other clients draw to the `fairies` team, so that fairies don't push players.

## Build

Needs JDK 25 and the folder of a Fabric 26.3 server that has been started once:

```
python tools/build_fairyworld.py --server path/to/server
```

The jar is `dist/fairyworld-1.0.0.jar`. Put it in the server's `mods/` folder.
