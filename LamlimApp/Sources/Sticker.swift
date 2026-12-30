import SwiftUI
import CoreImage
import CoreImage.CIFilterBuiltins

/// Turns every item into a "sticker": the picture with a thick white edge and a soft shadow, rendered once
/// and cached, so a pile of a hundred things stays smooth and looks like one illustrated set.
@MainActor
enum Sticker {
    private static var cache: [String: UIImage] = [:]
    private static let ci = CIContext()
    static let pixel: CGFloat = 200          // rendered size (points at @2x → 100 pt crisp)

    static func image(_ kind: ItemKind) -> UIImage {
        if let i = cache[kind.id] { return i }
        let img = render(kind) ?? UIImage()
        cache[kind.id] = img
        return img
    }

    static func preload(_ ids: [String]) { ids.forEach { _ = image(Catalog.kind($0)) } }

    private static func render(_ kind: ItemKind) -> UIImage? {
        let pad: CGFloat = 16
        let art = ItemArt(kind: kind).frame(width: 100, height: 100).padding(pad)
        let r = ImageRenderer(content: art)
        r.scale = 2
        guard let cg = r.cgImage else { return nil }
        let input = CIImage(cgImage: cg)
        // white edge: grow the shape, then paint it white
        let grown = input.applyingFilter("CIMorphologyMaximum", parameters: [kCIInputRadiusKey: 9])
        let white = grown.applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: 0, y: 0, z: 0, w: 0), "inputGVector": CIVector(x: 0, y: 0, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: 0, w: 0), "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1),
            "inputBiasVector": CIVector(x: 1, y: 1, z: 1, w: 0)])
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: 0.8])
            .cropped(to: input.extent)
        // a soft drop shadow under the sticker
        let shadow = grown.applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: 0, y: 0, z: 0, w: 0), "inputGVector": CIVector(x: 0, y: 0, z: 0, w: 0),
            "inputBVector": CIVector(x: 0, y: 0, z: 0, w: 0), "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 0.28),
            "inputBiasVector": CIVector(x: 0.12, y: 0.08, z: 0.2, w: 0)])
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: 5])
            .transformed(by: CGAffineTransform(translationX: 0, y: -7))
            .cropped(to: input.extent)
        let out = input.composited(over: white.composited(over: shadow))
        guard let result = ci.createCGImage(out, from: input.extent) else { return nil }
        return UIImage(cgImage: result, scale: 2, orientation: .up)
    }
}

/// An item as it appears in the game.
struct StickerView: View {
    let id: String
    var body: some View {
        Image(uiImage: Sticker.image(Catalog.kind(id))).resizable().interpolation(.high).scaledToFit()
    }
}
