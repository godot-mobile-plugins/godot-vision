//
// © 2026-present https://github.com/cengiz-pz
//

package org.godotengine.plugin.vision;

import android.content.Context;
import android.graphics.Bitmap;

import com.google.mediapipe.framework.image.BitmapImageBuilder;
import com.google.mediapipe.framework.image.MPImage;
import com.google.mediapipe.tasks.core.BaseOptions;
import com.google.mediapipe.tasks.vision.core.RunningMode;
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker;
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult;

import java.nio.ByteBuffer;
import java.util.ArrayList;
import java.util.List;

import org.godotengine.plugin.vision.model.HandInfo;

/**
 * {@link HandDetector} backed by MediaPipe Tasks Vision's HandLandmarker, in IMAGE running mode.
 *
 * <p>The model comes from the Godot project (res://assets/VisionPlugin/hand_landmarker.task),
 * passed in by Vision.gd through VisionPlugin.load_hand_model().
 */
final class MediaPipeHandDetector implements HandDetector {
	private final HandLandmarker handLandmarker;

	MediaPipeHandDetector(Context context, int maxHands, ByteBuffer model) {
		BaseOptions baseOptions = BaseOptions.builder()
				.setModelAssetBuffer(model)
				.build();

		HandLandmarker.HandLandmarkerOptions options = HandLandmarker.HandLandmarkerOptions.builder()
				.setBaseOptions(baseOptions)
				.setRunningMode(RunningMode.IMAGE)
				.setNumHands(maxHands)
				.build();

		handLandmarker = HandLandmarker.createFromOptions(context, options);
	}

	@Override
	public List<HandInfo> detect(Bitmap bitmap) {
		MPImage image = new BitmapImageBuilder(bitmap).build();
		HandLandmarkerResult result = handLandmarker.detect(image);

		List<HandInfo> hands = new ArrayList<>();
		for (int i = 0; i < result.landmarks().size(); i++) {
			hands.add(HandInfo.fromMediaPipe(
					result.landmarks().get(i),
					i < result.worldLandmarks().size() ? result.worldLandmarks().get(i) : null,
					i < result.handedness().size() ? result.handedness().get(i) : null));
		}
		return hands;
	}

	@Override
	public void close() {
		handLandmarker.close();
	}
}
