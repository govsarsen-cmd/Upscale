package com.signallost.client.render;

import com.signallost.entity.WatcherEntity;
import net.minecraft.client.model.ModelPart;
import net.minecraft.client.render.entity.model.BipedEntityModel;

public class WatcherModel extends BipedEntityModel<WatcherEntity> {
    public WatcherModel() {
        super(0.0F, 0.0F, 64, 64);

        ModelPart leftForearm = new ModelPart(this, 40, 16);
        leftForearm.setPivot(0.0F, 9.0F, 0.0F);
        leftForearm.addCuboid(-1.0F, 0.0F, -1.0F, 2.0F, 16.0F, 2.0F);
        this.leftArm.addChild(leftForearm);

        ModelPart rightForearm = new ModelPart(this, 48, 16);
        rightForearm.setPivot(0.0F, 9.0F, 0.0F);
        rightForearm.addCuboid(-1.0F, 0.0F, -1.0F, 2.0F, 16.0F, 2.0F);
        this.rightArm.addChild(rightForearm);

        ModelPart leftShin = new ModelPart(this, 0, 40);
        leftShin.setPivot(0.0F, 10.0F, 0.0F);
        leftShin.addCuboid(-1.5F, 0.0F, -1.5F, 3.0F, 14.0F, 3.0F);
        this.leftLeg.addChild(leftShin);

        ModelPart rightShin = new ModelPart(this, 12, 40);
        rightShin.setPivot(0.0F, 10.0F, 0.0F);
        rightShin.addCuboid(-1.5F, 0.0F, -1.5F, 3.0F, 14.0F, 3.0F);
        this.rightLeg.addChild(rightShin);
    }

    @Override
    public void setAngles(WatcherEntity entity, float limbAngle, float limbDistance,
                          float animationProgress, float headYaw, float headPitch) {
        super.setAngles(entity, limbAngle, limbDistance, animationProgress, headYaw, headPitch);
        this.head.yaw = headYaw * 0.017453292F;
        this.head.pitch = headPitch * 0.017453292F + 0.06F;
        this.body.roll = (float) Math.sin(animationProgress * 0.035F) * 0.025F;
        this.leftArm.roll = 0.045F;
        this.rightArm.roll = -0.045F;
    }
}
