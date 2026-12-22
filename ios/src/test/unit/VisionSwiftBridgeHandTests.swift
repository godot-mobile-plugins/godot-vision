//
// © 2026-present https://github.com/cengiz-pz
//
// VisionSwiftBridgeHandTests.swift
//
// Tests for the hand half of VisionSwiftBridge: scanHands() and
// setMaxHands().  A MockHandLandmarker is injected through
// handLandmarkerFactory, so no MediaPipe model is needed.  Callbacks arrive
// on the main thread, so every test waits on an XCTestExpectation.
//

@testable import vision_plugin
import XCTest

final class VisionSwiftBridgeHandTests: XCTestCase {

	private let kTimeout: TimeInterval = 2.0

	private var bridge: VisionSwiftBridge!
	private var delegate: MockFaceDelegate!
	private var createdMocks: [MockHandLandmarker] = []
	private var nextResult: Result<[HandLandmarkerService.DetectedHand], ScanError> =
		.success([TestFixtures.makeDetectedHand()])

	override func setUp() {
		super.setUp()
		createdMocks = []
		nextResult = .success([TestFixtures.makeDetectedHand()])
		bridge = VisionSwiftBridge()
		delegate = MockFaceDelegate()
		bridge.delegate = delegate
		bridge.handLandmarkerFactory = { [unowned self] numHands in
			let mock = MockHandLandmarker(numHands: numHands)
			mock.stubbedResult = self.nextResult
			self.createdMocks.append(mock)
			return mock
		}
	}

	private func imageInfo(width: Int, height: Int) -> NSDictionary {
		[
			"buffer": NSData(),
			"width": NSNumber(value: width),
			"height": NSNumber(value: height),
			"format": NSNumber(value: 4),
			"has_mipmaps": NSNumber(value: 0)
		]
	}

	/// Scans an 8 x 8 image and waits for the success or failure callback.
	private func scanAndWait(success: Bool, buffer: Data? = nil) {
		let exp = expectation(description: success ? "hand success" : "hand failure")
		if success {
			delegate.handSuccessExpectation = exp
		} else {
			delegate.handFailureExpectation = exp
		}
		let data = buffer ?? TestFixtures.rgbaBuffer(width: 8, height: 8)
		bridge.scanHands(buffer: data as NSData, imageInfo: imageInfo(width: 8, height: 8), width: 8, height: 8)
		wait(for: [exp], timeout: kTimeout)
		delegate.handSuccessExpectation = nil
		delegate.handFailureExpectation = nil
	}

	private var lastHandErrorCode: Int? {
		delegate.lastHandError?["code"] as? Int
	}

	// MARK: - Success

	func testOneHandDeliversHandLandmarksReady() {
		scanAndWait(success: true)
		XCTAssertEqual(delegate.handSuccessCallCount, 1)
		XCTAssertEqual(delegate.handFailureCallCount, 0)
		XCTAssertEqual(delegate.successCallCount, 0, "face callbacks are not used for hands")
		XCTAssertEqual((delegate.lastHandResult?["hands"] as? NSArray)?.count, 1)
		XCTAssertEqual((delegate.lastHandResult?["image"] as? NSDictionary)?["width"] as? Int, 8)
	}

	func testSuccessIsDeliveredOnMainThread() {
		var onMain = false
		delegate.onHandSuccess = { _ in onMain = Thread.isMainThread }
		scanAndWait(success: true)
		XCTAssertTrue(onMain)
	}

	func testServiceIsCreatedLazilyOnceWithTheDefaultLimit() {
		XCTAssertTrue(createdMocks.isEmpty)
		scanAndWait(success: true)
		scanAndWait(success: true)
		XCTAssertEqual(createdMocks.count, 1)
		XCTAssertEqual(createdMocks.first?.numHands, HandLandmarkerService.defaultMaxHands)
		XCTAssertEqual(createdMocks.first?.detectCallCount, 2)
	}

	// MARK: - setMaxHands

	func testNewLimitRebuildsTheServiceOnTheNextScan() {
		scanAndWait(success: true)
		bridge.setMaxHands(4)
		scanAndWait(success: true)
		XCTAssertEqual(createdMocks.map(\.numHands), [HandLandmarkerService.defaultMaxHands, 4])
	}

	func testSameLimitKeepsTheService() {
		scanAndWait(success: true)
		bridge.setMaxHands(HandLandmarkerService.defaultMaxHands)
		scanAndWait(success: true)
		XCTAssertEqual(createdMocks.count, 1)
	}

	func testLimitIsClamped() {
		bridge.setMaxHands(0)
		scanAndWait(success: true)
		bridge.setMaxHands(HandLandmarkerService.absoluteMaxHands + 5)
		scanAndWait(success: true)
		XCTAssertEqual(createdMocks.map(\.numHands), [1, HandLandmarkerService.absoluteMaxHands])
	}

	// MARK: - Failures

	func testNoHandsDeliversNothingDetected() {
		nextResult = .success([])
		scanAndWait(success: false)
		XCTAssertEqual(lastHandErrorCode, ScanError.Code.nothingDetected.rawValue)
		XCTAssertEqual(delegate.failureCallCount, 0, "face callbacks are not used for hands")
	}

	func testDetectionFailureIsForwarded() {
		nextResult = .failure(ScanError(code: .scannerFailure, description: "boom"))
		scanAndWait(success: false)
		XCTAssertEqual(lastHandErrorCode, ScanError.Code.scannerFailure.rawValue)
		XCTAssertEqual(delegate.lastHandError?["description"] as? String, "boom")
	}

	func testUndersizedBufferDeliversInvalidImage() {
		scanAndWait(success: false, buffer: TestFixtures.undersizedBuffer(width: 8, height: 8))
		XCTAssertEqual(lastHandErrorCode, ScanError.Code.invalidImage.rawValue)
		XCTAssertEqual(createdMocks.first?.detectCallCount, 0)
	}

	func testFactoryFailureDeliversInternalErrorAndIsRetried() {
		struct ModelMissing: Error {}
		bridge.handLandmarkerFactory = { _ in throw ModelMissing() }
		scanAndWait(success: false)
		XCTAssertEqual(lastHandErrorCode, ScanError.Code.internalError.rawValue)
		let description = delegate.lastHandError?["description"] as? String ?? ""
		XCTAssertTrue(description.contains("ModelMissing"), description)

		bridge.handLandmarkerFactory = { numHands in
			let mock = MockHandLandmarker(numHands: numHands)
			mock.stubbedResult = .success([TestFixtures.makeDetectedHand()])
			return mock
		}
		scanAndWait(success: true)
	}

	func testDefaultFactoryWithoutModelDeliversInternalError() throws {
		guard Bundle.main.url(forResource: HandLandmarkerService.modelAssetName,
							withExtension: HandLandmarkerService.modelAssetExtension) == nil else {
			throw XCTSkip("hand_landmarker.task is bundled in this environment")
		}
		let plainBridge = VisionSwiftBridge()
		plainBridge.delegate = delegate
		let exp = expectation(description: "init failure")
		delegate.handFailureExpectation = exp
		plainBridge.scanHands(buffer: TestFixtures.smallSquareBuffer as NSData,
							imageInfo: imageInfo(width: 8, height: 8), width: 8, height: 8)
		wait(for: [exp], timeout: kTimeout)
		XCTAssertEqual(lastHandErrorCode, ScanError.Code.internalError.rawValue)
		XCTAssertEqual(delegate.lastHandError?["description"] as? String,
					VisionSwiftBridge.handLandmarksNotExported,
					"a missing model means the feature was not exported")
	}

	func testScanAfterShutdownRecreatesTheService() {
		scanAndWait(success: true)
		bridge.shutdown()
		scanAndWait(success: true)
		XCTAssertEqual(createdMocks.count, 2)
	}
}
