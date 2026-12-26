import AVFoundation
import UIKit

/// Whether Hanzi may use the camera, and what to do when it may not.
///
/// The camera is asked for only when the reader takes a photo, never when
/// the app starts. The system prompt says why the camera is wanted; when it
/// has been refused, the app says what to do about it.
enum CameraAuthorization {
    /// What the app may do with the camera.
    enum Answer {
        /// The camera may be used.
        case authorized
        /// The camera was refused, or may not be used.
        case denied
        /// This device has no camera to use.
        case unavailable
    }

    /// Asks for the camera, when it has not been asked for before, and says
    /// whether it may be used.
    @MainActor
    static func request() async -> Answer {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else { return .unavailable }

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            return .authorized
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            return granted ? .authorized : .denied
        case .denied, .restricted:
            return .denied
        @unknown default:
            return .denied
        }
    }

    /// Opens the settings of the app, where the camera can be turned on.
    static func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
