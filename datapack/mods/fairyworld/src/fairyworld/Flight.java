package fairyworld;

import net.minecraft.nbt.CompoundTag;
import net.minecraft.resources.Identifier;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.world.entity.player.Abilities;
import net.minecraft.world.level.GameType;

/**
 * Fairies fly with the game's own flight ability, the one creative mode uses, so the client
 * does all the moving and nothing lags. There is no command for it: only the "fairy" tag.
 */
final class Flight {
    private static final Identifier CONFIG = Identifier.fromNamespaceAndPath("fairy", "config");
    private static final float NORMAL = 0.05F;
    /** flight_speed is a percentage, and 25 is creative speed. */
    private static final float PER_PERCENT = NORMAL / 25;

    private static float speed = NORMAL;

    static void readSpeed(MinecraftServer server) {
        CompoundTag config = server.getCommandStorage().get(CONFIG);
        speed = Math.clamp(config.getIntOr("flight_speed", 25), 1, 100) * PER_PERCENT;
    }

    static void on(ServerPlayer player) {
        set(player, true, speed);
    }

    static void off(ServerPlayer player) {
        set(player, false, NORMAL);
    }

    /** Creative and spectator players have their own flight; only their speed is put back. */
    private static void set(ServerPlayer player, boolean fly, float speed) {
        GameType mode = player.gameMode();
        boolean ownFlight = mode == GameType.CREATIVE || mode == GameType.SPECTATOR;
        if (ownFlight) speed = NORMAL;
        Abilities abilities = player.getAbilities();
        boolean changed = false;
        if (!ownFlight && abilities.mayfly != fly) {
            abilities.mayfly = fly;
            // Logging in or changing game mode switches flight off. In the air, carry on flying
            // instead of dropping until they double-tap SPACE.
            abilities.flying = fly && !player.onGround();
            changed = true;
        }
        if (abilities.getFlyingSpeed() != speed) {
            abilities.setFlyingSpeed(speed);
            changed = true;
        }
        if (changed) player.onUpdateAbilities();
    }

    private Flight() {}
}
