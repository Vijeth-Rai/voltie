import CoreVideo
import Metal

final class Downsampler {
    private let pipeline: MTLComputePipelineState
    private let cache: CVMetalTextureCache

    init(device: MTLDevice) throws {
        let library = try device.makeLibrary(source: Self.source, options: nil)
        pipeline = try device.makeComputePipelineState(function: library.makeFunction(name: "downsample")!)
        var cache: CVMetalTextureCache?
        CVMetalTextureCacheCreate(nil, nil, device, nil, &cache)
        self.cache = cache!
    }

    func encode(_ source: MTLTexture, into buffer: CVPixelBuffer, frame: Int, commandBuffer: MTLCommandBuffer) -> CVMetalTexture {
        let width = CVPixelBufferGetWidth(buffer)
        let height = CVPixelBufferGetHeight(buffer)
        var wrapped: CVMetalTexture?
        CVMetalTextureCacheCreateTextureFromImage(nil, cache, buffer, nil, .bgra8Unorm, width, height, 0, &wrapped)
        let target = CVMetalTextureGetTexture(wrapped!)!
        let encoder = commandBuffer.makeComputeCommandEncoder()!
        encoder.setComputePipelineState(pipeline)
        encoder.setTexture(source, index: 0)
        encoder.setTexture(target, index: 1)
        var seed = UInt32(truncatingIfNeeded: frame &* 2654435761)
        encoder.setBytes(&seed, length: MemoryLayout<UInt32>.size, index: 0)
        let group = MTLSize(width: 16, height: 16, depth: 1)
        let grid = MTLSize(width: (width + 15) / 16, height: (height + 15) / 16, depth: 1)
        encoder.dispatchThreadgroups(grid, threadsPerThreadgroup: group)
        encoder.endEncoding()
        return wrapped!
    }

    private static let source = """
    #include <metal_stdlib>
    using namespace metal;

    static float noise(uint2 p, uint seed) {
        uint h = p.x * 374761393u + p.y * 668265263u + seed * 2246822519u;
        h = (h ^ (h >> 13)) * 1274126177u;
        h ^= h >> 16;
        return float(h & 0xFFFFu) / 65535.0;
    }

    kernel void downsample(texture2d<float, access::read> source [[texture(0)]],
                           texture2d<float, access::write> target [[texture(1)]],
                           constant uint &seed [[buffer(0)]],
                           uint2 gid [[thread_position_in_grid]]) {
        uint width = target.get_width();
        uint height = target.get_height();
        if (gid.x >= width || gid.y >= height) { return; }
        uint2 origin = uint2(gid.x * 2, (height - 1 - gid.y) * 2);
        float4 color = source.read(origin) + source.read(origin + uint2(1, 0)) + source.read(origin + uint2(0, 1)) + source.read(origin + uint2(1, 1));
        color *= 0.25;
        float dither = (noise(gid, seed) + noise(gid, seed ^ 0x9E3779B9u) - 1.0) / 255.0;
        target.write(float4(saturate(color.rgb + dither), 1.0), gid);
    }
    """
}
