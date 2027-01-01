package fairyworld;

import fairyworld.GeneratedChunks.Answer;
import fairyworld.mixin.SectionPacketAccessor;
import it.unimi.dsi.fastutil.shorts.ShortOpenHashSet;
import java.util.HashSet;
import java.util.Set;
import net.minecraft.ChatFormatting;
import net.minecraft.core.Direction;
import net.minecraft.core.SectionPos;
import net.minecraft.core.particles.ParticleTypes;
import net.minecraft.network.chat.Component;
import net.minecraft.network.protocol.game.ClientboundSectionBlocksUpdatePacket;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.world.level.block.Blocks;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.level.block.state.properties.BlockStateProperties;
import net.minecraft.world.level.chunk.LevelChunk;

/**
 * The edge of a fairy's world: barrier blocks that only this fairy's client knows about,
 * sent for the chunk borders near them. Their own client stops them, so there is no
 * snapping back, and the real world and other players see nothing.
 */
final class Wall {
    /** Chunks around the fairy to look for borders in, and sections above and below. */
    private static final int REACH = 2;

    /** Blocks from which the wall starts to show. */
    private static final double SHIMMER_RANGE = 24;
    /** Possible specks per piece each time; most are dropped, more so further away. */
    private static final int SHIMMER_TRIES = 8;
    /** The specks sit on a grid this wide, so that they look like one flat surface. */
    private static final int SHIMMER_GRID = 2;

    /** One 16x16 piece: the layer of blocks in chunk (x, z) that touches its neighbour. */
    private record Piece(int x, int z, int sectionY, Direction side) {}

    private Set<Piece> sent = new HashSet<>();
    private int sectionX = Integer.MIN_VALUE, sectionY, sectionZ;

    /** The client dropped its world (other dimension, respawn). */
    void forget() {
        sent.clear();
        sectionX = Integer.MIN_VALUE;
    }

    void clear(ServerPlayer player) {
        for (Piece p : sent) send(player, player.level(), p, false);
        forget();
    }

    void tick(ServerPlayer player, ServerLevel level, GeneratedChunks chunks, int now) {
        SectionPos at = SectionPos.of(player);
        boolean moved = at.x() != sectionX || at.y() != sectionY || at.z() != sectionZ;
        if (moved || now % 5 == 0) {
            sectionX = at.x();
            sectionY = at.y();
            sectionZ = at.z();
            update(player, level, chunks, at);
        }
        if (!sent.isEmpty() && now % 4 == 0) shimmer(player, level, now);
    }

    private void update(ServerPlayer player, ServerLevel level, GeneratedChunks chunks, SectionPos at) {
        Set<Piece> wanted = new HashSet<>();
        for (int x = at.x() - REACH; x <= at.x() + REACH; x++) {
            for (int z = at.z() - REACH; z <= at.z() + REACH; z++) {
                if (chunks.isOpen(x, z, false) != Answer.NO) continue;
                for (Direction side : Direction.Plane.HORIZONTAL) {
                    int nx = x + side.getStepX(), nz = z + side.getStepZ();
                    if (Math.abs(nx - at.x()) > REACH || Math.abs(nz - at.z()) > REACH
                            || chunks.isOpen(nx, nz, false) != Answer.YES) continue;
                    int from = Math.max(level.getMinSectionY(), at.y() - REACH);
                    int to = Math.min(level.getMaxSectionY(), at.y() + REACH);
                    for (int y = from; y <= to; y++) wanted.add(new Piece(x, z, y, side));
                }
            }
        }
        Set<Piece> kept = new HashSet<>();
        for (Piece p : sent) {
            if (wanted.contains(p)) {
                if (hasChunk(player, p)) kept.add(p);
            } else {
                send(player, level, p, false);
            }
        }
        for (Piece p : wanted) {
            if (!kept.contains(p) && send(player, level, p, true)) kept.add(p);
        }
        sent = kept;
    }

    private static boolean hasChunk(ServerPlayer player, Piece p) {
        return player.getChunkTrackingView().contains(p.x, p.z)
                && !player.connection.chunkSender.isPending(net.minecraft.world.level.ChunkPos.pack(p.x, p.z));
    }

    /** Send one piece as barriers, or as what is really there. */
    private static boolean send(ServerPlayer player, ServerLevel level, Piece p, boolean solid) {
        LevelChunk chunk = level.getChunkSource().getChunkNow(p.x, p.z);
        if (chunk == null || !hasChunk(player, p)) return false;
        ShortOpenHashSet positions = new ShortOpenHashSet(256);
        for (int a = 0; a < 16; a++) {
            for (int y = 0; y < 16; y++) {
                int x = p.side == Direction.EAST ? 15 : p.side == Direction.WEST ? 0 : a;
                int z = p.side == Direction.SOUTH ? 15 : p.side == Direction.NORTH ? 0 : a;
                positions.add((short) (x << 8 | z << 4 | y));
            }
        }
        var packet = new ClientboundSectionBlocksUpdatePacket(SectionPos.of(p.x, p.sectionY, p.z), positions,
                chunk.getSection(level.getSectionIndexFromSectionY(p.sectionY)));
        if (solid) {
            BlockState[] states = ((SectionPacketAccessor) packet).fairyworld$states();
            for (int i = 0; i < states.length; i++) {
                if (states[i].isAir()) {
                    states[i] = Blocks.BARRIER.defaultBlockState();
                } else if (states[i].is(Blocks.WATER) && states[i].getFluidState().isSource()) {
                    states[i] = Blocks.BARRIER.defaultBlockState()
                            .setValue(BlockStateProperties.WATERLOGGED, true);
                }
            }
        }
        player.connection.send(packet);
        return true;
    }

    /** A faint shimmer on the wall, for this fairy only. It fades in as they come closer and is
     *  densest at the spot they are heading for, so the edge is no surprise. */
    private void shimmer(ServerPlayer player, ServerLevel level, int now) {
        var random = player.getRandom();
        double px = player.getX(), py = player.getEyeY(), pz = player.getZ();
        double nearest = SHIMMER_RANGE;
        for (Piece p : sent) {
            boolean xFace = p.side.getStepX() != 0;
            double minX = p.x << 4, minY = p.sectionY << 4, minZ = p.z << 4;
            // The face that they bump into, a touch on their side of it.
            double face = p.side == Direction.EAST ? minX + 16.05 : p.side == Direction.WEST ? minX - 0.05
                    : p.side == Direction.SOUTH ? minZ + 16.05 : minZ - 0.05;
            double away = Math.abs((xFace ? px : pz) - face);
            if (away >= SHIMMER_RANGE) continue;
            if (p.sectionY == sectionY) {
                double along = xFace ? pz - Math.clamp(pz, minZ, minZ + 16) : px - Math.clamp(px, minX, minX + 16);
                nearest = Math.min(nearest, Math.hypot(away, along));
            }
            for (int i = 0; i < SHIMMER_TRIES; i++) {
                double x = xFace ? face : minX + gridPoint(random);
                double y = minY + gridPoint(random);
                double z = xFace ? minZ + gridPoint(random) : face;
                double d = Math.sqrt((x - px) * (x - px) + (y - py) * (y - py) + (z - pz) * (z - pz));
                double chance = 1 - d / SHIMMER_RANGE;
                if (chance <= 0 || random.nextDouble() >= chance * chance) continue;
                level.sendParticles(player, ParticleTypes.END_ROD, false, false, x, y, z, 1, 0, 0, 0, 0);
            }
        }
        if (nearest < 2 && now % 20 == 0) tell(player);
    }

    private static double gridPoint(net.minecraft.util.RandomSource random) {
        return (random.nextInt(16 / SHIMMER_GRID) + 0.5) * SHIMMER_GRID;
    }

    static void tell(ServerPlayer player) {
        player.sendSystemMessage(Component.literal("✦ Nobody has explored beyond here yet")
                .withStyle(ChatFormatting.LIGHT_PURPLE), true);
    }
}
