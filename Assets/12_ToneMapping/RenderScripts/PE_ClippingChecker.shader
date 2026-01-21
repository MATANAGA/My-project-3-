
Shader "PostEffect/ClippingChecker"
{
    Properties
    {
        _Mode ("Mode (0=Linear,1=Division,2=Reinhard,3=ACES)", Float) = 2
        _Divider ("Division Divider", Float) = 8
    }

    SubShader
    {
        Tags { "RenderPipeline" = "UniversalPipeline" }

        Pass
        {
            ZWrite Off
            ZTest Always
            Blend Off
            Cull Off

            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma editor_sync_compilation

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"

            float _Mode;
            float _Divider;

            // 色から輝度を算出
            half GetLuminance(half3 color)
            {
                return dot(color, half3(0.2126, 0.7152, 0.0722));
            }

            // 受け取った色をそのまま返す（トーンマッピング無し）
            half Linear(half luminance)
            {
                return luminance;
            }

            // 全体的に割り算
            half Division(half luminance, half divider)
            {
                return luminance / max(divider, 0.001);
            }

            // ラインハルトトーンマップ
            half Reinhard(half lIn)
            {
                return lIn / (1.0 + lIn);
            }

            // --- ACES Filmic Tonemapping ---
            half3 MulAcesInputMatrix(half3 col)
            {
                half3x3 acesInputMatrix = half3x3(
                    0.59719, 0.35458, 0.04823,
                    0.07600, 0.90834, 0.01566,
                    0.02840, 0.13383, 0.83777
                );
                return mul(acesInputMatrix, col);
            }

            half3 RRTAndODTFit(half3 v)
            {
                half3 a = v * (v + 0.0245786) - 0.000090537;
                half3 b = v * (0.983729 * v + 0.4329510) + 0.238081;
                return a / b;
            }

            half3 MulAcesOutputMatrix(half3 col)
            {
                half3x3 acesOutputMatrix = half3x3(
                    1.60475, -0.53108, -0.07367,
                    -0.10208, 1.10813, -0.00605,
                    -0.00327, -0.07276, 1.07602
                );
                return mul(acesOutputMatrix, col);
            }

            half4 Frag(Varyings input) : SV_Target
            {
                // テクスチャの読み込み
                half4 output = SAMPLE_TEXTURE2D(_BlitTexture, sampler_LinearRepeat, input.texcoord);

                // ---- Mode 切替 ----
                // 0: Linear（何もしない）
                if (_Mode < 0.5)
                {
                    return half4(output.rgb, 1.0);
                }
                // 3: ACES（色そのものに適用）
                else if (_Mode > 2.5)
                {
                    half3 acesIn = MulAcesInputMatrix(output.rgb);
                    half3 fitted = RRTAndODTFit(acesIn);
                    half3 acesOut = MulAcesOutputMatrix(fitted);
                    return half4(acesOut, 1.0);
                }
                // 1 or 2: 輝度ベース（Division / Reinhard）
                else
                {
                    half lIn = GetLuminance(output.rgb);
                    half lOut;

                    if (_Mode < 1.5)
                    {
                        // Division
                        lOut = Division(lIn, (half)_Divider);
                    }
                    else
                    {
                        // Reinhard
                        lOut = Reinhard(lIn);
                    }

                    // トーンマッピング値を色に乗算（ゼロ除算対策）
                    half scale = lOut / max(lIn, 0.001);
                    half3 rgb = output.rgb * scale;

                    return half4(rgb, 1.0);
                }
            }
            ENDHLSL
        }
    }
}