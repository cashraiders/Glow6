import UIKit

extension UIView {
    func firstSuperviewMatching<T: UIView>(_ type: T.Type) -> T? {
        if let view = self as? T {
            return view
        }
        return superview?.firstSuperviewMatching(type)
    }
}
