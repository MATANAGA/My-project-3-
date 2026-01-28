Shader "Custom/13_02GaussianBlur"
{
    Properties
    {
        // 1カーネルあたりのサンプリング間隔（ブラ―密度）
        _Stepwidth("ブラ―密度", Range(0.001, 0.02)) = 0.005

        // ガウス関数のシグマ値（ブラ―強度）
        _Sigma("ブラ―強度", Range(0, 0.01)) = 0.01
    }

    SubShader
    {
        // URP使用宣言
        Tags { "RenderPipeline" = "UniversalPipeline" }

        Pass
        {
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag

            // エディタ同期コンパイル
            #pragma editor_sync_compilation

            // URPコアライブラリ
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            // ポストエフェクト用Blitライブラリ
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"

            // Propertiesで設定した変数はCBUFFERで管理
            CBUFFER_START(UnityPerMaterial)
                float _Stepwidth;
                float _Sigma;
            CBUFFER_END

            // -----------------------------
            // ガウス関数
            // -----------------------------
            float Gaussian(float x, float sigma)
            {
                // ゼロ除算防止
                sigma = max(sigma, 0.0001);

                // 簡易ガウス関数
                return exp(-(x * x) / (2 * sigma * sigma));
            }

            half4 Frag(Varyings IN) : SV_Target
            {
                // 出力カラー初期化
                half4 output = half4(0, 0, 0, 0);

                // 重みの累計値
                float totalWeight = 0;

                // カーネル範囲（3σ）
                float kernelWidth = 3.0 * _Sigma;

                // テクセルサイズからマージンを取得（回り込み防止）
                float2 margin = _BlitTexture_TexelSize.xy * 0.5;

                // 二重ループで周囲ピクセルをサンプリング
                for (float y = -kernelWidth / 2.0; y <= kernelWidth / 2.0; y += _Stepwidth)
                {
                    for (float x = -kernelWidth / 2.0; x <= kernelWidth / 2.0; x += _Stepwidth)
                    {
                        // 描画座標
                        float2 drawUV = IN.texcoord;

                        // サンプリング座標
                        float2 pickUV = IN.texcoord + float2(x, y);

                        // UVの回り込み防止
                        pickUV = clamp(pickUV, margin, 1.0 - margin);

                        // 中心からの距離を計算
                        float d = distance(drawUV, pickUV);

                        // ガウス関数から重み算出
                        float weight = Gaussian(d, _Sigma);

                        // テクスチャサンプリング
                        half4 color = SAMPLE_TEXTURE2D(_BlitTexture, sampler_LinearClamp, pickUV);

                        // 重み付きで加算
                        output += color * weight;

                        // 重みを累積
                        totalWeight += weight;
                    }
                }

                // 重みの合計で正規化（ゼロ除算防止）
                output /= max(totalWeight, 0.0001);

                // アルファ値固定
                output.a = 1;

                return output;
            }
            ENDHLSL
        }
    }
}
