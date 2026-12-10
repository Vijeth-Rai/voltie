import AppKit
import CoreVideo
import Metal
import QuartzCore

final class FrameRenderer {
    private let queue: MTLCommandQueue
    private let renderer: CARenderer
    private let target: MTLTexture
    private let downsampler: Downsampler
    private let pool: CVPixelBufferPool

    init(canvas: CALayer) throws {
        let device = MTLCreateSystemDefaultDevice()!
        queue = device.makeCommandQueue()!
        let size = Stage.pixelSize
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba16Float, width: Int(size.width), height: Int(size.height), mipmapped: false)
        descriptor.usage = [.renderTarget, .shaderRead]
        descriptor.storageMode = .private
        target = device.makeTexture(descriptor: descriptor)!
        renderer = CARenderer(mtlTexture: target, options: [
            kCARendererColorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
            kCARendererMetalCommandQueue: queue,
        ])
        renderer.layer = canvas
        renderer.bounds = canvas.bounds
        downsampler = try Downsampler(device: device)
        pool = Self.makePool()
    }

    func render(frame: Int, time: Double) -> CVPixelBuffer {
        var buffer: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
        renderer.beginFrame(atTime: time, timeStamp: nil)
        renderer.addUpdate(renderer.bounds)
        renderer.render()
        renderer.endFrame()
        let commands = queue.makeCommandBuffer()!
        let texture = downsampler.encode(target, into: buffer!, frame: frame, commandBuffer: commands)
        commands.commit()
        commands.waitUntilCompleted()
        withExtendedLifetime(texture) {}
        return buffer!
    }

    private static func makePool() -> CVPixelBufferPool {
        let attributes: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: Int(Stage.frame.width),
            kCVPixelBufferHeightKey as String: Int(Stage.frame.height),
            kCVPixelBufferMetalCompatibilityKey as String: true,
            kCVPixelBufferIOSurfacePropertiesKey as String: [String: Any](),
        ]
        var pool: CVPixelBufferPool?
        CVPixelBufferPoolCreate(nil, [kCVPixelBufferPoolMinimumBufferCountKey: 4] as CFDictionary, attributes as CFDictionary, &pool)
        return pool!
    }
}

enum PNG {
    static func write(_ buffer: CVPixelBuffer, to url: URL) throws {
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        let context = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer),
            width: CVPixelBufferGetWidth(buffer),
            height: CVPixelBufferGetHeight(buffer),
            bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        )!
        try write(context.makeImage()!, to: url)
    }

    static func write(_ image: CGImage, to url: URL) throws {
        let rep = NSBitmapImageRep(cgImage: image)
        try rep.representation(using: .png, properties: [:])!.write(to: url)
    }
}
