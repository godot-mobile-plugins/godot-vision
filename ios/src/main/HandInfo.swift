//
// © 2026-present https://github.com/cengiz-pz
//
// HandInfo.swift
//
// iOS counterpart of HandInfo.java.  Builds the dictionary for one detected
// hand, with the same layout as the Android plugin:
//
//   {
//     "landmarks":        [[x,y,z], …],   // 21 entries, x/y normalised
//     "world_landmarks":  [[x,y,z], …],   // 21 entries, metres
//     "handedness":       "Left" | "Right",
//     "handedness_score": Float
//   }
//

import Foundation

final class HandInfo {

	private let hand: HandLandmarkerService.DetectedHand

	init(hand: HandLandmarkerService.DetectedHand) {
		self.hand = hand
	}

	// Returns the NSMutableDictionary directly, for the reason given in
	// FaceMeshInfo.buildNSDictionary(): a bridging copy would re-box nested
	// values as Swift value types.
	func buildNSDictionary() -> NSDictionary {
		let dict = NSMutableDictionary()
		dict["landmarks"] = Self.buildPointsArray(hand.landmarks)
		dict["world_landmarks"] = Self.buildPointsArray(hand.worldLandmarks)
		dict["handedness"] = hand.handedness as NSString
		dict["handedness_score"] = NSNumber(value: hand.handednessScore)
		return dict
	}

	/// Converts a landmark list into an NSArray of NSArray([x, y, z]).
	private static func buildPointsArray(_ points: [HandLandmarkerService.Landmark]) -> NSArray {
		let array = NSMutableArray()
		for point in points {
			array.add([NSNumber(value: point.x), NSNumber(value: point.y), NSNumber(value: point.z)] as NSArray)
		}
		return array
	}
}
