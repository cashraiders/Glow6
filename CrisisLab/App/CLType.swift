import SwiftUI

enum CLType {
    static func display(_ size: CGFloat) -> Font {
        .custom("BarlowSemiCondensed-Bold", size: size, relativeTo: .title)
    }

    static func body(_ size: CGFloat) -> Font {
        .custom("Barlow-Regular", size: size, relativeTo: .body)
    }

    static func strong(_ size: CGFloat) -> Font {
        .custom("Barlow-SemiBold", size: size, relativeTo: .headline)
    }

    static func mono(_ size: CGFloat) -> Font {
        .custom("IBMPlexMono-Medium", size: size, relativeTo: .caption)
    }
}
