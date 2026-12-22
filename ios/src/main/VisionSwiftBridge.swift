//
// © 2026-present https://github.com/cengiz-pz
//

//
// Acts as the seam between the ObjC++ VisionPlugin and the pure-Swift
// FaceLandmarkerService.  All public symbols are annotated @objc so that
// the auto-generated "vision_plugin-Swift.h" header exposes them to the
// .mm file.
//
// Thread model
// -----------
//   • scan_face / set_max_faces are called on the Godot main thread.
//   • All MediaPipe work is dispatched to a private serial background queue
//     so the game loop is never blocked.
//   • Delegate callbacks are delivered back on the main thread via
//     DispatchQueue.main.async so that Godot signal emission is safe.
//

import Foundation
import UIKit        // UIImage - needed for image construction

// ---------------------------------------------------------------------------
// VisionSwiftBridgeDelegate
//
// The ObjC callback shim (FaceMeshCallbackHandler in vision_plugin.mm)
// conforms to this protocol so results can travel back to C++ without
// Swift needing to know about Godot or C++ types.
// ---------------------------------------------------------------------------
@objc public protocol VisionSwiftBridgeDelegate: AnyObject {
	/// Called when face-mesh detection succeeds.  The dictionary layout
	/// matches FaceScanResult.buildNSDictionary() - see that class for the
	/// full schema.
	func faceMeshReady(result: NSDictionary)

	/// Called when face-mesh detection fails.  The dictionary contains
	///   { "code": Int, "description": String }
	func faceMeshFailed(error: NSDictionary)

	/// Called when hand landmark detection succeeds.  The dictionary layout
	/// matches HandScanResult.buildNSDictionary().
	func handLandmarksReady(result: NSDictionary)

	/// Called when hand landmark detection fails or finds no hands.  The
	/// dictionary contains { "code": Int, "description": String }
	func handLandmarksFailed(error: NSDictionary)
}

// ---------------------------------------------------------------------------
// VisionSwiftBridge
// ---------------------------------------------------------------------------
@objc(VisionSwiftBridge)
public class VisionSwiftBridge: NSObject {

	// Strong reference - the handler is a local in the C++ constructor so nothing
	// else owns it.  weak would zero this property the moment the constructor
	// returns, silently dropping every callback.  There is no retain cycle:
	// FaceMeshCallbackHandler holds no reference back to VisionSwiftBridge.
	@objc public var delegate: VisionSwiftBridgeDelegate?

	// Error descriptions for features that the export preset left out (the
	// vision/face_mesh and vision/hand_landmarks export options).  Same text as
	// the Android plugin.
	static let faceMeshNotExported =
		"Face mesh detection was not exported: enable the vision/face_mesh export option"
	static let handLandmarksNotExported =
		"Hand landmark detection was not exported: enable the vision/hand_landmarks export option"

	var landmarkerService: (any FaceDetecting)?

	// Maximum number of faces passed to FaceLandmarkerService on (re-)init.
	// Defaults to FaceLandmarkerService.defaultMaxFaces (5).
	// GDScript callers use set_max_faces() in VisionPlugin to change this.
	private var maxFaces: Int = FaceLandmarkerService.defaultMaxFaces

	// Stores the error thrown by FaceLandmarkerService.init() so it can be
	// forwarded in full to GDScript rather than replaced with the generic
	// "Landmarker service not initialised" message.
	private var initializationError: Error?
	private let processingQueue = DispatchQueue(
		label: "org.godotengine.plugin.vision.facemesh",
		qos: .userInitiated)

	// -- Hand landmarker -------------------------------------------------------
	//
	// The hand service is created on the first scanHands() call, so apps that
	// only scan faces never load the hand model.  All hand state below is only
	// read and written on handQueue, which also runs detection.

	/// Creates the hand detector for a given hand limit.  Internal so tests can
	/// inject a mock; set it before the first scanHands() call.
	var handLandmarkerFactory: (Int) throws -> any HandDetecting = { numHands in
		try HandLandmarkerService(numHands: numHands)
	}
	private var handLandmarkerService: (any HandDetecting)?
	private var handServiceMaxHands = 0
	private var maxHands = HandLandmarkerService.defaultMaxHands
	private let handQueue = DispatchQueue(
		label: "org.godotengine.plugin.vision.hands",
		qos: .userInitiated)

	// -----------------------------------------------------------------------
	// initialize
	//
	// Called from the VisionPlugin constructor.  Safe to call multiple times
	// (subsequent calls are no-ops when the service is already running).
	// -----------------------------------------------------------------------
	@objc public func initialize() {
		guard landmarkerService == nil else { return }
		do {
			landmarkerService = try FaceLandmarkerService(numFaces: maxFaces)
			initializationError = nil
		} catch {
			initializationError = error
			NSLog("[VisionSwiftBridge] Failed to initialise FaceLandmarkerService: \(error)")
		}
	}

	// -----------------------------------------------------------------------
	// setMaxFaces(_:)
	//
	// Updates the maximum number of faces the detector will report and
	// re-initialises the underlying FaceLandmarkerService with the new limit.
	//
	// Call this from GDScript via VisionPlugin.set_max_faces(n) before or
	// after the first scan_face(); the service is restarted transparently.
	//
	// The value is clamped to [1, FaceLandmarkerService.absoluteMaxFaces] here
	// so that the stored maxFaces always reflects the effective limit.
	// -----------------------------------------------------------------------
	@objc public func setMaxFaces(_ value: Int) {
		let clamped = max(1, min(value, FaceLandmarkerService.absoluteMaxFaces))
		guard clamped != maxFaces else { return }   // no-op if unchanged

		maxFaces = clamped

		// Tear down the existing service so initialize() will rebuild it with
		// the updated numFaces parameter.
		landmarkerService = nil
		initializationError = nil

		initialize()
	}

	// -----------------------------------------------------------------------
	// shutdown
	//
	// Called from the VisionPlugin destructor.  Releases MediaPipe resources.
	// -----------------------------------------------------------------------
	@objc public func shutdown() {
		landmarkerService = nil
		// After any queued hand scans.
		handQueue.async { [self] in
			handLandmarkerService = nil
		}
	}

	// -----------------------------------------------------------------------
	// setMaxHands(_:)
	//
	// Sets the maximum number of hands reported per scan, clamped to
	// [1, HandLandmarkerService.absoluteMaxHands].  The hand service is
	// rebuilt with the new limit on the next scanHands() call.
	// -----------------------------------------------------------------------
	@objc public func setMaxHands(_ value: Int) {
		let clamped = HandLandmarkerService.clamp(value)
		handQueue.async { [weak self] in
			self?.maxHands = clamped
		}
	}

	// -----------------------------------------------------------------------
	// scanHands(buffer:imageInfo:width:height:)
	//
	// Entry point from VisionPlugin::scan_hands().  Takes the same arguments
	// as scanFace().  Detection runs on handQueue; the delegate is called back
	// on the main thread.
	// -----------------------------------------------------------------------
	@objc public func scanHands(buffer: NSData, imageInfo: NSDictionary, width: Int, height: Int) {
		// Copy NSData to a Swift-owned value before hopping threads.
		let data = Data(referencing: buffer)

		handQueue.async { [weak self] in
			self?.processHands(imageData: data, imageInfo: imageInfo, width: width, height: height)
		}
	}

	// -----------------------------------------------------------------------
	// scanFace(buffer:imageInfo:width:height:)
	//
	// Entry point from VisionPlugin::scan_face().
	// Dispatches detection to the background queue; delegates back on main.
	//
	// Parameters
	//   buffer    Raw RGBA8 pixel data (Godot Image.FORMAT_RGBA8 layout).
	//   imageInfo Full ImageInfo NSDictionary built by the .mm layer from the
	//             Godot image dict (keys: buffer, width, height, format,
	//             has_mipmaps).  Stored verbatim and returned in the result so
	//             GDScript can reconstruct an ImageInfo object via
	//             result.get_image().
	//   width     Image width in pixels.
	//   height    Image height in pixels.
	// -----------------------------------------------------------------------
	@objc public func scanFace(buffer: NSData, imageInfo: NSDictionary, width: Int, height: Int) {
		guard let service = landmarkerService else {
			// Surface the actual error that caused initialisation to fail rather
			// than the generic "not initialised" message that swallows the cause.
			let description: String
			if case FaceLandmarkerService.ServiceError.modelNotFound? = initializationError {
				// The export preset left the model out (vision/face_mesh disabled).
				description = Self.faceMeshNotExported
			} else if let err = initializationError {
				description = "Landmarker service failed to initialise: \(err)"
			} else {
				description = "Landmarker service not initialised"
			}
			deliverFailure(ScanError(code: .internalError,
									description: description).buildNSDictionary())
			return
		}

		// Copy NSData to a Swift-owned value before hopping threads.
		let data = Data(referencing: buffer)

		processingQueue.async { [weak self] in
			guard let self = self else { return }
			self.process(imageData: data, imageInfo: imageInfo, width: width, height: height,
						service: service)
		}
	}

	// -----------------------------------------------------------------------
	// Private - image processing
	// -----------------------------------------------------------------------
	private func process(imageData: Data,
						imageInfo: NSDictionary,
						width: Int,
						height: Int,
						service: any FaceDetecting) {
		// Build a UIImage from the raw RGBA8 buffer.
		guard let image = ImageInfo.makeUIImage(from: imageData,
												width: width,
												height: height) else {
			let error = ScanError(code: .invalidImage,
								description: "Could not construct UIImage from buffer")
			deliverFailure(error.buildNSDictionary())
			return
		}

		// Run MediaPipe detection.
		switch service.detect(image: image) {
		case .success(let faces) where faces.isEmpty:
			let error = ScanError(code: .noFaceDetected,
								description: "No faces detected in image")
			deliverFailure(error.buildNSDictionary())

		case .success(let faces):
			let result = FaceScanResult(faces: faces, imageInfo: imageInfo)
			deliverSuccess(result.buildNSDictionary())

		case .failure(let scanError):
			deliverFailure(scanError.buildNSDictionary())
		}
	}

	/// Runs on handQueue: (re)creates the hand service when needed, then
	/// detects hands and delivers the result.
	private func processHands(imageData: Data, imageInfo: NSDictionary, width: Int, height: Int) {
		if handLandmarkerService != nil && handServiceMaxHands != maxHands {
			handLandmarkerService = nil
		}

		if handLandmarkerService == nil {
			do {
				handLandmarkerService = try handLandmarkerFactory(maxHands)
				handServiceMaxHands = maxHands
			} catch HandLandmarkerService.ServiceError.modelNotFound {
				// The export preset left the model out (vision/hand_landmarks disabled).
				deliverHandFailure(ScanError(code: .internalError, description: Self.handLandmarksNotExported))
				return
			} catch {
				NSLog("[VisionSwiftBridge] Failed to initialise HandLandmarkerService: \(error)")
				deliverHandFailure(ScanError(code: .internalError,
											description: "Hand landmarker failed to initialise: \(error)"))
				return
			}
		}

		guard let service = handLandmarkerService else { return }

		guard let image = ImageInfo.makeUIImage(from: imageData, width: width, height: height) else {
			deliverHandFailure(ScanError(code: .invalidImage,
										description: "Could not construct UIImage from buffer"))
			return
		}

		switch service.detect(image: image) {
		case .success(let hands) where hands.isEmpty:
			deliverHandFailure(ScanError(code: .nothingDetected,
										description: "No hands detected in image"))

		case .success(let hands):
			let result = HandScanResult(hands: hands, imageInfo: imageInfo).buildNSDictionary()
			DispatchQueue.main.async { [weak self] in
				self?.delegate?.handLandmarksReady(result: result)
			}

		case .failure(let scanError):
			deliverHandFailure(scanError)
		}
	}

	private func deliverHandFailure(_ error: ScanError) {
		let dict = error.buildNSDictionary()
		DispatchQueue.main.async { [weak self] in
			self?.delegate?.handLandmarksFailed(error: dict)
		}
	}

	// -----------------------------------------------------------------------
	// Private - threaded delivery helpers
	// -----------------------------------------------------------------------
	private func deliverSuccess(_ result: NSDictionary) {
		DispatchQueue.main.async { [weak self] in
			self?.delegate?.faceMeshReady(result: result)
		}
	}

	private func deliverFailure(_ error: NSDictionary) {
		DispatchQueue.main.async { [weak self] in
			self?.delegate?.faceMeshFailed(error: error)
		}
	}
}
