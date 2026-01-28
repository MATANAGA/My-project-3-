using UnityEngine;
using UnityEngine.Rendering.Universal;

// URP に RenderPass を渡すクラス
public class PostEffectRenderFeature : ScriptableRendererFeature
{
    // ポストエフェクト用 Material
    [SerializeField]
    private Material postEffectMaterial_;

    private PostEffectRenderPass renderPass_;

    // URP によって生成された時に呼ばれる
    public override void Create()
    {
        renderPass_ =
            new PostEffectRenderPass(postEffectMaterial_);

        // ポストプロセス前に実行
        renderPass_.renderPassEvent =
            RenderPassEvent.BeforeRenderingPostProcessing;
    }

    // RenderPass を Renderer に追加
    public override void AddRenderPasses(
        ScriptableRenderer renderer,
        ref RenderingData renderingData)
    {
        if (renderer != null)
        {
            renderer.EnqueuePass(renderPass_);
        }
    }
}
