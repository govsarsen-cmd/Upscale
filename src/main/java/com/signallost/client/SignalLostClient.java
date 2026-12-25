package com.signallost.client;

import com.signallost.entity.ModEntities;
import com.signallost.client.render.WatcherRenderer;
import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.fabric.api.client.rendereregistry.v1.EntityRendererRegistry;

public class SignalLostClient implements ClientModInitializer {
    @Override
    public void onInitializeClient() {
        EntityRendererRegistry.INSTANCE.register(
                ModEntities.WATCHER,
                (dispatcher, context) -> new WatcherRenderer(dispatcher)
        );
    }
}
