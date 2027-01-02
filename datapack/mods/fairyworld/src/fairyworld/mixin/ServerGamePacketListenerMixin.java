package fairyworld.mixin;

import fairyworld.FairyCommands;
import net.minecraft.network.chat.LastSeenMessages;
import net.minecraft.network.protocol.game.ServerboundChatCommandSignedPacket;
import net.minecraft.network.protocol.game.ServerboundCommandSuggestionPacket;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.server.network.ServerGamePacketListenerImpl;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

/** Commands that a player types or clicks in chat. */
@Mixin(ServerGamePacketListenerImpl.class)
abstract class ServerGamePacketListenerMixin {
    @Shadow public ServerPlayer player;
    @Shadow private int tickCount;

    @Inject(method = "performUnsignedChatCommand", at = @At("HEAD"), cancellable = true)
    private void fairyworld$powersOnly(String command, CallbackInfo ci) {
        if (!FairyCommands.mayType(player, command, tickCount)) ci.cancel();
    }

    @Inject(method = "performSignedChatCommand", at = @At("HEAD"), cancellable = true)
    private void fairyworld$powersOnly(ServerboundChatCommandSignedPacket packet, LastSeenMessages seen,
            CallbackInfo ci) {
        if (!FairyCommands.mayType(player, packet.command(), tickCount)) ci.cancel();
    }

    @Inject(method = "handleCustomCommandSuggestions", at = @At("HEAD"), cancellable = true)
    private void fairyworld$suggestNothing(ServerboundCommandSuggestionPacket packet, CallbackInfo ci) {
        if (FairyCommands.isLimited(player)) ci.cancel();
    }
}
