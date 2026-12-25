package com.signallost.entity;

import net.minecraft.item.Item;
import net.minecraft.item.ItemGroup;
import net.minecraft.item.SpawnEggItem;
import net.minecraft.util.Identifier;
import net.minecraft.util.registry.Registry;

public final class ModItems {
    public static final Item WATCHER_SPAWN_EGG = new SpawnEggItem(
            ModEntities.WATCHER, 0x08090B, 0xD8D8D8,
            new Item.Settings().group(ItemGroup.MISC)
    );

    private ModItems() {}

    public static void initialize() {
        Registry.register(Registry.ITEM, new Identifier("signallost", "watcher_spawn_egg"), WATCHER_SPAWN_EGG);
    }
}
