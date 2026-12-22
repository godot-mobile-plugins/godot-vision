//
// © 2026-present https://github.com/cengiz-pz
//

package org.godotengine.plugin.vision;

import android.graphics.Bitmap;

import java.nio.ByteBuffer;
import java.util.List;

import org.godotengine.plugin.vision.model.HandInfo;

/**
 * Detects hand landmarks in a still image.
 *
 * <p>{@link MediaPipeHandDetector} is the production implementation. The interface lets
 * {@link VisionPlugin} be unit-tested without the MediaPipe native libraries or the model file.
 * Implementations are only used from the plugin's single hand-detection thread.
 */
interface HandDetector {

	/** Returns the hands found in {@code bitmap}; an empty list when there are none. */
	List<HandInfo> detect(Bitmap bitmap) throws Exception;

	/** Releases the detector's native resources. */
	void close();

	/** Creates a detector that reports at most {@code maxHands} hands, from the model file contents. */
	interface Factory {
		HandDetector create(int maxHands, ByteBuffer model) throws Exception;
	}
}
