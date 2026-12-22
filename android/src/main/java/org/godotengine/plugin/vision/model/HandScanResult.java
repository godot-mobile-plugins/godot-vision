//
// © 2026-present https://github.com/cengiz-pz
//

package org.godotengine.plugin.vision.model;

import java.util.List;

import org.godotengine.godot.Dictionary;

/**
 * Result of a hand scan, emitted by the hand_landmarks_ready signal.
 */
public class HandScanResult {
	private static final String IMAGE_PROPERTY = "image";
	private static final String HANDS_PROPERTY = "hands";

	private final List<HandInfo> hands;
	private final ImageInfo imageInfo;

	public HandScanResult(List<HandInfo> hands, ImageInfo imageInfo) {
		this.hands = hands;
		this.imageInfo = imageInfo;
	}

	// -------------------------------------------------------------------------
	// buildRawData
	//
	//   {
	//     "image": { … },   ← full ImageInfo dictionary for the processed image
	//     "hands": [        ← Object[] - one HandInfo dictionary per detected hand
	//       { "landmarks": …, "world_landmarks": …, "handedness": …, "handedness_score": … },
	//       …
	//     ]
	//   }
	// -------------------------------------------------------------------------
	public Dictionary buildRawData() {
		Dictionary dict = new Dictionary();
		dict.put(IMAGE_PROPERTY, imageInfo.getRawData());

		Object[] handsArray = new Object[hands.size()];
		for (int i = 0; i < hands.size(); i++) {
			handsArray[i] = hands.get(i).buildRawData();
		}
		dict.put(HANDS_PROPERTY, handsArray);

		return dict;
	}
}
