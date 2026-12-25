package com.signallost.entity;

import net.minecraft.entity.EntityType;
import net.minecraft.entity.ai.goal.LookAroundGoal;
import net.minecraft.entity.ai.goal.LookAtEntityGoal;
import net.minecraft.entity.mob.PathAwareEntity;
import net.minecraft.entity.player.PlayerEntity;
import net.minecraft.util.math.Vec3d;
import net.minecraft.world.World;

public class WatcherEntity extends PathAwareEntity {
    public WatcherEntity(EntityType<? extends PathAwareEntity> type, World world) {
        super(type, world);
        this.experiencePoints = 0;
    }

    @Override
    protected void initGoals() {
        this.goalSelector.add(1, new LookAtEntityGoal(this, PlayerEntity.class, 64.0F, 1.0F));
        this.goalSelector.add(2, new LookAroundGoal(this));
    }

    @Override
    public void tick() {
        super.tick();
        if (!this.world.isClient && this.age % 20 == 0) {
            PlayerEntity player = this.world.getClosestPlayer(this, 48.0D);
            if (player != null) {
                this.getLookControl().lookAt(player, 24.0F, 24.0F);
                if (this.squaredDistanceTo(player) < 100.0D && this.getNavigation().isIdle()) {
                    Vec3d away = this.getPos().subtract(player.getPos());
                    if (away.lengthSquared() < 0.001D) {
                        away = new Vec3d(0.0D, 0.0D, 1.0D);
                    }
                    away = away.normalize();
                    this.getNavigation().startMovingTo(
                            this.getX() + away.x * 22.0D,
                            this.getY(),
                            this.getZ() + away.z * 22.0D,
                            1.05D
                    );
                }
            }
        }
    }

    @Override
    public boolean isPushable() {
        return false;
    }

    @Override
    public boolean damage(net.minecraft.entity.damage.DamageSource source, float amount) {
        return false;
    }
}
