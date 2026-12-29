// Kareleri ve sesi MP4 yapar (H.264 + AAC). Kullanım: birlestir <kare klasörü> <ses.wav> <çıktı.mp4>
import AVFoundation
import ImageIO
let a = CommandLine.arguments, W = 1080, H = 1920, fps: Int32 = 30
let kareler = try FileManager.default.contentsOfDirectory(atPath: a[1]).filter { $0.hasSuffix(".jpg") }.sorted()
let cikti = URL(fileURLWithPath: a[3]); try? FileManager.default.removeItem(at: cikti)
let yazici = try AVAssetWriter(outputURL: cikti, fileType: .mp4); yazici.shouldOptimizeForNetworkUse = true
let v = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
  AVVideoColorPropertiesKey: [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2, AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2, AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
  AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 8_000_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel, AVVideoMaxKeyFrameIntervalKey: 60]])
let ad = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: v, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H])
let s = AVAssetWriterInput(mediaType: .audio, outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 48000, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 192_000])
yazici.add(v); yazici.add(s)
let ses = AVURLAsset(url: URL(fileURLWithPath: a[2])), okuyucu = try AVAssetReader(asset: ses)
let iz = try await ses.loadTracks(withMediaType: .audio)[0]
let so = AVAssetReaderTrackOutput(track: iz, outputSettings: [AVFormatIDKey: kAudioFormatLinearPCM, AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false])
okuyucu.add(so); okuyucu.startReading()
guard yazici.startWriting() else { fatalError("\(yazici.error!)") }
yazici.startSession(atSourceTime: .zero)
let grup = DispatchGroup(); grup.enter(); grup.enter()
var n = 0, vb = false, sb = false
let renk = CGColorSpace(name: CGColorSpace.sRGB)!
v.requestMediaDataWhenReady(on: DispatchQueue(label: "v")) {
  while v.isReadyForMoreMediaData && !vb {
    if n == kareler.count { vb = true; v.markAsFinished(); grup.leave(); return }
    autoreleasepool {
      let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: a[1] + "/" + kareler[n]) as CFURL, nil)!
      let g = CGImageSourceCreateImageAtIndex(src, 0, nil)!
      var pb: CVPixelBuffer?; CVPixelBufferPoolCreatePixelBuffer(nil, ad.pixelBufferPool!, &pb); let p = pb!
      CVPixelBufferLockBaseAddress(p, [])
      let c = CGContext(data: CVPixelBufferGetBaseAddress(p), width: W, height: H, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(p), space: renk, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
      c.draw(g, in: CGRect(x: 0, y: 0, width: W, height: H)); CVPixelBufferUnlockBaseAddress(p, [])
      ad.append(p, withPresentationTime: CMTime(value: CMTimeValue(n), timescale: fps)); n += 1
    }
  }
}
s.requestMediaDataWhenReady(on: DispatchQueue(label: "s")) {
  while s.isReadyForMoreMediaData && !sb {
    if let b = so.copyNextSampleBuffer() { s.append(b) } else { sb = true; s.markAsFinished(); grup.leave(); return }
  }
}
await withCheckedContinuation { (k: CheckedContinuation<Void, Never>) in grup.notify(queue: .global()) { k.resume() } }
await yazici.finishWriting()
print(yazici.status == .completed ? "tamam: \(kareler.count) kare" : "HATA: \(String(describing: yazici.error))")
