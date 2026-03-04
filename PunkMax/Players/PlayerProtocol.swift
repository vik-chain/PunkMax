import UIKit

protocol PlayerProtocol: AnyObject {
    var id: PlayerID { get }
    var state: PlayerState { get set }
    var inputSource: InputProtocol { get }
    var color: UIColor { get }
    var isHuman: Bool { get }
}
