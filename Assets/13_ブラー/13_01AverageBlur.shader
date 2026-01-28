Shader "Custom/13_01AverageBlur"
{
    Properties
    {
        // 1カーネルあたりのサンプリング間隔（ブラ―密度）
        _Stepwidth("ブラ―密度", Range(0, 0.1)) = 0.01

        // カーネル1辺の要素数（ブラ―強度）
        _StepNums("ブラ―強度", Range(0, 5)) = 3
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
                float _StepNums;
            CBUFFER_END

            half4 Frag(Varyings IN) : SV_Target
            {
                // 出力カラー初期化
                half4 output = half4(0, 0, 0, 0);

                // サンプリング回数カウンタ
                float loopCount = 0;

                // ステップ数を整数化
                float stepNums = floor(_StepNums);

                // テクセルサイズからマージン取得（回り込み防止）
                float2 margin = _BlitTexture_TexelSize.xy * 0.5;

                // 二重ループで周囲ピクセルをサンプリング
                for (float y = -stepNums / 2.0; y <= stepNums / 2.0; y += 1.0)
                {
                    for (float x = -stepNums / 2.0; x <= stepNums / 2.0; x += 1.0)
                    {
                        // サンプリング座標を生成
                        float2 pickUV = IN.texcoord + float2(x, y) * _Stepwidth;

                        // UV回り込み防止
                        pickUV = clamp(pickUV, margin, 1.0 - margin);

                        // テクスチャから色を取得して加算
                        output += SAMPLE_TEXTURE2D(_BlitTexture, sampler_LinearClamp, pickUV);

                        // カウンタ加算
                        loopCount += 1.0;
                    }
                }

                // サンプリング回数で平均化
                output /= max(loopCount, 0.0001);

                // アルファ値固定
                output.a = 1;

                return output;
            }
            ENDHLSL
        }
    }
}
