# Fairies 2.1.0 (`fairies.jar`, mod id `fairyworld`)

The one file a server needs for the fairy role: a server-side Fabric mod for Minecraft 26.3.
Our code is CC0. The jar also contains the [fairy data pack](../../fairy), the
[patched Disguises mod](../disguises) and Fabric API (Apache-2.0), with their licences in
`META-INF/licenses/`. Players with the entity tag `fairy` (set by the data pack) can fly and
never generate chunks.

## How it works

- `Flight` keeps the vanilla "may fly" ability and the flying speed (`fairy:config
  flight_speed`) set for fairies. If something switches it off in the air (login, game
  mode), they carry on flying.
- `Setup` runs before the other mods and sets three keys in `config/disguises.json`.
- `SleepStatusMixin` leaves fairies out when the game counts who must sleep.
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
- `FairyCommands` lets fairies type only their power triggers, and offers their client nothing else.
  Nobody can type commands in the first 10 seconds after joining, because a new viewer isn't a fairy
  yet then. Commands run by the console or a data pack are not affected, and neither are ops.
- Fairies are kept in adventure mode (not ops) and inside the world border, rounded out to whole
  blocks because that is where clients stop.
- It sets fairies' `time_since_rest` statistic to 1 every second (phantoms). Not 0: sleep data packs read
  that as "in bed". It also adds the allay that
  other clients draw to the `fairies` team, so that fairies don't push players.

## Build

Needs JDK 25, the folder of a Fabric 26.3 server that has been started once, the patched
Disguises jar ([how to build it](../disguises)) and a [Fabric API](https://modrinth.com/mod/fabric-api) jar:

```
python tools/build_fairyworld.py --server path/to/server --disguises path/to/disguises.jar --fabric-api path/to/fabric-api.jar
```

The result is `dist/fairies.jar`. Put it in the server's `mods/` folder.
