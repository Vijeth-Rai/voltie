import AVFoundation

final class MovieWriter {
    private let writer: AVAssetWriter
    private let video: AVAssetWriterInput
    private let adaptor: AVAssetWriterInputPixelBufferAdaptor
    private let audioInput: AVAssetWriterInput
    private let audio: StereoBuffer
    private var audioCursor = 0
    private let chunk = 4096

    init(url: URL, audio: StereoBuffer) throws {
        try? FileManager.default.removeItem(at: url)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        writer.shouldOptimizeForNetworkUse = true
        video = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: Int(Stage.frame.width),
            AVVideoHeightKey: Int(Stage.frame.height),
            AVVideoColorPropertiesKey: [
                AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
                AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
                AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2,
            ],
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: 28_000_000,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                AVVideoH264EntropyModeKey: AVVideoH264EntropyModeCABAC,
                AVVideoExpectedSourceFrameRateKey: Stage.fps,
                AVVideoMaxKeyFrameIntervalKey: Stage.fps,
                AVVideoAllowFrameReorderingKey: true,
            ],
        ])
        video.expectsMediaDataInRealTime = false
        adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: video, sourcePixelBufferAttributes: nil)
        var layout = AudioChannelLayout()
        layout.mChannelLayoutTag = kAudioChannelLayoutTag_Stereo
        audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: StereoBuffer.rate,
            AVNumberOfChannelsKey: 2,
            AVEncoderBitRateKey: 256_000,
            AVChannelLayoutKey: Data(bytes: &layout, count: MemoryLayout<AudioChannelLayout>.size),
        ])
        audioInput.expectsMediaDataInRealTime = false
        self.audio = audio
        writer.add(video)
        writer.add(audioInput)
        guard writer.startWriting() else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
        writer.startSession(atSourceTime: .zero)
    }

    func append(_ buffer: CVPixelBuffer, frame: Int) {
        let time = Double(frame) / Double(Stage.fps)
        while !video.isReadyForMoreMediaData && writer.status == .writing {
            if !feedAudio(until: .infinity) { usleep(500) }
        }
        adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: CMTimeScale(Stage.fps)))
        feedAudio(until: time + 0.5)
    }

    func finish() throws {
        video.markAsFinished()
        while audioCursor < audio.count && writer.status == .writing {
            if !feedAudio(until: .infinity) { usleep(500) }
        }
        let done = DispatchSemaphore(value: 0)
        writer.finishWriting { done.signal() }
        done.wait()
        if writer.status != .completed {
            throw writer.error ?? CocoaError(.fileWriteUnknown)
        }
    }

    @discardableResult
    private func feedAudio(until time: Double) -> Bool {
        let limit = min(audio.count, time.isFinite ? Int(time * StereoBuffer.rate) : audio.count)
        var appended = false
        while audioCursor < limit && audioInput.isReadyForMoreMediaData {
            let count = min(chunk, audio.count - audioCursor)
            audioInput.append(sampleBuffer(from: audioCursor, count: count))
            audioCursor += count
            appended = true
            if audioCursor == audio.count {
                audioInput.markAsFinished()
            }
        }
        return appended
    }

    private func sampleBuffer(from start: Int, count: Int) -> CMSampleBuffer {
        var interleaved = [Float](repeating: 0, count: count * 2)
        for index in 0..<count {
            interleaved[index * 2] = audio.left[start + index]
            interleaved[index * 2 + 1] = audio.right[start + index]
        }
        var description = AudioStreamBasicDescription(
            mSampleRate: StereoBuffer.rate,
            mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked,
            mBytesPerPacket: 8,
            mFramesPerPacket: 1,
            mBytesPerFrame: 8,
            mChannelsPerFrame: 2,
            mBitsPerChannel: 32,
            mReserved: 0
        )
        var format: CMAudioFormatDescription?
        CMAudioFormatDescriptionCreate(allocator: nil, asbd: &description, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &format)
        let bytes = count * 8
        var block: CMBlockBuffer?
        CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: bytes, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: bytes, flags: 0, blockBufferOut: &block)
        interleaved.withUnsafeBytes { raw in
            _ = CMBlockBufferReplaceDataBytes(with: raw.baseAddress!, blockBuffer: block!, offsetIntoDestination: 0, dataLength: bytes)
        }
        var sample: CMSampleBuffer?
        CMAudioSampleBufferCreateReadyWithPacketDescriptions(
            allocator: nil,
            dataBuffer: block!,
            formatDescription: format!,
            sampleCount: count,
            presentationTimeStamp: CMTime(value: CMTimeValue(start), timescale: CMTimeScale(StereoBuffer.rate)),
            packetDescriptions: nil,
            sampleBufferOut: &sample
        )
        return sample!
    }
}
