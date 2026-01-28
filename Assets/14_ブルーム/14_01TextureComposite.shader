Shader "Custom/14_01TextureComposite"
{
    Properties
    {
        // 合成用テクスチャ
        _OtherTexture("OtherTexture", 2D) = "black" {}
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

            // 合成用テクスチャの定義
            TEXTURE2D(_OtherTexture);
            // サンプラーの定義
            SAMPLER(sampler_OtherTexture);

            half4 Frag(Varyings IN) : SV_Target
            {
                // 1つ目：_BlitTexture（元画像）
                half4 blitColor = SAMPLE_TEXTURE2D(
                    _BlitTexture, sampler_LinearClamp, IN.texcoord
                );

                // 2つ目：_OtherTexture（Bloom用）
                half4 otherColor = SAMPLE_TEXTURE2D(
                    _OtherTexture, sampler_OtherTexture, IN.texcoord
                );

                // 加算合成（0～1に丸める）
                half4 output = saturate(blitColor + otherColor);
                output.a = 1;
                return output;
            }
            ENDHLSL
        }
    }
}
