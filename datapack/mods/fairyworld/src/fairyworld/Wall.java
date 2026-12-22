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
        if (!sent.isEmpty() && now % 5 == 0) sparkle(player, level, now);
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

    /** A little magic where the fairy is about to touch the wall, so it isn't a mystery. */
    private void sparkle(ServerPlayer player, ServerLevel level, int now) {
        double best = 6;
        double bx = 0, bz = 0;
        for (Piece p : sent) {
            if (p.sectionY != sectionY) continue;
            boolean xFace = p.side.getStepX() != 0;
            double x = xFace ? (p.x << 4) + (p.side == Direction.EAST ? 15 : 1)
                    : Math.clamp(player.getX(), p.x << 4, (p.x << 4) + 16);
            double z = xFace ? Math.clamp(player.getZ(), p.z << 4, (p.z << 4) + 16)
                    : (p.z << 4) + (p.side == Direction.SOUTH ? 15 : 1);
            double d = Math.hypot(x - player.getX(), z - player.getZ());
            if (d < best) {
                best = d;
                bx = x;
                bz = z;
            }
        }
        if (best >= 6) return;
        level.sendParticles(player, ParticleTypes.END_ROD, false, false,
                bx, player.getY() + 1, bz, 1, 1.2, 1.2, 1.2, 0.01);
        if (best < 2 && now % 20 == 0) tell(player);
    }

    static void tell(ServerPlayer player) {
        player.sendSystemMessage(Component.literal("✦ Nobody has explored beyond here yet")
                .withStyle(ChatFormatting.LIGHT_PURPLE), true);
    }
}
