#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform Lens {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 drift;
    vec4 lightColor;
} lens;

void main()
{
    vec2 p = qt_TexCoord0 * 2.0 - 1.0;
    vec2 box = abs(p) - vec2(0.48);
    float edge = length(max(box, 0.0)) + min(max(box.x, box.y), 0.0) - 0.49;
    float mask = 1.0 - smoothstep(-0.018, 0.018, edge);
    vec2 warped = p + (0.09 + 0.13 * dot(p, p)) * (p + lens.drift * 0.4);
    float curve = warped.y * 1.4 + warped.x * 0.66 + 0.4 * warped.x * warped.x;
    float band = exp(-9.0 * abs(curve + 0.41));
    float rim = exp(-19.0 * abs(edge + 0.025));
    float fresnel = rim * (0.5 + 0.5 * clamp(-p.y + p.x, -1.0, 1.0));
    vec3 rgb = mix(lens.lightColor.rgb, vec3(0.76, 0.87, 1.0), band * 0.40);
    float alpha = mask * clamp(0.05 + 0.20 * band + 0.48 * fresnel, 0.0, 1.0);
    fragColor = vec4(rgb * alpha, alpha) * lens.qt_Opacity;
}
