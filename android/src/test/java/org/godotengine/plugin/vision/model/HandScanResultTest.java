//
// © 2026-present https://github.com/cengiz-pz
//

package org.godotengine.plugin.vision.model;

import org.godotengine.godot.Dictionary;
import org.godotengine.plugin.vision.fixtures.HandFixtures;
import org.godotengine.plugin.vision.fixtures.ImageInfoFixtures;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.Collections;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertInstanceOf;
import static org.junit.jupiter.api.Assertions.assertTrue;

@DisplayName("HandScanResult")
class HandScanResultTest {

	private static ImageInfo imageInfo(int width, int height) {
		return new ImageInfo(ImageInfoFixtures.validImageDict(width, height));
	}

	@Test
	@DisplayName("has 'image' and 'hands' keys only")
	void keys() {
		Dictionary dict = new HandScanResult(List.of(HandFixtures.rightHand()), imageInfo(4, 2)).buildRawData();
		assertEquals(2, dict.size());
		assertTrue(dict.containsKey("image"));
		assertTrue(dict.containsKey("hands"));
	}

	@Test
	@DisplayName("'image' is the ImageInfo dictionary with the source dimensions")
	void image() {
		Dictionary dict = new HandScanResult(List.of(HandFixtures.rightHand()), imageInfo(4, 2)).buildRawData();
		Dictionary image = (Dictionary) dict.get("image");
		assertEquals(4, ((Number) image.get("width")).intValue());
		assertEquals(2, ((Number) image.get("height")).intValue());
		assertEquals(4 * 2 * 4, ((byte[]) image.get("buffer")).length);
	}

	@Test
	@DisplayName("'hands' has one Dictionary per hand, in order")
	void hands() {
		Dictionary dict = new HandScanResult(List.of(HandFixtures.rightHand(), HandFixtures.leftHand()),
				imageInfo(4, 2)).buildRawData();
		Object[] hands = (Object[]) dict.get("hands");
		assertEquals(2, hands.length);
		assertInstanceOf(Dictionary.class, hands[0]);
		assertEquals("Right", ((Dictionary) hands[0]).get("handedness"));
		assertEquals("Left", ((Dictionary) hands[1]).get("handedness"));
	}

	@Test
	@DisplayName("no hands give an empty array, not null")
	void noHands() {
		Dictionary dict = new HandScanResult(Collections.emptyList(), imageInfo(4, 2)).buildRawData();
		assertEquals(0, ((Object[]) dict.get("hands")).length);
	}
}
