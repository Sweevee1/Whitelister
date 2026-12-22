package fairyworld;

import com.mojang.brigadier.CommandDispatcher;
import com.mojang.brigadier.arguments.IntegerArgumentType;
import fairyworld.GeneratedChunks.Answer;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;
import net.fabricmc.api.ModInitializer;
import net.fabricmc.loader.api.FabricLoader;
import net.minecraft.commands.CommandSourceStack;
import net.minecraft.commands.Commands;
import net.minecraft.core.BlockPos;
import net.minecraft.core.Registry;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.network.chat.Component;
import net.minecraft.network.protocol.game.ClientboundSetChunkCacheRadiusPacket;
import net.minecraft.resources.Identifier;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.server.level.TicketType;
import net.minecraft.stats.Stats;
import net.minecraft.world.level.ChunkPos;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.EndGatewayBlock;
import net.minecraft.world.level.block.EndPortalBlock;
import net.minecraft.world.level.block.NetherPortalBlock;
import net.minecraft.world.level.block.Portal;
import net.minecraft.world.level.dimension.DimensionType;
import net.minecraft.world.scores.PlayerTeam;
import net.minecraft.world.scores.Scoreboard;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/**
 * Players with the entity tag "fairy" never generate chunks.
 *
 * They load nothing the normal way (ChunkMapMixin). Instead each fairy holds one ticket,
 * and only while every chunk that ticket loads, plus one more ring, is generated already.
 * Their view distance is short enough that they never see past that area, and an invisible
 * wall that exists only on their own client stops them at its edge (see Wall).
 */
public final class FairyWorld implements ModInitializer {
    static final Logger LOGGER = LoggerFactory.getLogger("fairyworld");
    private static final String TAG = "fairy";
    /** Set by the data pack while an ex-fairy floats down. */
    private static final String LANDING_TAG = "fairy_landing";
    private static final String TEAM = "fairies";
    /** Whitelister kicks ex-fairies right after their role ends. Until then they must not
     *  start loading (and generating) chunks like a normal player. */
    private static final int GRACE_TICKS = 100;
    private static final int MIN_VIEW = 3, MAX_VIEW = 32;
    /** Loads what the fairy sees. */
    private static final TicketType LOAD = new TicketType(TicketType.NO_TIMEOUT,
            TicketType.FLAG_LOADING | TicketType.FLAG_KEEP_DIMENSION_ACTIVE);
    /** Keeps mobs, plants and so on running this many chunks around a fairy (or the server's
     *  simulation distance if less). Real players' areas are unaffected. Many fairies far apart
     *  mean many running areas, which is most of what they cost. */
    private static final int MAX_SIMULATION = 4;
    private static final TicketType SIMULATE = new TicketType(TicketType.NO_TIMEOUT, TicketType.FLAG_SIMULATION);

    private static Path configFile;
    private static int configuredView = 18;
    /** The view distance that CHUNKS was made for. */
    private static int currentView;
    private static final Map<UUID, Fairy> FAIRIES = new HashMap<>();
    private static final Map<ServerLevel, GeneratedChunks> CHUNKS = new HashMap<>();
    /** Fairies in the same chunk share one ticket, so count them. */
    private static final Map<TicketKey, Integer> TICKETS = new HashMap<>();

    record TicketKey(ServerLevel level, ChunkPos pos, int load, int simulate) {}

    static final class Fairy {
        ServerPlayer player;
        ServerLevel level;
        int lastTagged;
        TicketKey ticket;
        final Wall wall = new Wall();
        // The last place where they were allowed to be.
        ServerLevel goodLevel;
        double x, y, z;

        void newView() {
            wall.clear(player);
            level = null;      // tell the client again
            goodLevel = null;  // may be too close to the edge now
        }
    }

    @Override
    public void onInitialize() {
        Registry.register(BuiltInRegistries.TICKET_TYPE,
                Identifier.fromNamespaceAndPath("fairyworld", "load"), LOAD);
        Registry.register(BuiltInRegistries.TICKET_TYPE,
                Identifier.fromNamespaceAndPath("fairyworld", "simulate"), SIMULATE);
        Path file = configFile = FabricLoader.getInstance().getConfigDir().resolve("fairyworld.properties");
        try {
            if (!Files.exists(file)) save();
            java.util.Properties p = new java.util.Properties();
            try (var in = Files.newInputStream(file)) {
                p.load(in);
            }
            configuredView = Math.clamp(Integer.parseInt(p.getProperty("view-distance", "18").trim()),
                    MIN_VIEW, MAX_VIEW);
        } catch (IOException | NumberFormatException e) {
            LOGGER.warn("Could not read {}, using view-distance={}", file, configuredView, e);
        }
        LOGGER.info("Fairies see at most {} chunks and never generate new ones", configuredView);
    }

    private static void save() throws IOException {
        Files.createDirectories(configFile.getParent());
        Files.writeString(configFile, "# The most chunks fairies see (3 to 32), and at most the server's view-distance minus 2.\n"
                + "# They stop 2 chunks further than that from ungenerated land.\n"
                + "# Change it live with /fairyworld view-distance <chunks>; Whitelister does that for you.\n"
                + "view-distance=" + configuredView + "\n");
    }

    public static void registerCommand(CommandDispatcher<CommandSourceStack> dispatcher) {
        dispatcher.register(Commands.literal("fairyworld")
                .requires(Commands.hasPermission(Commands.LEVEL_GAMEMASTERS))
                .then(Commands.literal("view-distance")
                        .executes(c -> report(c.getSource()))
                        .then(Commands.argument("chunks", IntegerArgumentType.integer(MIN_VIEW, MAX_VIEW))
                                .executes(c -> {
                                    int chunks = IntegerArgumentType.getInteger(c, "chunks");
                                    if (chunks != configuredView) {
                                        configuredView = chunks;  // tick() notices
                                        try {
                                            save();
                                        } catch (IOException e) {
                                            LOGGER.warn("Could not save {}", configFile, e);
                                        }
                                    }
                                    return report(c.getSource());
                                }))));
    }

    private static int report(CommandSourceStack source) {
        int view = viewDistance(source.getServer());
        source.sendSuccess(() -> Component.literal("Fairies see " + view + " chunks (setting " + configuredView
                + ", server view distance " + source.getServer().getPlayerList().getViewDistance() + ")"), false);
        return view;
    }

    /** Bound to generated chunks: a fairy, or somebody who was one a moment ago. */
    public static boolean isFairy(ServerPlayer player) {
        return isTagged(player) || FAIRIES.containsKey(player.getUUID());
    }

    private static boolean isTagged(ServerPlayer player) {
        return player.entityTags().contains(TAG) || player.entityTags().contains(LANDING_TAG);
    }

    /** Two less than what real players load, so that land a real player has only just explored
     *  is wide enough for a fairy to follow them. Fixed while flying: clients rebuild all
     *  terrain when it changes, which looks like a flash. */
    static int viewDistance(MinecraftServer server) {
        return Math.max(2, Math.min(configuredView, server.getPlayerList().getViewDistance() - 2));
    }

    public static int viewDistance(ServerLevel level) {
        return viewDistance(level.getServer());
    }

    static GeneratedChunks chunks(ServerLevel level) {
        // A chunk at the edge of the ticket also needs its neighbours, hence + 2.
        return CHUNKS.computeIfAbsent(level, l -> new GeneratedChunks(l, viewDistance(l) + 2));
    }

    public static void tick(MinecraftServer server) {
        if (FAIRIES.isEmpty() && server.getPlayerList().getPlayers().stream().noneMatch(FairyWorld::isFairy)) {
            CHUNKS.keySet().removeIf(level -> level.getServer() != server);
            return;
        }
        int now = server.getTickCount();
        int view = viewDistance(server);
        if (view != currentView) {  // setting or server view distance changed
            currentView = view;
            CHUNKS.clear();
            for (Fairy f : FAIRIES.values()) f.newView();
        }
        CHUNKS.values().forEach(c -> c.tick(now));
        for (ServerPlayer player : server.getPlayerList().getPlayers()) {
            Fairy f = FAIRIES.get(player.getUUID());
            if (isTagged(player) || f != null && now - f.lastTagged < GRACE_TICKS) {
                if (f == null) FAIRIES.put(player.getUUID(), f = new Fairy());
                if (isTagged(player)) f.lastTagged = now;
                tickFairy(f, player, now);
            } else if (f != null) {
                f.wall.clear(player);
                leaveTeamAsAllay(server, player);
                release(f);
                FAIRIES.remove(player.getUUID());
                // Back to loading and seeing chunks like everyone else.
                player.level().getChunkSource().move(player);
                player.connection.send(new ClientboundSetChunkCacheRadiusPacket(
                        server.getPlayerList().getViewDistance()));
            }
        }
        FAIRIES.values().removeIf(f -> {
            boolean gone = server.getPlayerList().getPlayer(f.player.getUUID()) == null;
            if (gone) {
                release(f);
                leaveTeamAsAllay(server, f.player);
            }
            return gone;
        });
    }

    private static void tickFairy(Fairy f, ServerPlayer player, int now) {
        ServerLevel level = player.level();
        if (f.player != player || f.level != level) {  // new fairy, respawn or other dimension
            f.player = player;
            f.level = level;
            f.wall.forget();
            level.getChunkSource().move(player);
            sendRadius(player, level);
        } else if (now % 100 == 0) {
            sendRadius(player, level);
        }
        // Phantoms hunt players who haven't slept; fairies never do.
        if (now % 20 == 0 && player.entityTags().contains(TAG)) {
            player.resetStat(Stats.CUSTOM.get(Stats.TIME_SINCE_REST));
            joinTeamAsAllay(player);
        }
        if (player.isDeadOrDying()) return;

        GeneratedChunks chunks = chunks(level);
        ChunkPos pos = player.chunkPosition();
        Answer here = chunks.isOpen(pos.x(), pos.z(), false);
        if (here == Answer.YES) {
            f.goodLevel = level;
            f.x = player.getX();
            f.y = player.getY();
            f.z = player.getZ();
            int load = currentView + 1;
            hold(f, new TicketKey(level, pos, load,
                    Math.min(load, 2 + Math.min(MAX_SIMULATION,
                            level.getServer().getPlayerList().getSimulationDistance()))));
        } else if (here == Answer.NO) {
            bringBack(f, player, level, chunks, now);
        }
        f.wall.tick(player, level, chunks, now);
    }

    /** Other clients see an allay (Disguises mod) with the fairy's UUID, and clients work out
     *  pushing themselves. Teams list mobs by UUID, so the fairies team, whose rule says that
     *  fairies push nobody, needs that name as well as the player's. */
    private static void joinTeamAsAllay(ServerPlayer player) {
        Scoreboard scores = player.level().getScoreboard();
        PlayerTeam team = scores.getPlayerTeam(TEAM);
        String name = player.getStringUUID();
        if (team != null && scores.getPlayersTeam(name) != team) scores.addPlayerToTeam(name, team);
    }

    private static void leaveTeamAsAllay(MinecraftServer server, ServerPlayer player) {
        Scoreboard scores = server.getScoreboard();
        String name = player.getStringUUID();
        if (scores.getPlayersTeam(name) != null) scores.removePlayerFromTeam(name);
    }

    private static void sendRadius(ServerPlayer player, ServerLevel level) {
        player.connection.send(new ClientboundSetChunkCacheRadiusPacket(viewDistance(level)));
    }

    /** They got past the wall (lag, /tp, or a login somewhere unfinished). */
    private static void bringBack(Fairy f, ServerPlayer player, ServerLevel level,
                                  GeneratedChunks chunks, int now) {
        if (f.goodLevel == level) {
            player.connection.teleport(f.x, f.y, f.z, player.getYRot(), player.getXRot());
            return;
        }
        release(f);
        if (now % 20 != 0) return;
        for (ServerPlayer other : level.players()) {
            ChunkPos p = other.chunkPosition();
            if (!isFairy(other) && chunks.isOpen(p.x(), p.z(), false) == Answer.YES) {
                player.connection.teleport(other.getX(), other.getY() + 2, other.getZ(),
                        player.getYRot(), player.getXRot());
                return;
            }
        }
        var respawn = level.getRespawnData();
        ServerLevel spawnLevel = level.getServer().getLevel(respawn.dimension());
        if (spawnLevel == null) return;
        BlockPos spawn = respawn.pos();
        if (chunks(spawnLevel).isOpen(spawn.getX() >> 4, spawn.getZ() >> 4, false) == Answer.YES) {
            player.teleportTo(spawnLevel, spawn.getX() + 0.5, spawn.getY() + 1, spawn.getZ() + 0.5,
                    java.util.Set.of(), player.getYRot(), player.getXRot(), false);
        }
    }

    private static void hold(Fairy f, TicketKey key) {
        if (key.equals(f.ticket)) return;
        TicketKey old = f.ticket;
        if (TICKETS.merge(key, 1, Integer::sum) == 1) {
            key.level.getChunkSource().addTicketWithRadius(LOAD, key.pos, key.load);
            key.level.getChunkSource().addTicketWithRadius(SIMULATE, key.pos, key.simulate);
        }
        f.ticket = key;
        drop(old);
    }

    private static void release(Fairy f) {
        drop(f.ticket);
        f.ticket = null;
    }

    private static void drop(TicketKey key) {
        if (key == null) return;
        if (TICKETS.merge(key, -1, Integer::sum) <= 0) {
            TICKETS.remove(key);
            key.level.getChunkSource().removeTicketWithRadius(LOAD, key.pos, key.load);
            key.level.getChunkSource().removeTicketWithRadius(SIMULATE, key.pos, key.simulate);
        }
    }

    // --- portals ------------------------------------------------------------------------

    private static boolean isOpenNow(ServerLevel level, BlockPos pos) {
        return chunks(level).isOpen(pos.getX() >> 4, pos.getZ() >> 4, true) == Answer.YES;
    }

    /** Waits for the disk if it has to. */
    public static boolean mayTeleport(ServerLevel to, ServerPlayer player, double x, double z) {
        boolean ok = isOpenNow(to, BlockPos.containing(x, 0, z));
        if (!ok) Wall.tell(player);
        return ok;
    }

    /** Waits for the disk if it has to; happens once per portal trip. */
    public static boolean mayUsePortal(ServerLevel from, ServerPlayer player, Portal portal, BlockPos entry) {
        MinecraftServer server = from.getServer();
        boolean ok = false;
        if (portal instanceof NetherPortalBlock) {
            ServerLevel to = server.getLevel(from.dimension() == Level.NETHER ? Level.OVERWORLD : Level.NETHER);
            if (to != null) {
                double scale = DimensionType.getTeleportationScale(from.dimensionType(), to.dimensionType());
                BlockPos target = to.getWorldBorder().clampToBounds(
                        player.getX() * scale, player.getY(), player.getZ() * scale);
                // Only through a portal that exists: making one would change the world.
                ok = isOpenNow(to, target) && to.getPortalForcer()
                        .findClosestPortalPosition(target, to.dimension() == Level.NETHER, to.getWorldBorder())
                        .filter(p -> isOpenNow(to, p)).isPresent();
            }
        } else if (portal instanceof EndPortalBlock) {
            ServerLevel end = server.getLevel(Level.END);
            var respawn = from.getRespawnData();
            ServerLevel home = server.getLevel(respawn.dimension());
            ok = from.dimension() == Level.END ? home != null && isOpenNow(home, respawn.pos())
                    : end != null && isOpenNow(end, ServerLevel.END_SPAWN_POINT);
        } else if (portal instanceof EndGatewayBlock) {
            ok = false;  // Gateways make their own exit and may search far-off land for one.
        }
        if (!ok) Wall.tell(player);
        return ok;
    }
}
