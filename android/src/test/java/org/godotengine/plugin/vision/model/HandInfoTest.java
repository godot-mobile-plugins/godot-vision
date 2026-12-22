//
// © 2026-present https://github.com/cengiz-pz
//

package org.godotengine.plugin.vision.model;

import org.godotengine.godot.Dictionary;
import org.godotengine.plugin.vision.fixtures.HandFixtures;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Nested;
import org.junit.jupiter.api.Test;

import java.util.Collections;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertInstanceOf;

@DisplayName("HandInfo")
class HandInfoTest {

	private static final double EPSILON = 1e-6;

	private static Object[] point(Dictionary dict, String key, int index) {
		return (Object[]) ((Object[]) dict.get(key))[index];
	}

	@Nested
	@DisplayName("fromMediaPipe() + buildRawData()")
	class FromMediaPipe {

		private final Dictionary dict = HandFixtures.rightHand().buildRawData();

		@Test
		@DisplayName("has exactly the four documented keys")
		void keys() {
			assertEquals(4, dict.size());
			assertEquals(
					List.of("handedness", "handedness_score", "landmarks", "world_landmarks"),
					dict.keySet().stream().sorted().toList());
		}

		@Test
		@DisplayName("'landmarks' holds 21 [x, y, z] Double triples")
		void landmarks() {
			Object[] landmarks = (Object[]) dict.get("landmarks");
			assertEquals(HandFixtures.LANDMARK_COUNT, landmarks.length);
			for (Object entry : landmarks) {
				Object[] xyz = (Object[]) entry;
				assertEquals(3, xyz.length);
				assertInstanceOf(Double.class, xyz[0]);
			}
		}

		@Test
		@DisplayName("landmark coordinates keep their values and order")
		void landmarkValues() {
			Object[] xyz = point(dict, "landmarks", 10);
			assertEquals(10 / 20f, (Double) xyz[0], EPSILON);
			assertEquals(10 / 40f, (Double) xyz[1], EPSILON);
			assertEquals(-10 / 100f, (Double) xyz[2], EPSILON);
		}

		@Test
		@DisplayName("world landmark coordinates keep their values")
		void worldLandmarkValues() {
			assertEquals(HandFixtures.LANDMARK_COUNT, ((Object[]) dict.get("world_landmarks")).length);
			Object[] xyz = point(dict, "world_landmarks", 20);
			assertEquals(20 / 1000f, (Double) xyz[0], EPSILON);
			assertEquals(-20 / 1000f, (Double) xyz[1], EPSILON);
			assertEquals(20 / 2000f, (Double) xyz[2], EPSILON);
		}

		@Test
		@DisplayName("handedness is the top category's name and score")
		void handedness() {
			assertEquals("Right", dict.get("handedness"));
			assertEquals(0.9, (Double) dict.get("handedness_score"), EPSILON);
		}
	}

	@Nested
	@DisplayName("missing optional data")
	class MissingData {

		@Test
		@DisplayName("null world landmarks give an empty array")
		void nullWorldLandmarks() {
			Dictionary dict = HandInfo.fromMediaPipe(HandFixtures.normalizedLandmarks(), null,
					HandFixtures.handedness("Left", 0.5f)).buildRawData();
			assertEquals(0, ((Object[]) dict.get("world_landmarks")).length);
		}

		@Test
		@DisplayName("no handedness categories give an empty label and a zero score")
		void noHandedness() {
			Dictionary dict = HandInfo.fromMediaPipe(HandFixtures.normalizedLandmarks(),
					HandFixtures.worldLandmarks(), Collections.emptyList()).buildRawData();
			assertEquals("", dict.get("handedness"));
			assertEquals(0.0, (Double) dict.get("handedness_score"), EPSILON);
		}

		@Test
		@DisplayName("null handedness gives an empty label")
		void nullHandedness() {
			Dictionary dict = HandInfo.fromMediaPipe(HandFixtures.normalizedLandmarks(),
					HandFixtures.worldLandmarks(), null).buildRawData();
			assertEquals("", dict.get("handedness"));
		}
	}

	@Test
	@DisplayName("constructor values are emitted unchanged")
	void constructor() {
		float[][] points = {{0.25f, 0.5f, 0.75f}};
		Dictionary dict = new HandInfo(points, new float[0][], "Left", 0.4f).buildRawData();
		Object[] xyz = point(dict, "landmarks", 0);
		assertEquals(0.25, (Double) xyz[0], EPSILON);
		assertEquals(0.5, (Double) xyz[1], EPSILON);
		assertEquals(0.75, (Double) xyz[2], EPSILON);
		assertEquals("Left", dict.get("handedness"));
		assertEquals(0.4, (Double) dict.get("handedness_score"), EPSILON);
	}
}
