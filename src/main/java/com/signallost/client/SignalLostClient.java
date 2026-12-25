package com.signallost.client;

import com.signallost.client.render.WatcherRenderer;
import com.signallost.entity.ModEntities;
import com.signallost.entity.WatcherEntity;
import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientTickEvents;
import net.fabricmc.fabric.api.client.rendereregistry.v1.EntityRendererRegistry;
import net.fabricmc.fabric.api.client.rendering.v1.HudRenderCallback;
import net.minecraft.client.MinecraftClient;
import net.minecraft.client.gui.DrawableHelper;
import net.minecraft.client.util.math.MatrixStack;
import net.minecraft.sound.SoundEvents;

public class SignalLostClient implements ClientModInitializer {
    private static int scareTicks = 0;
    private static int scareCooldown = 0;
    private static int glitchSeed = 0;

    @Override
    public void onInitializeClient() {
        EntityRendererRegistry.INSTANCE.register(
                ModEntities.WATCHER,
                (dispatcher, context) -> new WatcherRenderer(dispatcher)
        );

        ClientTickEvents.END_CLIENT_TICK.register(client -> {
            if (scareCooldown > 0) scareCooldown--;
            if (scareTicks > 0) scareTicks--;
            if (client.world == null || client.player == null || scareCooldown > 0 || scareTicks > 0) return;

            WatcherEntity closeWatcher = client.world.getEntitiesByClass(
                    WatcherEntity.class,
                    client.player.getBoundingBox().expand(3.65D),
                    entity -> entity.isAlive() && client.player.canSee(entity)
            ).stream().findFirst().orElse(null);

            if (closeWatcher != null) {
                scareTicks = 32;
                scareCooldown = 140;
                glitchSeed = client.world.random.nextInt();
                client.player.playSound(SoundEvents.ENTITY_ENDERMAN_SCREAM, 1.7F, 0.55F);
            }
        });

        HudRenderCallback.EVENT.register((matrices, tickDelta) -> renderScare(matrices));
    }

    private static void renderScare(MatrixStack matrices) {
        if (scareTicks <= 0) return;
        MinecraftClient client = MinecraftClient.getInstance();
        if (client == null || client.getWindow() == null) return;

        int width = client.getWindow().getScaledWidth();
        int height = client.getWindow().getScaledHeight();
        int elapsed = 32 - scareTicks;
        int alpha = Math.min(225, 125 + elapsed * 4);
        DrawableHelper.fill(matrices, 0, 0, width, height, (alpha << 24) | 0x050506);

        int cx = width / 2;
        int cy = height / 2;
        int faceWidth = Math.max(46, width / 9);
        int faceHeight = Math.max(90, height / 2);
        int flicker = ((glitchSeed + elapsed * 31) & 7) - 3;
        DrawableHelper.fill(matrices, cx - faceWidth / 2 + flicker, cy - faceHeight / 2,
                cx + faceWidth / 2 + flicker, cy + faceHeight / 2, 0xFF030304);

        for (int i = 0; i < 7; i++) {
            int x = cx - faceWidth / 2 + 7 + i * Math.max(5, faceWidth / 8);
            int top = cy - faceHeight / 2 + ((i * 13 + elapsed * 3) % 17);
            int stripeHeight = faceHeight / 2 + ((i * 19 + elapsed * 7) % Math.max(10, faceHeight / 3));
            int stripeWidth = (i % 3 == 0) ? 4 : 2;
            DrawableHelper.fill(matrices, x, top, x + stripeWidth,
                    Math.min(cy + faceHeight / 2, top + stripeHeight),
                    (i % 2 == 0) ? 0xFFE7E7E7 : 0xFF85858A);
        }

        for (int i = 0; i < 9; i++) {
            int y = Math.floorMod(glitchSeed + elapsed * 17 + i * 47, Math.max(1, height));
            int x = Math.floorMod(glitchSeed / 7 + i * 83 + elapsed * 11, Math.max(1, width / 2));
            int lineWidth = Math.min(width - x, 12 + Math.floorMod(glitchSeed + i * 29, Math.max(1, width / 2)));
            DrawableHelper.fill(matrices, x, y, x + lineWidth, y + 1, 0x99D8D8D8);
        }

        if (scareTicks > 25 || (scareTicks & 3) == 0) {
            DrawableHelper.fill(matrices, 0, 0, width, height, 0x33FFFFFF);
        }
        String warning = "DON'T LOOK AWAY";
        client.textRenderer.drawWithShadow(matrices, warning,
                cx - client.textRenderer.getWidth(warning) / 2, height - 28, 0xFFE6E6E6);
    }
}
