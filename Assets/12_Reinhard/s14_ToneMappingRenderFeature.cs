using UnityEngine;
using UnityEngine.Rendering.Universal;

// URPにRenderPassを渡すためのクラス
public class s14_ToneMappingRenderFeature : ScriptableRendererFeature
{
    // ポストエフェクト計算用のマテリアル
    [SerializeField]
    private Material postEffectMaterial_;

    // URPに渡すRenderPass
    private s14_ToneMappingRenderPass renderPass_;

    // このクラスがURPによって生成されたときに呼ばれる関数
    public override void Create()
    {
        renderPass_ = new s14_ToneMappingRenderPass(postEffectMaterial_);

        // レンダリング完了後、他ポストエフェクトが適用される前
        renderPass_.renderPassEvent = RenderPassEvent.BeforeRenderingPostProcessing;
    }

    // パスを追加する関数
    public override void AddRenderPasses(ScriptableRenderer renderer, ref RenderingData renderingData)
    {
        if (renderPass_ != null)
        {
            renderer.EnqueuePass(renderPass_);
        }
    }
}
