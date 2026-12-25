package com.signallost.client.render;

import com.signallost.entity.WatcherEntity;
import net.minecraft.client.model.ModelPart;
import net.minecraft.client.render.entity.model.BipedEntityModel;

public class WatcherModel extends BipedEntityModel<WatcherEntity> {
    private final ModelPart leftLowerArm;
    private final ModelPart rightLowerArm;
    private final ModelPart leftLowerLeg;
    private final ModelPart rightLowerLeg;

    public WatcherModel() {
        super(0.0F, 0.0F, 64, 64);

        // Keep a recognizable humanoid silhouette: square head, narrow torso,
        // shoulders and limbs. The extensions are subtle, not Slenderman-long.
        this.leftLowerArm = new ModelPart(this, 40, 16);
        this.leftLowerArm.setPivot(0.0F, 9.0F, 0.0F);
        this.leftLowerArm.addCuboid(-1.0F, 0.0F, -1.0F, 2.0F, 9.0F, 2.0F);
        this.leftArm.addChild(this.leftLowerArm);

        this.rightLowerArm = new ModelPart(this, 48, 16);
        this.rightLowerArm.setPivot(0.0F, 9.0F, 0.0F);
        this.rightLowerArm.addCuboid(-1.0F, 0.0F, -1.0F, 2.0F, 9.0F, 2.0F);
        this.rightArm.addChild(this.rightLowerArm);

        this.leftLowerLeg = new ModelPart(this, 0, 40);
        this.leftLowerLeg.setPivot(0.0F, 9.0F, 0.0F);
        this.leftLowerLeg.addCuboid(-1.25F, 0.0F, -1.25F, 2.5F, 8.0F, 2.5F);
        this.leftLeg.addChild(this.leftLowerLeg);

        this.rightLowerLeg = new ModelPart(this, 12, 40);
        this.rightLowerLeg.setPivot(0.0F, 9.0F, 0.0F);
        this.rightLowerLeg.addCuboid(-1.25F, 0.0F, -1.25F, 2.5F, 8.0F, 2.5F);
        this.rightLeg.addChild(this.rightLowerLeg);
    }

    @Override
    public void setAngles(WatcherEntity entity, float limbAngle, float limbDistance,
                          float animationProgress, float headYaw, float headPitch) {
        super.setAngles(entity, limbAngle, limbDistance, animationProgress, headYaw, headPitch);

        float idle = (float) Math.sin(animationProgress * 0.045F);
        float twitch = (float) Math.sin(animationProgress * 0.19F) * 0.025F;

        this.head.yaw = headYaw * 0.017453292F;
        this.head.pitch = headPitch * 0.017453292F + 0.035F + twitch;
        this.head.roll = idle * 0.035F;

        // A slightly hunched posture and unnaturally still, hanging arms.
        this.body.pitch = 0.075F + idle * 0.012F;
        this.body.roll = idle * 0.018F;
        this.leftArm.pitch = -0.10F + (float) Math.cos(limbAngle * 0.65F) * limbDistance * 0.12F;
        this.rightArm.pitch = -0.10F - (float) Math.cos(limbAngle * 0.65F) * limbDistance * 0.12F;
        this.leftArm.roll = 0.045F + twitch;
        this.rightArm.roll = -0.045F - twitch;

        this.leftLowerArm.pitch = -0.06F;
        this.rightLowerArm.pitch = -0.06F;
        this.leftLeg.pitch = (float) Math.cos(limbAngle * 0.65F) * limbDistance * 0.55F;
        this.rightLeg.pitch = (float) Math.cos(limbAngle * 0.65F + Math.PI) * limbDistance * 0.55F;
    }
}
