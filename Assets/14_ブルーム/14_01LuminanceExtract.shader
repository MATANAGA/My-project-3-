Shader "Custom/14_01LuminanceExtract"
{
    Properties
    {
        // 輝度の閾値最小値（この値未満は切り捨て）
        _ThresholdMin("ThresholdMin", Range(0, 2)) = 1

        // 輝度の閾値最大値（この値以上は1に近づく）
        _ThresholdMax("ThresholdMax", Range(0, 2)) = 1.5
    }

    SubShader
    {
        // URPの使用を宣言
        Tags { "RenderPipeline" = "UniversalPipeline" }

        Pass
        {
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            // 同期コンパイルの強制
            #pragma editor_sync_compilation

            // URPコアファイル
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // ポストエフェクトに必要なファイル
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"

            // Propertiesで操作する変数はCBUFFERを使う
            CBUFFER_START(UnityPerMaterial)
                float _ThresholdMin;
                float _ThresholdMax;
            CBUFFER_END

            half4 Frag(Varyings IN) : SV_Target
            {
                // 元の色を取得
                half4 color = SAMPLE_TEXTURE2D(
                    _BlitTexture, sampler_LinearRepeat, IN.texcoord
                );

                // 輝度計算（グレースケール化した値を輝度とする）
                half luminance =
                    color.r * 0.2126 +
                    color.g * 0.7152 +
                    color.b * 0.0722;

                // 閾値を超えた輝度値を0～1に変換（暗部は0、明部は1に寄せる）
                luminance = smoothstep(_ThresholdMin, _ThresholdMax, luminance);

                // 輝度値で色を乗算（暗い部分は切り捨て）
                half4 output = color * luminance;
                output.a = 1;
                return output;
            }
            ENDHLSL
        }
    }
}
