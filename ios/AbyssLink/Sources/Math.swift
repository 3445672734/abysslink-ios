import CoreGraphics
import Foundation

/// `cos` / `sin` 同时存在 CoreGraphics(CGFloat) 与 Darwin(Double) 两个重载，
/// 而 CGFloat 与 Double 在现代 Swift 里可隐式互转，编译器无法选出唯一候选。
/// 这里统一走 CoreGraphics 的 CGFloat 版本，再转回 Double，彻底消除歧义。
@inline(__always) func dcos(_ value: Double) -> Double {
    Double(CoreGraphics.cos(CGFloat(value)))
}

@inline(__always) func dsin(_ value: Double) -> Double {
    Double(CoreGraphics.sin(CGFloat(value)))
}
