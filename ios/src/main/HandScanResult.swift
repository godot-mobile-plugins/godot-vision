//
// © 2026-present https://github.com/cengiz-pz
//
// HandScanResult.swift
//
// iOS counterpart of HandScanResult.java.  Assembles the dictionary emitted
// via the hand_landmarks_ready signal:
//
//   {
//     "image": { … },   ← full ImageInfo dictionary for the processed image
//     "hands": [ { "landmarks": …, "world_landmarks": …,
//                  "handedness": …, "handedness_score": … }, … ]
//   }
//

import Foundation

final class HandScanResult {

	private let hands: [HandLandmarkerService.DetectedHand]
	private let imageInfo: NSDictionary

	init(hands: [HandLandmarkerService.DetectedHand], imageInfo: NSDictionary) {
		self.hands = hands
		self.imageInfo = imageInfo
	}

	// Mutable containers are returned directly; see FaceScanResult for why.
	func buildNSDictionary() -> NSDictionary {
		let dict = NSMutableDictionary()
		dict["image"] = imageInfo

		let handsArray = NSMutableArray()
		for hand in hands {
			handsArray.add(HandInfo(hand: hand).buildNSDictionary())
		}
		dict["hands"] = handsArray

		return dict
	}
}
