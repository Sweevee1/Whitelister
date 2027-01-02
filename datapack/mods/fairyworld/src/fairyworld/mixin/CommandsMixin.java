package fairyworld.mixin;

import fairyworld.FairyCommands;
import net.minecraft.commands.CommandSourceStack;
import net.minecraft.commands.Commands;
import net.minecraft.network.protocol.game.ClientboundCommandsPacket;
import net.minecraft.server.level.ServerPlayer;
import org.spongepowered.asm.mixin.Final;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(Commands.class)
abstract class CommandsMixin {
    @Shadow @Final
    private static ClientboundCommandsPacket.NodeInspector<CommandSourceStack> COMMAND_NODE_INSPECTOR;

    @Inject(method = "sendCommands", at = @At("HEAD"), cancellable = true)
    private void fairyworld$offerPowersOnly(ServerPlayer player, CallbackInfo ci) {
        if (!FairyCommands.isLimited(player)) return;
        player.connection.send(new ClientboundCommandsPacket(FairyCommands.offered(), COMMAND_NODE_INSPECTOR));
        ci.cancel();
    }
}
