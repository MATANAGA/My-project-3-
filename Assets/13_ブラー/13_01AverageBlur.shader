Shader "Custom/13_01AverageBlur"
{
    Properties
    {
        // 每一步采样的UV间隔（模糊密度）
        _Stepwidth("模糊密度", Range(0, 0.1)) = 0.01

        // 采样核一边的数量（模糊强度）
        _StepNums("模糊强度", Range(0, 5)) = 3
    }

    SubShader
    {
        // 声明使用URP
        Tags { "RenderPipeline" = "UniversalPipeline" }

        Pass
        {
            HLSLPROGRAM
            #pragma vertex Vert
            #pragma fragment Frag
            #pragma editor_sync_compilation

            // URP 核心
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

            // Blit 后处理支持
            #include "Packages/com.unity.render-pipelines.core/Runtime/Utilities/Blit.hlsl"

            // Properties → GPU 常量缓冲区
            CBUFFER_START(UnityPerMaterial)
                float _Stepwidth;
                float _StepNums;
            CBUFFER_END

            half4 Frag(Varyings IN) : SV_Target
            {
                // 输出颜色
                half4 output = half4(0, 0, 0, 0);

                // 采样计数
                float loopCount = 0;

                // 取整数
                float stepNums = floor(_StepNums);

                // 防止UV越界
                float2 margin = _BlitTexture_TexelSize.xy * 0.5;

                // 二重循环采样
                for (float y = -stepNums / 2.0; y <= stepNums / 2.0; y += 1.0)
                {
                    for (float x = -stepNums / 2.0; x <= stepNums / 2.0; x += 1.0)
                    {
                        // 偏移采样坐标
                        float2 pickUV = IN.texcoord + float2(x, y) * _Stepwidth;

                        // 防止屏幕边缘回绕
                        pickUV = clamp(pickUV, margin, 1.0 - margin);

                        // 采样颜色
                        output += SAMPLE_TEXTURE2D(_BlitTexture, sampler_LinearClamp, pickUV);

                        loopCount += 1.0;
                    }
                }

                // 求平均
                output /= max(loopCount, 0.0001);

                // Alpha 固定
                output.a = 1;

                return output;
            }
            ENDHLSL
        }
    }
}
