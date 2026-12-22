//
// © 2026-present https://github.com/cengiz-pz
//

//
// Wraps MediaPipe Tasks Vision's HandLandmarker.  Reports 21 landmarks per
// hand (normalised and world coordinates) plus handedness - the same output
// as the Android plugin, which uses the same MediaPipe model.
//

import Foundation
import MediaPipeTasksVision
import UIKit

// Private type aliases to prevent collision with this module's own names.
private typealias MPHandLandmarker        = MediaPipeTasksVision.HandLandmarker
private typealias MPHandLandmarkerOptions = MediaPipeTasksVision.HandLandmarkerOptions
private typealias MPHandLandmarkerResult  = MediaPipeTasksVision.HandLandmarkerResult

// ---------------------------------------------------------------------------
// HandDetecting
//
// Abstracts HandLandmarkerService so VisionSwiftBridge can be unit-tested
// without a real MediaPipe model (see MockHandLandmarker in the test target).
// ---------------------------------------------------------------------------
protocol HandDetecting {
	/// Synchronously detect hands in `image`.  Called on the bridge's hand
	/// processing queue only.
	func detect(image uiImage: UIImage) -> Result<[HandLandmarkerService.DetectedHand], ScanError>
}

// ---------------------------------------------------------------------------
// HandLandmarkerService
// ---------------------------------------------------------------------------
final class HandLandmarkerService: HandDetecting {

	// -----------------------------------------------------------------------
	// Public result type
	// -----------------------------------------------------------------------

	typealias Landmark = (x: Float, y: Float, z: Float)

	/// One detected hand, decoupled from the MediaPipe SDK types.
	struct DetectedHand {
		/// 21 landmarks; x/y normalised to [0, 1], z relative depth.
		let landmarks: [Landmark]
		/// 21 landmarks in metres, origin at the hand's geometric centre.
		let worldLandmarks: [Landmark]
		/// "Left" or "Right" (empty when MediaPipe reports no category).
		let handedness: String
		/// Confidence of `handedness`, in [0, 1].
		let handednessScore: Float
	}

	// -----------------------------------------------------------------------
	// Errors
	// -----------------------------------------------------------------------

	enum ServiceError: Error {
		case modelNotFound
		case initFailed(Error)
	}

	// -----------------------------------------------------------------------
	// Constants - mirror DEFAULT_MAX_HANDS / ABSOLUTE_MAX_HANDS in Vision.gd
	// and VisionPlugin.java.
	// -----------------------------------------------------------------------

	static let defaultMaxHands = 2
	static let absoluteMaxHands = 10

	/// The bundled MediaPipe model asset name (without extension).
	static let modelAssetName = "hand_landmarker"
	static let modelAssetExtension = "task"

	// -----------------------------------------------------------------------
	// Private state
	// -----------------------------------------------------------------------

	private let landmarker: MPHandLandmarker

	// -----------------------------------------------------------------------
	// Initialiser
	//
	// - Parameter numHands: Maximum number of hands to detect per image.
	//   Clamped to 1 … absoluteMaxHands.
	//
	// Throws ServiceError if the model asset is missing or MediaPipe fails to
	// initialise.
	// -----------------------------------------------------------------------
	init(numHands: Int = HandLandmarkerService.defaultMaxHands) throws {
		guard let modelURL = Bundle.main.url(
				forResource: Self.modelAssetName,
				withExtension: Self.modelAssetExtension) else {
			throw ServiceError.modelNotFound
		}

		let options = MPHandLandmarkerOptions()
		options.baseOptions.modelAssetPath = modelURL.path
		options.runningMode = .image
		options.numHands    = Self.clamp(numHands)

		do {
			landmarker = try MPHandLandmarker(options: options)
		} catch {
			throw ServiceError.initFailed(error)
		}
	}

	/// Clamps a requested hand limit to 1 … absoluteMaxHands.
	static func clamp(_ numHands: Int) -> Int {
		max(1, min(numHands, absoluteMaxHands))
	}

	// -----------------------------------------------------------------------
	// detect(image:)
	//
	// Runs hand landmark detection synchronously on the calling thread.
	// Returns one DetectedHand per hand found (may be empty).
	// -----------------------------------------------------------------------
	func detect(image uiImage: UIImage) -> Result<[DetectedHand], ScanError> {
		let mpImage: MPImage
		do {
			mpImage = try MPImage(uiImage: uiImage)
		} catch {
			return .failure(ScanError(code: .invalidImage,
									description: "MPImage construction failed: \(error.localizedDescription)"))
		}

		let result: MPHandLandmarkerResult
		do {
			result = try landmarker.detect(image: mpImage)
		} catch {
			return .failure(ScanError(code: .scannerFailure,
									description: "MediaPipe detection failed: \(error.localizedDescription)"))
		}

		let hands: [DetectedHand] = result.landmarks.enumerated().map { index, landmarkList in
			let world = index < result.worldLandmarks.count ? result.worldLandmarks[index] : []
			// The first category is the most likely one.
			let category = index < result.handedness.count ? result.handedness[index].first : nil
			return DetectedHand(
				landmarks: landmarkList.map { (x: $0.x, y: $0.y, z: $0.z) },
				worldLandmarks: world.map { (x: $0.x, y: $0.y, z: $0.z) },
				handedness: category?.categoryName ?? "",
				handednessScore: category?.score ?? 0)
		}

		return .success(hands)
	}
}
