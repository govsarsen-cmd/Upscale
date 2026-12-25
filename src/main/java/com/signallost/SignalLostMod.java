package com.signallost;

import com.signallost.entity.ModEntities;
import com.signallost.entity.ModItems;
import com.signallost.entity.WatcherEntity;
import net.fabricmc.api.ModInitializer;
import net.fabricmc.fabric.api.event.lifecycle.v1.ServerLifecycleEvents;
import net.minecraft.block.Block;
import net.minecraft.block.Blocks;
import net.minecraft.block.entity.ChestBlockEntity;
import net.minecraft.item.ItemStack;
import net.minecraft.item.Items;
import net.minecraft.nbt.NbtCompound;
import net.minecraft.nbt.NbtList;
import net.minecraft.nbt.NbtString;
import net.minecraft.server.MinecraftServer;
import net.minecraft.server.world.ServerWorld;
import net.minecraft.text.LiteralText;
import net.minecraft.text.Text;
import net.minecraft.util.math.BlockPos;
import net.minecraft.world.Heightmap;
import net.minecraft.world.PersistentState;

public class SignalLostMod implements ModInitializer {
    private static final String STATE_ID = "signallost_intro_v1";

    @Override
    public void onInitialize() {
        ModEntities.initialize();
        ModItems.initialize();
        ServerLifecycleEvents.SERVER_STARTED.register(SignalLostMod::onServerStarted);
    }

    private static void onServerStarted(MinecraftServer server) {
        ServerWorld world = server.getOverworld();
        IntroState state = world.getPersistentStateManager().getOrCreate(IntroState::new, STATE_ID);
        if (!state.generated) {

        BlockPos oldSpawn = world.getSpawnPos();
        int houseX = oldSpawn.getX() + 10;
        int houseZ = oldSpawn.getZ() + 6;
        int floorY = findSurfaceY(world, houseX + 3, houseZ + 3, 3);

        buildHouse(world, houseX, floorY, houseZ);

        int relayX = houseX + 132;
        int relayZ = houseZ - 96;
        int relayFloorY = world.getTopPosition(
                Heightmap.Type.MOTION_BLOCKING,
                new BlockPos(relayX, 0, relayZ)
        ).getY();

        buildRelaySite(world, relayX, relayFloorY, relayZ);
        putNoteInChest(world, new BlockPos(houseX + 2, floorY + 1, houseZ + 2),
                relayX, relayFloorY + 1, relayZ);

        world.setSpawnPos(new BlockPos(houseX + 3, floorY + 1, houseZ + 8), 180.0F);
        state.generated = true;
            state.markDirty();
        }

        // Separate flag upgrades already-generated worlds from mod v1.0.
        if (!state.watcherSpawned && spawnWatcher(world, world.getSpawnPos())) {
            state.watcherSpawned = true;
            state.markDirty();
        }
    }

    private static boolean spawnWatcher(ServerWorld world, BlockPos playerSpawn) {
        int houseX = playerSpawn.getX() - 3;
        int houseZ = playerSpawn.getZ() - 8;
        int watcherX = houseX + 3;
        int watcherZ = houseZ - 12;

        BlockPos ground = world.getTopPosition(
                Heightmap.Type.MOTION_BLOCKING,
                new BlockPos(watcherX, 0, watcherZ)
        );

        WatcherEntity watcher = new WatcherEntity(ModEntities.WATCHER, world);
        watcher.refreshPositionAndAngles(
                watcherX + 0.5D, ground.getY(), watcherZ + 0.5D, 0.0F, 0.0F
        );
        watcher.setPersistent();
        watcher.setInvulnerable(true);
        return world.spawnEntity(watcher);
    }

    private static int findSurfaceY(ServerWorld world, int centerX, int centerZ, int radius) {
        int result = world.getTopPosition(
                Heightmap.Type.MOTION_BLOCKING, new BlockPos(centerX, 0, centerZ)
        ).getY();

        for (int dx = -radius; dx <= radius; dx++) {
            for (int dz = -radius; dz <= radius; dz++) {
                int y = world.getTopPosition(
                        Heightmap.Type.MOTION_BLOCKING,
                        new BlockPos(centerX + dx, 0, centerZ + dz)
                ).getY();
                result = Math.max(result, y);
            }
        }
        return result;
    }

    private static void buildHouse(ServerWorld world, int x, int y, int z) {
        for (int dx = 0; dx < 7; dx++) {
            for (int dz = 0; dz < 7; dz++) {
                int terrainY = world.getTopPosition(
                        Heightmap.Type.MOTION_BLOCKING, new BlockPos(x + dx, 0, z + dz)
                ).getY();

                for (int fillY = terrainY; fillY < y; fillY++) {
                    set(world, new BlockPos(x + dx, fillY, z + dz), Blocks.COBBLESTONE);
                }
                for (int clearY = y + 1; clearY <= y + 7; clearY++) {
                    set(world, new BlockPos(x + dx, clearY, z + dz), Blocks.AIR);
                }
                set(world, new BlockPos(x + dx, y, z + dz), Blocks.SPRUCE_PLANKS);
            }
        }

        for (int wallY = 1; wallY <= 4; wallY++) {
            for (int dx = 0; dx < 7; dx++) {
                for (int dz = 0; dz < 7; dz++) {
                    boolean edge = dx == 0 || dx == 6 || dz == 0 || dz == 6;
                    if (!edge || (dz == 6 && dx == 3 && wallY <= 2)) {
                        continue;
                    }
                    set(world, new BlockPos(x + dx, y + wallY, z + dz), Blocks.SPRUCE_PLANKS);
                }
            }
        }

        for (int wallY = 1; wallY <= 4; wallY++) {
            set(world, new BlockPos(x, y + wallY, z), Blocks.SPRUCE_LOG);
            set(world, new BlockPos(x + 6, y + wallY, z), Blocks.SPRUCE_LOG);
            set(world, new BlockPos(x, y + wallY, z + 6), Blocks.SPRUCE_LOG);
            set(world, new BlockPos(x + 6, y + wallY, z + 6), Blocks.SPRUCE_LOG);
        }

        set(world, new BlockPos(x + 2, y + 2, z), Blocks.GRAY_STAINED_GLASS_PANE);
        set(world, new BlockPos(x + 4, y + 2, z), Blocks.GRAY_STAINED_GLASS_PANE);
        set(world, new BlockPos(x, y + 2, z + 2), Blocks.GRAY_STAINED_GLASS_PANE);
        set(world, new BlockPos(x + 6, y + 2, z + 4), Blocks.GRAY_STAINED_GLASS_PANE);
        set(world, new BlockPos(x + 1, y + 3, z + 1), Blocks.COBWEB);
        set(world, new BlockPos(x + 5, y + 3, z + 5), Blocks.COBWEB);

        for (int dx = -1; dx <= 7; dx++) {
            for (int dz = -1; dz <= 7; dz++) {
                set(world, new BlockPos(x + dx, y + 5, z + dz), Blocks.SPRUCE_SLAB);
            }
        }
        for (int dx = 2; dx <= 4; dx++) {
            for (int dz = 2; dz <= 4; dz++) {
                set(world, new BlockPos(x + dx, y + 6, z + dz), Blocks.SPRUCE_PLANKS);
            }
        }

        set(world, new BlockPos(x + 1, y + 1, z + 1), Blocks.BOOKSHELF);
        set(world, new BlockPos(x + 5, y + 1, z + 1), Blocks.TORCH);
        set(world, new BlockPos(x + 5, y + 1, z + 5), Blocks.REDSTONE_LAMP);
        set(world, new BlockPos(x + 3, y + 1, z + 5), Blocks.COBBLESTONE);

        for (int step = 1; step <= 7; step++) {
            BlockPos top = world.getTopPosition(
                    Heightmap.Type.MOTION_BLOCKING, new BlockPos(x + 3, 0, z + 6 + step)
            );
            set(world, top.down(), Blocks.GRAVEL);
        }

        set(world, new BlockPos(x + 3, y - 2, z + 3), Blocks.BARRIER);
    }

    private static void buildRelaySite(ServerWorld world, int x, int y, int z) {
        for (int dx = -2; dx <= 2; dx++) {
            for (int dz = -2; dz <= 2; dz++) {
                if ((dx == -2 && dz == -2) || (dx == 2 && dz == 2)) {
                    continue;
                }
                Block block = ((dx + dz) % 3 == 0) ? Blocks.CRACKED_STONE_BRICKS : Blocks.STONE_BRICKS;
                set(world, new BlockPos(x + dx, y, z + dz), block);
            }
        }

        set(world, new BlockPos(x, y + 1, z), Blocks.POLISHED_BLACKSTONE_BRICKS);
        set(world, new BlockPos(x, y + 2, z), Blocks.BLACKSTONE);
        set(world, new BlockPos(x, y + 3, z), Blocks.BLACKSTONE);
        set(world, new BlockPos(x, y + 4, z), Blocks.BLACKSTONE);
        set(world, new BlockPos(x, y + 5, z), Blocks.IRON_BARS);
        set(world, new BlockPos(x + 1, y + 4, z), Blocks.REDSTONE_LAMP);
        set(world, new BlockPos(x - 1, y + 1, z + 1), Blocks.COBWEB);
        set(world, new BlockPos(x + 2, y + 1, z - 1), Blocks.COBWEB);
        set(world, new BlockPos(x, y + 6, z), Blocks.SOUL_LANTERN);
        set(world, new BlockPos(x + 2, y + 1, z + 1), Blocks.COBBLESTONE);
    }

    private static void putNoteInChest(ServerWorld world, BlockPos chestPos,
                                       int targetX, int targetY, int targetZ) {
        set(world, chestPos, Blocks.CHEST);
        if (!(world.getBlockEntity(chestPos) instanceof ChestBlockEntity)) {
            return;
        }

        ChestBlockEntity chest = (ChestBlockEntity) world.getBlockEntity(chestPos);
        chest.setCustomName(new LiteralText("ПАПКА: SIGNAL LOST"));

        ItemStack book = new ItemStack(Items.WRITTEN_BOOK);
        NbtCompound tag = new NbtCompound();
        tag.putString("title", "Записка № 001");
        tag.putString("author", "Неизвестный");

        NbtList pages = new NbtList();
        pages.add(NbtString.of(Text.Serializer.toJson(new LiteralText(
                "ЕСЛИ ТЫ ЭТО ЧИТАЕШЬ...\n\nЯ оставил дом открытым не случайно. За лесом есть старая вышка. Я слышал оттуда голос, хотя электричества там нет."
        ))));
        pages.add(NbtString.of(Text.Serializer.toJson(new LiteralText(
                "СЛЕДУЮЩАЯ ТОЧКА\n\nСТАРАЯ ВЫШКА\n\nX: " + targetX
                        + "\nY: " + targetY
                        + "\nZ: " + targetZ
                        + "\n\nНе подходи к ней после трёх ударов. Если услышишь своё имя — не отвечай."
        ))));
        tag.put("pages", pages);
        book.setTag(tag);

        chest.setStack(0, book);
        chest.markDirty();
    }

    private static void set(ServerWorld world, BlockPos pos, Block block) {
        world.setBlockState(pos, block.getDefaultState(), 3);
    }

    private static final class IntroState extends PersistentState {
        private boolean generated;
        private boolean watcherSpawned;

        private IntroState() {
            super(STATE_ID);
        }

        @Override
        public void fromTag(NbtCompound tag) {
            this.generated = tag.getBoolean("generated");
            this.watcherSpawned = tag.getBoolean("watcherSpawned");
        }

        @Override
        public NbtCompound writeNbt(NbtCompound tag) {
            tag.putBoolean("generated", this.generated);
            tag.putBoolean("watcherSpawned", this.watcherSpawned);
            return tag;
        }
    }
}
