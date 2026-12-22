//
// © 2026-present https://github.com/cengiz-pz
//
// HandInfoTests.swift
//
// Checks the dictionary HandInfo builds for one hand, which must match the
// Android plugin's layout.
//

@testable import vision_plugin
import XCTest

final class HandInfoTests: XCTestCase {

	private func makeDict(_ hand: HandLandmarkerService.DetectedHand = TestFixtures.makeDetectedHand()) -> NSDictionary {
		HandInfo(hand: hand).buildNSDictionary()
	}

	func testHasExactlyTheFourDocumentedKeys() {
		let keys = (makeDict().allKeys as? [String])?.sorted()
		XCTAssertEqual(keys, ["handedness", "handedness_score", "landmarks", "world_landmarks"])
	}

	func testLandmarksHaveTwentyOneXYZTriples() {
		let landmarks = makeDict()["landmarks"] as? NSArray
		XCTAssertEqual(landmarks?.count, 21)
		for entry in landmarks ?? [] {
			XCTAssertEqual((entry as? NSArray)?.count, 3)
		}
	}

	func testLandmarkValuesKeepTheirOrder() throws {
		let landmarks = try XCTUnwrap(makeDict()["landmarks"] as? NSArray)
		let xyz = try XCTUnwrap(landmarks[10] as? NSArray)
		XCTAssertEqual((xyz[0] as? NSNumber)?.floatValue ?? -1, 10.0 / 20, accuracy: 1e-6)
		XCTAssertEqual((xyz[1] as? NSNumber)?.floatValue ?? -1, 10.0 / 40, accuracy: 1e-6)
		XCTAssertEqual((xyz[2] as? NSNumber)?.floatValue ?? 1, -10.0 / 100, accuracy: 1e-6)
	}

	func testWorldLandmarkValues() throws {
		let world = try XCTUnwrap(makeDict()["world_landmarks"] as? NSArray)
		XCTAssertEqual(world.count, 21)
		let xyz = try XCTUnwrap(world[20] as? NSArray)
		XCTAssertEqual((xyz[0] as? NSNumber)?.floatValue ?? -1, 20.0 / 1000, accuracy: 1e-6)
		XCTAssertEqual((xyz[1] as? NSNumber)?.floatValue ?? 1, -20.0 / 1000, accuracy: 1e-6)
	}

	func testHandednessLabelAndScore() {
		let dict = makeDict(TestFixtures.makeDetectedHand(handedness: "Left", score: 0.75))
		XCTAssertEqual(dict["handedness"] as? String, "Left")
		XCTAssertEqual((dict["handedness_score"] as? NSNumber)?.floatValue ?? 0, 0.75, accuracy: 1e-6)
	}

	func testEmptyWorldLandmarksGiveAnEmptyArray() {
		let hand = HandLandmarkerService.DetectedHand(
			landmarks: TestFixtures.handLandmarks, worldLandmarks: [], handedness: "", handednessScore: 0)
		XCTAssertEqual((makeDict(hand)["world_landmarks"] as? NSArray)?.count, 0)
		XCTAssertEqual(makeDict(hand)["handedness"] as? String, "")
	}
}
