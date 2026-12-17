import Foundation

enum DraftSurfacePhase: Equatable {
    case nativeLab
    case remoteBrowse(URL)
    case bootHold
}
