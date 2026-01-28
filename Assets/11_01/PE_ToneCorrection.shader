Shader "PostEffect/ToneCorrection"
{
    Properties
    {
        saturation("彩度", Range(0, 1)) = 1
        contrast("コントラスト", Range(0, 2)) = 1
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

            // Properties 对应的变量
            half saturation;
            half contrast;

            half4 Frag(Varyings input) : SV_Target
            {
                // 原始画面
                half4 output = SAMPLE_TEXTURE2D(
                    _BlitTexture,
                    sampler_LinearRepeat,
                    input.texcoord
                );

                // 计算灰度值（亮度）
                half grayscale =
                    0.2126 * output.r +
                    0.7152 * output.g +
                    0.0722 * output.b;

                // 灰度颜色
                half4 monochromeColor =
                    half4(grayscale, grayscale, grayscale, 1);

                // 彩度：在 灰度 和 原色 之间插值
                half4 outputColor =
                    lerp(monochromeColor, output, saturation);

                // 对比度：以 0.5 为中心放大差异
                outputColor =
                    (outputColor - 0.5) * contrast + 0.5;

                return outputColor;
            }
            ENDHLSL
        }
    }
}
