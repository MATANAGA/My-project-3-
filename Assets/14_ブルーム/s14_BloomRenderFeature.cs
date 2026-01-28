using UnityEngine;
using UnityEngine.Rendering.Universal;

public class s14_BloomRenderFeature : ScriptableRendererFeature
{
    [Header("Materials")]
    public Material luminanceExtractMaterial;
    public Material blurMaterial;
    public Material compositeTextureMaterial;

    private s14_BloomRenderPass pass_;

    public override void Create()
    {
        pass_ = new s14_BloomRenderPass(luminanceExtractMaterial, blurMaterial, compositeTextureMaterial);

        // RenderGraph版はここは実質目安（AddRenderPassesで投入される）
        pass_.renderPassEvent = RenderPassEvent.AfterRenderingPostProcessing;
    }

    public override void AddRenderPasses(ScriptableRenderer renderer, ref RenderingData renderingData)
    {
        if (pass_ == null) return;
        renderer.EnqueuePass(pass_);
    }
}
