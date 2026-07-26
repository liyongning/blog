import Combine
import Foundation
import ImageIO
import UIKit

enum JankScenario: String, CaseIterable, Identifiable {
    case mainThreadWork = "主线程计算"
    case imageDecode = "图片生成与解码"
    case excessiveLayout = "一次创建过多视图"

    var id: Self { self }

    var observation: String {
        switch self {
        case .mainThreadWork:
            "用 Time Profiler 观察主线程中的素数计算。"
        case .imageDecode:
            "观察 JPEG 生成、解码和像素展开占用的 CPU 时间。"
        case .excessiveLayout:
            "比较 VStack 与 LazyVStack 首次创建的 View 数量。"
        }
    }
}

@MainActor
final class JankController: ObservableObject {
    @Published var selectedScenario: JankScenario = .mainThreadWork
    @Published private(set) var status = "选择场景后运行"
    @Published private(set) var measuredDuration: TimeInterval?
    @Published private(set) var layoutItemCount = 100
    @Published private(set) var usesLazyLayout = true
    @Published private(set) var decodedImage: UIImage?

    func runProblem() async {
        status = "运行问题版…"
        measuredDuration = nil
        await Task.yield()
        let start = ProcessInfo.processInfo.systemUptime

        switch selectedScenario {
        case .mainThreadWork:
            let count = Self.countPrimes(upTo: 180_000)
            status = "主线程计算出 \(count) 个素数"
        case .imageDecode:
            let data = Self.makeLargeJPEG()
            decodedImage = Self.decodeImage(data)
            status = "在主线程生成并解码 \(data.count / 1_024) KB JPEG"
        case .excessiveLayout:
            usesLazyLayout = false
            layoutItemCount = 2_000
            status = "使用 VStack 一次创建 2,000 行"
        }

        measuredDuration = ProcessInfo.processInfo.systemUptime - start
    }

    func runFixed() async {
        status = "运行修复版…"
        measuredDuration = nil
        await Task.yield()
        let start = ProcessInfo.processInfo.systemUptime

        switch selectedScenario {
        case .mainThreadWork:
            let count = await Task.detached(priority: .userInitiated) {
                Self.countPrimes(upTo: 180_000)
            }.value
            status = "后台计算出 \(count) 个素数，只在主线程提交结果"
        case .imageDecode:
            let image = await Task.detached(priority: .userInitiated) {
                let data = Self.makeLargeJPEG()
                return Self.decodeImage(data)
            }.value
            decodedImage = image
            status = "在后台生成并解码图片，只在主线程提交 UIImage"
        case .excessiveLayout:
            usesLazyLayout = true
            layoutItemCount = 2_000
            status = "使用 LazyVStack 延迟创建屏幕外行"
        }

        measuredDuration = ProcessInfo.processInfo.systemUptime - start
    }

    nonisolated private static func countPrimes(upTo upperBound: Int) -> Int {
        guard upperBound >= 2 else { return 0 }
        var count = 0

        for candidate in 2...upperBound {
            var isPrime = true
            let limit = Int(Double(candidate).squareRoot())

            if limit >= 2 {
                for divisor in 2...limit where candidate.isMultiple(of: divisor) {
                    isPrime = false
                    break
                }
            }

            if isPrime {
                count += 1
            }
        }
        return count
    }

    nonisolated private static func makeLargeJPEG() -> Data {
        let size = CGSize(width: 3_000, height: 3_000)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1

        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.systemIndigo.setFill()
            context.fill(CGRect(origin: .zero, size: size))

            for index in 0..<400 {
                let value = CGFloat(index) / 400
                UIColor(
                    red: value,
                    green: 0.4,
                    blue: 1 - value,
                    alpha: 0.7
                ).setFill()
                context.fill(
                    CGRect(
                        x: CGFloat((index * 47) % 2_900),
                        y: CGFloat((index * 83) % 2_900),
                        width: 100,
                        height: 100
                    )
                )
            }
        }

        return image.jpegData(compressionQuality: 0.82) ?? Data()
    }

    nonisolated private static func decodeImage(_ data: Data) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let encodedImage = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let colorSpace = encodedImage.colorSpace,
              let context = CGContext(
                  data: nil,
                  width: encodedImage.width,
                  height: encodedImage.height,
                  bitsPerComponent: 8,
                  bytesPerRow: encodedImage.width * 4,
                  space: colorSpace,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              )
        else {
            return nil
        }

        context.draw(
            encodedImage,
            in: CGRect(
                x: 0,
                y: 0,
                width: encodedImage.width,
                height: encodedImage.height
            )
        )
        guard let decodedImage = context.makeImage() else { return nil }
        return UIImage(cgImage: decodedImage)
    }
}

