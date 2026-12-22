//
// © 2026-present https://github.com/cengiz-pz
//
// HandLandmarkerServiceTests.swift
//
// Tests for HandLandmarkerService that don't need the real model:
// hand_landmarker.task is not in the test bundle, so init() must throw
// modelNotFound.
//

@testable import vision_plugin
import XCTest

final class HandLandmarkerServiceTests: XCTestCase {

	func testDefaultsMatchVisionGd() {
		XCTAssertEqual(HandLandmarkerService.defaultMaxHands, 2)
		XCTAssertEqual(HandLandmarkerService.absoluteMaxHands, 10)
	}

	func testClampKeepsValuesInRange() {
		XCTAssertEqual(HandLandmarkerService.clamp(0), 1)
		XCTAssertEqual(HandLandmarkerService.clamp(-5), 1)
		XCTAssertEqual(HandLandmarkerService.clamp(3), 3)
		XCTAssertEqual(HandLandmarkerService.clamp(HandLandmarkerService.absoluteMaxHands + 1),
					HandLandmarkerService.absoluteMaxHands)
	}

	func testInitThrowsModelNotFoundWhenAssetIsMissing() throws {
		let url = Bundle.main.url(forResource: HandLandmarkerService.modelAssetName,
								withExtension: HandLandmarkerService.modelAssetExtension)
		guard url == nil else {
			throw XCTSkip("hand_landmarker.task is bundled in this environment")
		}

		XCTAssertThrowsError(try HandLandmarkerService()) { error in
			guard let serviceError = error as? HandLandmarkerService.ServiceError,
					case .modelNotFound = serviceError else {
				XCTFail("Expected ServiceError.modelNotFound, got \(error)")
				return
			}
		}
	}

	func testNothingDetectedSharesTheNoFaceDetectedCode() {
		XCTAssertEqual(ScanError.Code.nothingDetected.rawValue, 2)
	}
}
