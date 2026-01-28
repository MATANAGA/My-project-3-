using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.RenderGraphModule;
using UnityEngine.Rendering.RenderGraphModule.Util;
using UnityEngine.Rendering.Universal;

public class s14_BloomRenderPass : ScriptableRenderPass
{
    // ブラー用マテリアル（13_01AverageBlur など）
    private Material blurMaterial_ = null;

    // 輝度抽出用マテリアル（14_01LuminanceExtract）
    private Material luminanceExtractMaterial_ = null;

    // テクスチャ合成用マテリアル（14_01TextureComposite）
    private Material compositeTextureMaterial_ = null;

    // シェーダ内で定義されている変数ID（_OtherTexture）
    static readonly int luminanceBlurTextureId = Shader.PropertyToID("_OtherTexture");

    // 合成パスで受け渡すデータ
    class CompositePassData
    {
        // _BlitTexture に渡されるテクスチャ
        public TextureHandle sourceTexture;
        // 合成用テクスチャ
        public TextureHandle otherTexture;
        // 出力先
        public TextureHandle destination;
        // 適用するマテリアル
        public Material material;
    }

    // RenderFeature から各マテリアルを受け取る
    public s14_BloomRenderPass(
        Material luminanceExtractMaterial,
        Material blurMaterial,
        Material compositeTextureMaterial)
    {
        blurMaterial_ = blurMaterial;
        compositeTextureMaterial_ = compositeTextureMaterial;
        luminanceExtractMaterial_ = luminanceExtractMaterial;
    }

    public override void RecordRenderGraph(RenderGraph renderGraph, ContextContainer frameData)
    {
        // nullチェック（何もせず終了）
        if (blurMaterial_ == null || compositeTextureMaterial_ == null || luminanceExtractMaterial_ == null)
        {
            return; // ★ base.RecordRenderGraph は呼ばない
        }

        // このフレームの描画リソースを取得
        UniversalResourceData resourceData = frameData.Get<UniversalResourceData>();

        // BackBuffer がターゲットなら読み取り不可なので終了
        if (resourceData.isActiveTargetBackBuffer)
        {
            return; // ★ base.RecordRenderGraph は呼ばない
        }

        // カメラのカラーターゲット
        TextureHandle cameraTexture = resourceData.activeColorTexture;

        // ---------- 元サイズ一時テクスチャ ----------
        TextureDesc originalDesc = renderGraph.GetTextureDesc(cameraTexture);
        originalDesc.name = "_OriginalTexture";
        originalDesc.depthBufferBits = 0;
        TextureHandle origTempTexture = renderGraph.CreateTexture(originalDesc);

        // ---------- 縮小テクスチャ ----------
        TextureDesc smallDesc = originalDesc;
        smallDesc.name = "_SmallTempTexture";
        smallDesc.depthBufferBits = 0;

        int div = 4;
        smallDesc.width /= div;
        smallDesc.height /= div;

        smallDesc.format =
            UnityEngine.Experimental.Rendering.GraphicsFormat.R8G8B8A8_UNorm;

        TextureHandle luminanceTexture = renderGraph.CreateTexture(smallDesc);
        TextureHandle luminanceBlurTexture = renderGraph.CreateTexture(smallDesc);

        // ---------- 1) 輝度抽出 ----------
        var extractParams = new RenderGraphUtils.BlitMaterialParameters(
            cameraTexture,
            luminanceTexture,
            luminanceExtractMaterial_,
            0
        );
        renderGraph.AddBlitPass(extractParams, "LuminanceExtractBlit");

        // ---------- 2) ブラー ----------
        var blurParams = new RenderGraphUtils.BlitMaterialParameters(
            luminanceTexture,
            luminanceBlurTexture,
            blurMaterial_,
            0
        );
        renderGraph.AddBlitPass(blurParams, "BrightnessBlit");

        // ---------- 3) 合成（自作Blit） ----------
        using (IRasterRenderGraphBuilder builder =
               renderGraph.AddRasterRenderPass("BloomComposite", out CompositePassData passData))
        {
            passData.sourceTexture = cameraTexture;
            passData.otherTexture = luminanceBlurTexture;
            passData.destination = origTempTexture;
            passData.material = compositeTextureMaterial_;

            builder.UseTexture(passData.sourceTexture);
            builder.UseTexture(passData.otherTexture);
            builder.SetRenderAttachment(passData.destination, 0);

            builder.SetRenderFunc((CompositePassData data, RasterGraphContext ctx) =>
            {
                data.material.SetTexture(luminanceBlurTextureId, data.otherTexture);

                Blitter.BlitTexture(
                    ctx.cmd,
                    data.sourceTexture,
                    new Vector4(1, 1, 0, 0),
                    data.material,
                    0
                );
            });
        }

        // ---------- 4) 元に戻す ----------
        renderGraph.AddCopyPass(origTempTexture, cameraTexture, "CopyBloom");
    }
}
