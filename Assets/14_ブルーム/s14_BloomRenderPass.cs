using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.RenderGraphModule;
using UnityEngine.Rendering.RenderGraphModule.Util;
using UnityEngine.Rendering.Universal;

public class s14_BloomRenderPass : ScriptableRenderPass
{
    // ブラー用マテリアル（Kawase式Bloomでは複数回使う）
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

    /// <summary>
    /// 二つのテクスチャを合成するBlitを組み立てる。
    /// </summary>
    /// <param name="renderGraph">使用しているRenderGraph</param>
    /// <param name="sourceTexture">一つ目の合成元テクスチャ</param>
    /// <param name="composeTexture">二つ目の合成元テクスチャ（_OtherTextureに渡す）</param>
    /// <param name="destinationTexture">出力先テクスチャ</param>
    private void ComposeBlit(
        RenderGraph renderGraph,
        TextureHandle sourceTexture,
        TextureHandle composeTexture,
        TextureHandle destinationTexture)
    {
        // Blitコマンドを自作する（RasterRenderPass）
        using (IRasterRenderGraphBuilder builder =
               renderGraph.AddRasterRenderPass("BloomComposite", out CompositePassData passData))
        {
            passData.sourceTexture = sourceTexture;
            passData.otherTexture = composeTexture;
            passData.destination = destinationTexture;
            passData.material = compositeTextureMaterial_;

            // 使用するテクスチャを登録
            builder.UseTexture(passData.sourceTexture);
            builder.UseTexture(passData.otherTexture);

            // 出力先
            builder.SetRenderAttachment(passData.destination, 0);

            // 描画関数登録
            builder.SetRenderFunc((CompositePassData data, RasterGraphContext ctx) =>
            {
                // 合成用テクスチャを _OtherTexture に渡す
                data.material.SetTexture(luminanceBlurTextureId, data.otherTexture);

                // 第三引数はScaleBias（拡縮=1、スクロール=0）
                Blitter.BlitTexture(
                    ctx.cmd,
                    data.sourceTexture,
                    new Vector4(1, 1, 0, 0),
                    data.material,
                    0
                );
            });
        }
    }

    public override void RecordRenderGraph(RenderGraph renderGraph, ContextContainer frameData)
    {
        // nullチェック（何もせず終了）
        if (blurMaterial_ == null || compositeTextureMaterial_ == null || luminanceExtractMaterial_ == null)
        {
            return;
        }

        // このフレームの描画リソースを取得
        UniversalResourceData resourceData = frameData.Get<UniversalResourceData>();

        // BackBuffer がターゲットなら読み取り不可なので終了
        if (resourceData.isActiveTargetBackBuffer)
        {
            return;
        }

        // カメラのカラーターゲット
        TextureHandle cameraTexture = resourceData.activeColorTexture;

        // ========= 元サイズ一時テクスチャ（Ping-Pong用に2枚） =========
        TextureDesc originalDesc = renderGraph.GetTextureDesc(cameraTexture);
        originalDesc.depthBufferBits = 0;

        originalDesc.name = "_OrigTempA";
        TextureHandle origTempA = renderGraph.CreateTexture(originalDesc);

        originalDesc.name = "_OrigTempB";
        TextureHandle origTempB = renderGraph.CreateTexture(originalDesc);

        // ========= 縮小テクスチャ（輝度抽出＆ブラー用） =========
        TextureDesc smallDesc = originalDesc;
        smallDesc.name = "_SmallTempTexture";
        smallDesc.depthBufferBits = 0;

        int div = 4;
        smallDesc.width /= div;
        smallDesc.height /= div;

        // 輝度抽出後は0～1に丸められるのでUNormでOK
        smallDesc.format = UnityEngine.Experimental.Rendering.GraphicsFormat.R8G8B8A8_UNorm;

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

        // ---------- 3) 合成（川瀬式：複数回合成する） ----------
        // ※同じTextureHandleを入力と出力に同時に使えないため、交互に出力する

        // 例：3回合成（回数は課題に合わせて調整）
        ComposeBlit(renderGraph, cameraTexture, luminanceBlurTexture, origTempA); // 1回目
        ComposeBlit(renderGraph, origTempA, luminanceBlurTexture, origTempB); // 2回目
        ComposeBlit(renderGraph, origTempB, luminanceBlurTexture, origTempA); // 3回目

        // ---------- 4) 元に戻す ----------
        renderGraph.AddCopyPass(origTempA, cameraTexture, "CopyBloom");
    }
}
