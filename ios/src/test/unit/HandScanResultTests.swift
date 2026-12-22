//
// © 2026-present https://github.com/cengiz-pz
//
// HandScanResultTests.swift
//

@testable import vision_plugin
import XCTest

final class HandScanResultTests: XCTestCase {

	private let imageInfo: NSDictionary = [
		"buffer": NSData(),
		"width": NSNumber(value: 4),
		"height": NSNumber(value: 2),
		"format": NSNumber(value: 4),
		"has_mipmaps": NSNumber(value: 0)
	]

	func testHasImageAndHandsKeys() {
		let dict = HandScanResult(hands: [TestFixtures.makeDetectedHand()], imageInfo: imageInfo).buildNSDictionary()
		XCTAssertEqual(dict.count, 2)
		XCTAssertNotNil(dict["image"] as? NSDictionary)
		XCTAssertNotNil(dict["hands"] as? NSArray)
	}

	func testImageIsPassedThrough() {
		let dict = HandScanResult(hands: [], imageInfo: imageInfo).buildNSDictionary()
		let image = dict["image"] as? NSDictionary
		XCTAssertEqual(image?["width"] as? Int, 4)
		XCTAssertEqual(image?["height"] as? Int, 2)
	}

	func testOneDictionaryPerHandInOrder() {
		let hands = [TestFixtures.makeDetectedHand(handedness: "Right"),
					TestFixtures.makeDetectedHand(handedness: "Left")]
		let array = HandScanResult(hands: hands, imageInfo: imageInfo).buildNSDictionary()["hands"] as? NSArray
		XCTAssertEqual(array?.count, 2)
		XCTAssertEqual((array?[0] as? NSDictionary)?["handedness"] as? String, "Right")
		XCTAssertEqual((array?[1] as? NSDictionary)?["handedness"] as? String, "Left")
	}

	func testNoHandsGiveAnEmptyArray() {
		let array = HandScanResult(hands: [], imageInfo: imageInfo).buildNSDictionary()["hands"] as? NSArray
		XCTAssertEqual(array?.count, 0)
	}
}
