package com.signallost.client.render;

import com.signallost.entity.WatcherEntity;
import net.minecraft.client.render.entity.EntityRenderDispatcher;
import net.minecraft.client.render.entity.MobEntityRenderer;
import net.minecraft.client.util.math.MatrixStack;
import net.minecraft.util.Identifier;

public class WatcherRenderer extends MobEntityRenderer<WatcherEntity, WatcherModel> {
    private static final Identifier TEXTURE =
            new Identifier("signallost", "textures/entity/watcher.png");

    public WatcherRenderer(EntityRenderDispatcher dispatcher) {
        super(dispatcher, new WatcherModel(), 0.45F);
    }

    @Override
    protected void scale(WatcherEntity entity, MatrixStack matrices, float amount) {
        // Taller than the 1.8-block player model while keeping a grounded silhouette.
        matrices.scale(0.92F, 1.32F, 0.92F);
    }

    @Override
    public Identifier getTexture(WatcherEntity entity) {
        return TEXTURE;
    }

    @Override
    public boolean hasLabel(WatcherEntity entity) {
        return false;
    }
}
