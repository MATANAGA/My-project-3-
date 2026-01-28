Shader "Custom/14_00BloomBlur"
{
    Properties
    {
        // サンプリング間隔（ブラ―密度）
        _Stepwidth("ブラ―密度", Range(0.001, 0.02)) = 0.005
        // ガウス関数のシグマ（ブラ―強度）
        _Sigma("ブラ―強度", Range(0, 0.01)) = 0.006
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
            #pragma editor_sync_compilation

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float _Stepwidth;
                float _Sigma;
            CBUFFER_END

            // ガウス関数（ゼロ除算防止込み）
            float Gaussian(float x, float sigma)
            {
                sigma = max(sigma, 0.0001);
                return exp(-(x * x) / (2.0 * sigma * sigma));
            }

            half4 Frag(Varyings IN) : SV_Target
            {
                half4 output = half4(0, 0, 0, 0);
                float totalWeight = 0.0;

                // 3σ範囲
                float kernelWidth = 3.0 * _Sigma;

                // 回り込み防止マージン
                float2 margin = _BlitTexture_TexelSize.xy * 0.5;

                // 範囲で二重ループ
                for (float y = -kernelWidth / 2.0; y <= kernelWidth / 2.0; y += _Stepwidth)
                {
                    for (float x = -kernelWidth / 2.0; x <= kernelWidth / 2.0; x += _Stepwidth)
                    {
                        float2 drawUV = IN.texcoord;
                        float2 pickUV = IN.texcoord + float2(x, y);

                        pickUV = clamp(pickUV, margin, 1.0 - margin);

                        float d = distance(drawUV, pickUV);
                        float w = Gaussian(d, _Sigma);

                        half4 c = SAMPLE_TEXTURE2D(_BlitTexture, sampler_LinearClamp, pickUV);

                        output += c * w;
                        totalWeight += w;
                    }
                }

                output /= max(totalWeight, 0.0001);
                output.a = 1.0;
                return output;
            }
            ENDHLSL
        }
    }
}
