import SwiftUI
import Observation

@Observable
final class AppState {
    /// When set, the full-screen collect celebration plays for this pin.
    var celebrationPin: Pin?
}
