package fairyworld;

import fairyworld.GeneratedChunks.Answer;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;
import net.fabricmc.api.ModInitializer;
import net.minecraft.core.BlockPos;
import net.minecraft.core.Registry;
import net.minecraft.core.registries.BuiltInRegistries;
import net.minecraft.network.protocol.game.ClientboundSetEntityMotionPacket;
import net.minecraft.network.protocol.game.ClientboundStopSoundPacket;
import net.minecraft.resources.Identifier;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.server.level.TicketType;
import net.minecraft.sounds.SoundSource;
import net.minecraft.stats.Stats;
import net.minecraft.world.level.ChunkPos;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.EndGatewayBlock;
import net.minecraft.world.level.block.EndPortalBlock;
import net.minecraft.world.level.block.NetherPortalBlock;
import net.minecraft.world.level.block.Portal;
import net.minecraft.world.level.dimension.DimensionType;
import net.minecraft.world.phys.Vec3;
import net.minecraft.world.scores.PlayerTeam;
import net.minecraft.world.scores.Scoreboard;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/**
 * Players with the entity tag "fairy" never generate chunks.
 *
 * They load nothing the normal way (ChunkMapMixin). Instead each fairy holds one ticket,
 * and only while every chunk that ticket loads is generated already.
 * That area is everything they see, and an invisible wall that exists only on their own client
 * stops them at its edge (see Wall).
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
    /** Loads what the fairy sees. */
    private static final TicketType LOAD = new TicketType(TicketType.NO_TIMEOUT,
            TicketType.FLAG_LOADING | TicketType.FLAG_KEEP_DIMENSION_ACTIVE);
    /** Keeps mobs, plants and so on running this many chunks around a fairy (or the server's
     *  simulation distance if less). Real players' areas are unaffected. Many fairies far apart
     *  mean many running areas, which is most of what they cost. */
    private static final int MAX_SIMULATION = 4;
    private static final TicketType SIMULATE = new TicketType(TicketType.NO_TIMEOUT, TicketType.FLAG_SIMULATION);

    /** Clients also get one ring of chunks beyond their view distance. */
    private static final int EDGE = 1;
    /** Ticks to give a client to take off before asking again. */
    private static final int HOVER_RETRY = 10;
    /** Upward speed (blocks per tick) that lifts a landed fairy just off the ground. */
    private static final double HOVER_LIFT = 0.08;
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
        int lastTagged, hoverAt;
        TicketKey ticket;
        final Wall wall = new Wall();
        // The last place where they were allowed to be.
        ServerLevel goodLevel;
        double x, y, z;

        void newView() {
            wall.clear(player);
            level = null;
            goodLevel = null;  // may be too close to the edge now
        }
    }

    @Override
    public void onInitialize() {
        Registry.register(BuiltInRegistries.TICKET_TYPE,
                Identifier.fromNamespaceAndPath("fairyworld", "load"), LOAD);
        Registry.register(BuiltInRegistries.TICKET_TYPE,
                Identifier.fromNamespaceAndPath("fairyworld", "simulate"), SIMULATE);
        LOGGER.info("Fairies never generate chunks");
    }

    /** Bound to generated chunks: a fairy, or somebody who was one a moment ago. */
    public static boolean isFairy(ServerPlayer player) {
        return isTagged(player) || FAIRIES.containsKey(player.getUUID());
    }

    private static boolean isTagged(ServerPlayer player) {
        return player.entityTags().contains(TAG) || player.entityTags().contains(LANDING_TAG);
    }

    private static int viewDistance(MinecraftServer server) {
        return server.getPlayerList().getViewDistance();
    }

    static GeneratedChunks chunks(ServerLevel level) {
        return CHUNKS.computeIfAbsent(level,
                l -> new GeneratedChunks(l, viewDistance(l.getServer()) + EDGE));
    }

    public static void tick(MinecraftServer server) {
        if (FAIRIES.isEmpty() && server.getPlayerList().getPlayers().stream().noneMatch(FairyWorld::isFairy)) {
            CHUNKS.keySet().removeIf(level -> level.getServer() != server);
            return;
        }
        int now = server.getTickCount();
        int view = viewDistance(server);
        if (view != currentView) {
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
        }
        // Phantoms hunt players who haven't slept; fairies never do.
        if (now % 20 == 0 && player.entityTags().contains(TAG)) {
            player.resetStat(Stats.CUSTOM.get(Stats.TIME_SINCE_REST));
            joinTeamAsAllay(player);
        }
        if (player.isDeadOrDying()) return;
        hover(f, player, now);

        GeneratedChunks chunks = chunks(level);
        ChunkPos pos = player.chunkPosition();
        Answer here = chunks.isOpen(pos.x(), pos.z(), false);
        if (here == Answer.YES) {
            f.goodLevel = level;
            f.x = player.getX();
            f.y = player.getY();
            f.z = player.getZ();
            int load = currentView + EDGE;
            hold(f, new TicketKey(level, pos, load,
                    Math.min(load, 2 + Math.min(MAX_SIMULATION,
                            level.getServer().getPlayerList().getSimulationDistance()))));
        } else if (here == Answer.NO) {
            bringBack(f, player, level, chunks, now);
        }
        f.wall.tick(player, level, chunks, now);
    }

    /** Fairies don't walk: one who lands goes back to hovering. The game plays a player's own
     *  footsteps on their client, where nothing but flying (or sneaking) stops them. It also
     *  turns flight off for anyone on the ground, so they need the little lift too. */
    private static void hover(Fairy f, ServerPlayer player, int now) {
        var abilities = player.getAbilities();
        if (now < f.hoverAt || !player.onGround() || !abilities.mayfly || abilities.flying
                || player.isShiftKeyDown() || player.isPassenger() || !player.entityTags().contains(TAG)) return;
        f.hoverAt = now + HOVER_RETRY;
        abilities.flying = true;
        player.onUpdateAbilities();
        Vec3 speed = player.getKnownMovement();
        player.connection.send(new ClientboundSetEntityMotionPacket(player.getId(),
                new Vec3(speed.x, HOVER_LIFT, speed.z)));
        // A fast landing can start one step before the lift arrives: cut it off.
        player.connection.send(new ClientboundStopSoundPacket(
                player.getBlockStateOn().getSoundType().getStepSound().location(), SoundSource.PLAYERS));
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
