// The screen is made smaller and turned into brightness and colours (I420, BT.601 for video, as
// WebRTC does it on the processor).

cbuffer Where : register(b0) {
    // A place in the source from a place in the picture: `x' = dot(x_row, float3(x, y, 1))`.
    float4 x_row;
    float4 y_row;
    // A half of a step between points of the picture, in the source.
    float4 half_step;
};

Texture2D source : register(t0);
SamplerState smooth_sampler : register(s0);

struct Point {
    float4 at : SV_Position;
    float2 uv : TEXCOORD0;
};

// One triangle over the whole target.
Point over_all(uint id : SV_VertexID) {
    Point p;
    p.uv = float2((id << 1) & 2, id & 2);
    p.at = float4(p.uv * float2(2, -2) + float2(-1, 1), 0, 1);
    return p;
}

// A rectangle: `x_row.xy` is its corner in the target, `y_row.xy` its size, both in clip space.
Point over_part(uint id : SV_VertexID) {
    Point p;
    p.uv = float2(id & 1, id >> 1);
    p.at = float4(x_row.xy + p.uv * y_row.xy, 0, 1);
    return p;
}

// Four smooth samples: every point of a source up to four times larger takes part.
float4 smaller(Point p) : SV_Target {
    float3 at = float3(p.uv, 1);
    float2 uv = float2(dot(x_row.xyz, at), dot(y_row.xyz, at));
    float2 d = half_step.xy * 0.5;
    float3 sum = source.Sample(smooth_sampler, uv + float2(-d.x, -d.y)).rgb
        + source.Sample(smooth_sampler, uv + float2(d.x, -d.y)).rgb
        + source.Sample(smooth_sampler, uv + float2(-d.x, d.y)).rgb
        + source.Sample(smooth_sampler, uv + float2(d.x, d.y)).rgb;
    return float4(sum / 4, 1);
}

float4 as_is(Point p) : SV_Target {
    return source.Sample(smooth_sampler, p.uv);
}

float light(Point p) : SV_Target {
    return dot(source.Sample(smooth_sampler, p.uv).rgb, float3(0.257, 0.504, 0.098)) + 16.0 / 255;
}

float blue(Point p) : SV_Target {
    return dot(source.Sample(smooth_sampler, p.uv).rgb, float3(-0.148, -0.291, 0.439)) + 128.0 / 255;
}

float red(Point p) : SV_Target {
    return dot(source.Sample(smooth_sampler, p.uv).rgb, float3(0.439, -0.368, -0.071)) + 128.0 / 255;
}
