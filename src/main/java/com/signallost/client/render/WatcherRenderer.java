package com.signallost.client.render;

import com.signallost.entity.WatcherEntity;
import net.minecraft.client.render.entity.EntityRenderDispatcher;
import net.minecraft.client.render.entity.MobEntityRenderer;
import net.minecraft.util.Identifier;

public class WatcherRenderer extends MobEntityRenderer<WatcherEntity, WatcherModel> {
    private static final Identifier TEXTURE =
            new Identifier("signallost", "textures/entity/watcher.png");

    public WatcherRenderer(EntityRenderDispatcher dispatcher) {
        super(dispatcher, new WatcherModel(), 0.45F);
    }

    @Override
    protected Identifier getTexture(WatcherEntity entity) {
        return TEXTURE;
    }

    @Override
    protected boolean hasLabel(WatcherEntity entity) {
        return false;
    }
}
