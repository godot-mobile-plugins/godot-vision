//
// © 2026-present https://github.com/cengiz-pz
//

package org.godotengine.plugin.vision.fixtures;

import com.google.mediapipe.tasks.components.containers.Category;
import com.google.mediapipe.tasks.components.containers.Landmark;
import com.google.mediapipe.tasks.components.containers.NormalizedLandmark;

import java.util.ArrayList;
import java.util.List;

import org.godotengine.plugin.vision.model.HandInfo;

/**
 * Builds hand landmarker data for tests, using MediaPipe's own (pure Java) result containers.
 */
public final class HandFixtures {

	public static final int LANDMARK_COUNT = 21;

	private HandFixtures() {
	}

	/** landmark[i] = (i / 20, i / 40, -i / 100), so each entry is distinct. */
	public static List<NormalizedLandmark> normalizedLandmarks() {
		List<NormalizedLandmark> landmarks = new ArrayList<>();
		for (int i = 0; i < LANDMARK_COUNT; i++) {
			landmarks.add(NormalizedLandmark.create(i / 20f, i / 40f, -i / 100f));
		}
		return landmarks;
	}

	/** landmark[i] = (i / 1000, -i / 1000, i / 2000), in metres. */
	public static List<Landmark> worldLandmarks() {
		List<Landmark> landmarks = new ArrayList<>();
		for (int i = 0; i < LANDMARK_COUNT; i++) {
			landmarks.add(Landmark.create(i / 1000f, -i / 1000f, i / 2000f));
		}
		return landmarks;
	}

	public static List<Category> handedness(String label, float score) {
		return List.of(Category.create(score, label.equals("Left") ? 0 : 1, label, label));
	}

	/** A complete right hand. */
	public static HandInfo rightHand() {
		return HandInfo.fromMediaPipe(normalizedLandmarks(), worldLandmarks(), handedness("Right", 0.9f));
	}

	/** A complete left hand. */
	public static HandInfo leftHand() {
		return HandInfo.fromMediaPipe(normalizedLandmarks(), worldLandmarks(), handedness("Left", 0.8f));
	}
}
