//
// © 2026-present https://github.com/cengiz-pz
//

package org.godotengine.plugin.vision.model;

import com.google.mediapipe.tasks.components.containers.Category;
import com.google.mediapipe.tasks.components.containers.Landmark;
import com.google.mediapipe.tasks.components.containers.NormalizedLandmark;

import java.util.List;

import org.godotengine.godot.Dictionary;

/**
 * One hand detected by the hand landmarker: 21 landmarks plus handedness.
 */
public class HandInfo {
	private static final String LANDMARKS_PROPERTY = "landmarks";
	private static final String WORLD_LANDMARKS_PROPERTY = "world_landmarks";
	private static final String HANDEDNESS_PROPERTY = "handedness";
	private static final String HANDEDNESS_SCORE_PROPERTY = "handedness_score";

	private final float[][] landmarks;
	private final float[][] worldLandmarks;
	private final String handedness;
	private final float handednessScore;

	/**
	 * @param landmarks       [x, y, z] per landmark; x and y normalised to [0, 1]
	 * @param worldLandmarks  [x, y, z] per landmark, in metres
	 * @param handedness      "Left" or "Right"
	 * @param handednessScore confidence of {@code handedness}, in [0, 1]
	 */
	public HandInfo(float[][] landmarks, float[][] worldLandmarks, String handedness, float handednessScore) {
		this.landmarks = landmarks;
		this.worldLandmarks = worldLandmarks;
		this.handedness = handedness;
		this.handednessScore = handednessScore;
	}

	/**
	 * Builds a HandInfo from one hand of a MediaPipe HandLandmarkerResult. {@code worldLandmarks}
	 * and {@code handedness} may be null or empty, giving no world landmarks and an empty label.
	 */
	public static HandInfo fromMediaPipe(List<NormalizedLandmark> landmarks, List<Landmark> worldLandmarks,
			List<Category> handedness) {
		float[][] points = new float[landmarks.size()][];
		for (int i = 0; i < landmarks.size(); i++) {
			NormalizedLandmark landmark = landmarks.get(i);
			points[i] = new float[] {landmark.x(), landmark.y(), landmark.z()};
		}

		int worldCount = worldLandmarks == null ? 0 : worldLandmarks.size();
		float[][] worldPoints = new float[worldCount][];
		for (int i = 0; i < worldCount; i++) {
			Landmark landmark = worldLandmarks.get(i);
			worldPoints[i] = new float[] {landmark.x(), landmark.y(), landmark.z()};
		}

		// The first category is the most likely one.
		String label = "";
		float score = 0f;
		if (handedness != null && !handedness.isEmpty()) {
			Category best = handedness.get(0);
			label = best.categoryName() == null ? "" : best.categoryName();
			score = best.score();
		}

		return new HandInfo(points, worldPoints, label, score);
	}

	// -------------------------------------------------------------------------
	// buildRawData
	//
	//   {
	//     "landmarks":        [[x, y, z], …],  ← 21 entries; double; x,y normalised 0-1
	//     "world_landmarks":  [[x, y, z], …],  ← 21 entries; double; metres
	//     "handedness":       "Left" | "Right",
	//     "handedness_score": double
	//   }
	// -------------------------------------------------------------------------
	public Dictionary buildRawData() {
		Dictionary dict = new Dictionary();
		dict.put(LANDMARKS_PROPERTY, toPointArray(landmarks));
		dict.put(WORLD_LANDMARKS_PROPERTY, toPointArray(worldLandmarks));
		dict.put(HANDEDNESS_PROPERTY, handedness);
		dict.put(HANDEDNESS_SCORE_PROPERTY, (double) handednessScore);
		return dict;
	}

	private static Object[] toPointArray(float[][] points) {
		Object[] array = new Object[points.length];
		for (int i = 0; i < points.length; i++) {
			array[i] = new Object[] {(double) points[i][0], (double) points[i][1], (double) points[i][2]};
		}
		return array;
	}
}
