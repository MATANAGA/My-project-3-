Shader "Custom/13_02GaussianBlur"
{
    Properties
    {
        // 采样间隔
        _Stepwidth("模糊密度", Range(0.001, 0.02)) = 0.005

        // 高斯σ值（模糊强度）
        _Sigma("模糊强度", Range(0, 0.01)) = 0.01
    }

    SubShader
    {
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

            // 高斯函数
            float Gaussian(float x, float sigma)
            {
                sigma = max(sigma, 0.0001);
                return exp(-(x * x) / (2 * sigma * sigma));
            }

            half4 Frag(Varyings IN) : SV_Target
            {
                half4 output = half4(0, 0, 0, 0);

                float totalWeight = 0;

                // 3σ范围
                float kernelWidth = 3.0 * _Sigma;

                float2 margin = _BlitTexture_TexelSize.xy * 0.5;

                for (float y = -kernelWidth / 2.0; y <= kernelWidth / 2.0; y += _Stepwidth)
                {
                    for (float x = -kernelWidth / 2.0; x <= kernelWidth / 2.0; x += _Stepwidth)
                    {
                        float2 drawUV = IN.texcoord;
                        float2 pickUV = IN.texcoord + float2(x, y);

                        pickUV = clamp(pickUV, margin, 1.0 - margin);

                        // 距离
                        float d = distance(drawUV, pickUV);

                        // 权重
                        float weight = Gaussian(d, _Sigma);

                        // 采样
                        half4 color = SAMPLE_TEXTURE2D(_BlitTexture, sampler_LinearClamp, pickUV);

                        output += color * weight;
                        totalWeight += weight;
                    }
                }

                // 归一化
                output /= max(totalWeight, 0.0001);

                output.a = 1;

                return output;
            }
            ENDHLSL
        }
    }
}
