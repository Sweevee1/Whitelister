package fairyworld;

import com.mojang.brigadier.builder.LiteralArgumentBuilder;
import com.mojang.brigadier.tree.RootCommandNode;
import java.util.List;
import java.util.regex.Pattern;
import net.minecraft.ChatFormatting;
import net.minecraft.commands.CommandSourceStack;
import net.minecraft.commands.Commands;
import net.minecraft.network.chat.Component;
import net.minecraft.server.level.ServerPlayer;

/**
 * The only commands a fairy can type are their own powers. Other data packs give every player
 * triggers (camera mode, weather and so on), and those are not for guests.
 * Somebody who just joined may be about to become a fairy (Whitelister needs a few seconds to see
 * the join), so for a moment nobody but ops can type commands.
 * Commands that the console or a data pack runs on a fairy are not affected, and neither are ops.
 */
public final class FairyCommands {
    private static final List<String> POWERS =
            List.of("heal", "speed", "haste", "nightvision", "light", "ping", "sparkle");
    private static final Pattern ALLOWED =
            Pattern.compile("trigger fairy_(" + String.join("|", POWERS) + ")( (add|set) -?\\d+)?");

    private static final int JOIN_TICKS = 200;

    public static boolean isLimited(ServerPlayer player) {
        return FairyWorld.isFairy(player) && !isOp(player);
    }

    static boolean isOp(ServerPlayer player) {
        return player.level().getServer().getPlayerList().isOp(player.nameAndId());
    }

    /** False (and the player is told) if this player may not type this command.
     *  ticksOnline counts from the join; dying doesn't restart it. */
    public static boolean mayType(ServerPlayer player, String command, int ticksOnline) {
        if (ALLOWED.matcher(command.strip()).matches()) return true;
        boolean fairy = isLimited(player);
        if (!fairy && (ticksOnline >= JOIN_TICKS || isOp(player))) return true;
        player.sendSystemMessage(Component.literal(fairy ? "✦ Fairies can't use commands"
                        : "✦ You just joined: commands work in a few seconds")
                .withStyle(ChatFormatting.LIGHT_PURPLE), true);
        return false;
    }

    /** What a fairy's client offers and completes after typing "/". */
    public static RootCommandNode<CommandSourceStack> offered() {
        LiteralArgumentBuilder<CommandSourceStack> trigger = Commands.literal("trigger");
        for (String power : POWERS) trigger.then(Commands.literal("fairy_" + power).executes(c -> 0));
        RootCommandNode<CommandSourceStack> root = new RootCommandNode<>();
        root.addChild(trigger.build());
        return root;
    }

    /** Their role started or ended. */
    static void resend(ServerPlayer player) {
        player.level().getServer().getCommands().sendCommands(player);
    }

    private FairyCommands() {}
}
