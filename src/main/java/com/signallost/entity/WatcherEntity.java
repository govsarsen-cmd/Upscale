package com.signallost.entity;

import net.minecraft.entity.EntityType;
import net.minecraft.entity.ai.goal.LookAtEntityGoal;
import net.minecraft.entity.ai.goal.MeleeAttackGoal;
import net.minecraft.entity.ai.goal.WanderAroundFarGoal;
import net.minecraft.entity.mob.PathAwareEntity;
import net.minecraft.entity.player.PlayerEntity;
import net.minecraft.util.math.Vec3d;
import net.minecraft.world.World;

public class WatcherEntity extends PathAwareEntity {
    private int stareTicks;
    private int fleeCooldown;

    public WatcherEntity(EntityType<? extends PathAwareEntity> type, World world) {
        super(type, world);
        this.experiencePoints = 0;
    }

    @Override
    protected void initGoals() {
        this.goalSelector.add(1, new MeleeAttackGoal(this, 1.22D, true));
        this.goalSelector.add(5, new WanderAroundFarGoal(this, 0.72D));
        this.goalSelector.add(6, new LookAtEntityGoal(this, PlayerEntity.class, 48.0F, 1.0F));
    }

    @Override
    public void tick() {
        super.tick();
        if (this.world.isClient || this.age % 10 != 0) return;

        if (fleeCooldown > 0) fleeCooldown--;
        PlayerEntity player = this.world.getClosestPlayer(this, 40.0D);
        if (player == null || !player.isAlive()) {
            this.setTarget(null);
            stareTicks = 0;
            return;
        }

        double distance = this.squaredDistanceTo(player);
        boolean watched = distance < 32.0D * 32.0D && isPlayerLookingAtMe(player);

        if (watched) {
            stareTicks += 10;
            this.setTarget(null);
            if (fleeCooldown <= 0) this.getNavigation().stop();
            this.getLookControl().lookAt(player, 30.0F, 30.0F);

            // The longer the player stares, the more aggressively the Watcher retreats.
            if (stareTicks >= 40 && fleeCooldown <= 0) {
                Vec3d away = this.getPos().subtract(player.getPos()).normalize();
                if (away.lengthSquared() < 0.001D) away = new Vec3d(1.0D, 0.0D, 0.0D);
                this.getNavigation().startMovingTo(
                        this.getX() + away.x * 18.0D,
                        this.getY(),
                        this.getZ() + away.z * 18.0D,
                        1.65D
                );
                fleeCooldown = 80;
                stareTicks = 0;
            }
        } else {
            stareTicks = Math.max(0, stareTicks - 5);
            if (distance < 34.0D * 34.0D) {
                this.setTarget(player);
                this.getLookControl().lookAt(player, 30.0F, 30.0F);
                if (distance > 5.0D * 5.0D && this.getNavigation().isIdle()) {
                    this.getNavigation().startMovingTo(player, 1.18D);
                }
            } else {
                this.setTarget(null);
            }
        }
    }

    private boolean isPlayerLookingAtMe(PlayerEntity player) {
        Vec3d look = player.getRotationVec(1.0F).normalize();
        Vec3d toMe = new Vec3d(
                this.getX() - player.getX(),
                this.getY() + 1.35D - player.getEyeY(),
                this.getZ() - player.getZ()
        ).normalize();
        return look.dotProduct(toMe) > 0.94D && player.canSee(this);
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
