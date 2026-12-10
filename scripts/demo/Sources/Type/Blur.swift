import CoreImage
import QuartzCore

extension CALayer {
    func setBlur(_ radius: Double) {
        guard radius > 0.02 else {
            if filters != nil { filters = nil }
            return
        }
        if filters == nil, let filter = CIFilter(name: "CIGaussianBlur") {
            filter.name = "blur"
            filter.setDefaults()
            filters = [filter]
        }
        setValue(radius, forKeyPath: "filters.blur.inputRadius")
    }
}
