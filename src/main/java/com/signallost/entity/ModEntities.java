package com.signallost.entity;

import net.fabricmc.fabric.api.object.builder.v1.entity.FabricDefaultAttributeRegistry;
import net.fabricmc.fabric.api.object.builder.v1.entity.FabricEntityTypeBuilder;
import net.minecraft.entity.EntityDimensions;
import net.minecraft.entity.EntityType;
import net.minecraft.entity.SpawnGroup;
import net.minecraft.entity.attribute.EntityAttributes;
import net.minecraft.entity.mob.MobEntity;
import net.minecraft.util.Identifier;
import net.minecraft.util.registry.Registry;

public final class ModEntities {
    public static final EntityType<WatcherEntity> WATCHER = Registry.register(
            Registry.ENTITY_TYPE,
            new Identifier("signallost", "watcher"),
            FabricEntityTypeBuilder.create(SpawnGroup.MONSTER, WatcherEntity::new)
                    .dimensions(EntityDimensions.fixed(0.72F, 2.65F))
                    .trackRangeBlocks(80)
                    .trackedUpdateRate(2)
                    .build()
    );

    private ModEntities() {
    }

    public static void initialize() {
        FabricDefaultAttributeRegistry.register(
                WATCHER,
                MobEntity.createMobAttributes()
                        .add(EntityAttributes.GENERIC_MAX_HEALTH, 40.0D)
                        .add(EntityAttributes.GENERIC_MOVEMENT_SPEED, 0.22D)
                        .add(EntityAttributes.GENERIC_FOLLOW_RANGE, 64.0D)
        );
    }
}
