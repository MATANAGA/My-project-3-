using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.RenderGraphModule;
using UnityEngine.Rendering.Universal;
using UnityEngine.Rendering.RenderGraphModule.Util;

public class ToneMappingRenderPass : ScriptableRenderPass
{
    private Material material_ = null;

    public ToneMappingRenderPass(Material postEffectMaterial)
    {
        material_ = postEffectMaterial;
    }

    public override void RecordRenderGraph(RenderGraph renderGraph, ContextContainer frameData)
    {
        if (material_ == null)
        {
            base.RecordRenderGraph(renderGraph, frameData);
            return;
        }

        UniversalResourceData resourceData = frameData.Get<UniversalResourceData>();

        // BackBuffer 读不了，直接走默认流程
        if (resourceData.isActiveTargetBackBuffer)
        {
            base.RecordRenderGraph(renderGraph, frameData);
            return;
        }

        // 当前相机的颜色纹理
        TextureHandle cameraTexture = resourceData.activeColorTexture;

        // 创建临时纹理描述
        TextureDesc tempDesc = renderGraph.GetTextureDesc(cameraTexture);
        tempDesc.name = "ToneMapping";
        tempDesc.depthBufferBits = 0;

        // 创建临时纹理
        TextureHandle tempTexture = renderGraph.CreateTexture(tempDesc);

        // Blit：cameraTexture -> tempTexture（套 material）
        var blitParams = new RenderGraphUtils.BlitMaterialParameters(
            cameraTexture, tempTexture, material_, 0);

        renderGraph.AddBlitPass(blitParams, "BlitToneMapping");

        // Copy：tempTexture -> cameraTexture
        renderGraph.AddCopyPass(tempTexture, cameraTexture, "CopyToneMapping");
    }
}
