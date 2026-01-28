Shader "PostEffect/14_ToneMapping"
{
    Properties
    {
        // 0: Linear（トーンマップ無し） / 1: Reinhard
        _Mode("ToneMappingMode", Range(0, 1)) = 1
    }

    SubShader
    {
        // URP用であると記述
        Tags { "RenderPipeline" = "UniversalPipeline" }

        Pass
        {
            // ポストエフェクトでは不要な機能を切る
            ZWrite Off
            ZTest Always
            Blend Off
            Cull Off

            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma editor_sync_compilation

            // URP用のシェーダの機能群
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            // ポストエフェクト用の機能群
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"

            // PropertiesをCBUFFERで扱う
            CBUFFER_START(UnityPerMaterial)
                float _Mode;
            CBUFFER_END

            // 色から輝度を算出
            half GetLuminance(half3 color)
            {
                return dot(color, half3(0.2126, 0.7152, 0.0722));
            }

            // トーンマッピング無し
            half Linear(half luminance)
            {
                return luminance;
            }

            // Reinhardトーンマップ（輝度圧縮）
            half Reinhard(half luminance)
            {
                return luminance / (1.0h + luminance);
            }

            // ピクセルシェーダ
            half4 Frag(Varyings input) : SV_Target
            {
                // テクスチャの読み込み
                half4 src = SAMPLE_TEXTURE2D(_BlitTexture, sampler_LinearRepeat, input.texcoord);

                // 輝度情報を算出
                half lIn = GetLuminance(src.rgb);

                // 輝度からトーンマッピング後の輝度を算出
                half lOut = lIn;
                if (_Mode < 0.5)
                {
                    lOut = Linear(lIn);
                }
                else
                {
                    lOut = Reinhard(lIn);
                }

                // トーンマッピング値を色に乗算（ゼロ除算対策）
                half4 outColor = src * (lOut / max(lIn, 0.001h));

                // アルファ値は1固定
                outColor.a = 1;
                return outColor;
            }

            ENDHLSL
        }
    }
}
