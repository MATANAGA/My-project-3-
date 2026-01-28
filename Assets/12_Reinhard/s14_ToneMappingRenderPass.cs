using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.RenderGraphModule;
using UnityEngine.Rendering.RenderGraphModule.Util;
using UnityEngine.Rendering.Universal;

// ScriptableRenderPassを継承
public class s14_ToneMappingRenderPass : ScriptableRenderPass
{
    private Material material_ = null;

    public s14_ToneMappingRenderPass(Material postEffectMaterial)
    {
        // RenderFeatureから受け取ったマテリアルを保持
        material_ = postEffectMaterial;
    }

    // RenderGraphへの描画設定や描画実行など一連の操作
    public override void RecordRenderGraph(RenderGraph renderGraph, ContextContainer frameData)
    {
        // material_がnullなら何もしない（base.RecordRenderGraphは呼ばない）
        if (material_ == null)
        {
            return;
        }

        // このフレームの描画リソースを取得する
        UniversalResourceData resourceData = frameData.Get<UniversalResourceData>();

        // BackBufferがターゲットであれば仕様上読み込み不可なので早期リターン
        if (resourceData.isActiveTargetBackBuffer)
        {
            return;
        }

        // カメラ(描画予定)のテクスチャを取得
        TextureHandle cameraTexture = resourceData.activeColorTexture;

        // ポストエフェクトを適用したテクスチャを作るためにカメラの情報を取得
        TextureDesc tempDesc = renderGraph.GetTextureDesc(cameraTexture);

        // 名前などの一部設定は書き換える（デバッグ用）
        tempDesc.name = "_ToneMapping";
        // 深度値は使わない
        tempDesc.depthBufferBits = 0;

        // 仮テクスチャを作成
        TextureHandle tempTexture = renderGraph.CreateTexture(tempDesc);

        // cameraTextureにmaterial_を適用しtempTextureへ出力する設定を作成
        RenderGraphUtils.BlitMaterialParameters blitMaterialParameters =
            new RenderGraphUtils.BlitMaterialParameters(
                cameraTexture,
                tempTexture,
                material_,
                0
            );

        // その設定をURPに適用
        renderGraph.AddBlitPass(blitMaterialParameters, "BlitToneMapping");

        // ポストエフェクト結果を元のカメラテクスチャにコピー
        renderGraph.AddCopyPass(tempTexture, cameraTexture, "CopyToneMapping");
    }
}
