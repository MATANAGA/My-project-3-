using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.RenderGraphModule;
using UnityEngine.Rendering.RenderGraphModule.Util;
using UnityEngine.Rendering.Universal;

// ScriptableRenderPass を継承
public class PostEffectRenderPass : ScriptableRenderPass
{
    private Material material_ = null;

    // コンストラクタ：Material を受け取る
    public PostEffectRenderPass(Material postEffectMaterial)
    {
        material_ = postEffectMaterial;
    }

    // RenderGraph 用の描画設定
    public override void RecordRenderGraph(
        RenderGraph renderGraph,
        ContextContainer frameData)
    {
        // Material が無い場合は通常描画
        if (material_ == null)
        {
            base.RecordRenderGraph(renderGraph, frameData);
            return;
        }

        // 現在フレームのリソースを取得
        UniversalResourceData resourceData =
            frameData.Get<UniversalResourceData>();

        // BackBuffer は読み込めないため終了
        if (resourceData.isActiveTargetBackBuffer)
        {
            return;
        }

        // カメラのカラーターゲット
        TextureHandle cameraTexture =
            resourceData.activeColorTexture;

        // 一時テクスチャを作成
        TextureDesc tempDesc =
            renderGraph.GetTextureDesc(cameraTexture);

        tempDesc.name = "_GreenTempTexture";
        tempDesc.depthBufferBits = 0;

        TextureHandle tempTexture =
            renderGraph.CreateTexture(tempDesc);

        // カメラ → 一時テクスチャ（Material 適用）
        var blitParams =
            new RenderGraphUtils.BlitMaterialParameters(
                cameraTexture,
                tempTexture,
                material_,
                0);

        renderGraph.AddBlitPass(
            blitParams,
            "BlitGreenPostEffect");

        // 一時テクスチャ → カメラ
        renderGraph.AddCopyPass(
            tempTexture,
            cameraTexture,
            "CopyGreenPostEffect");
    }
}
