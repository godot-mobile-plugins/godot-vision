//
// © 2026-present https://github.com/cengiz-pz
//

package org.godotengine.plugin.vision;

import android.graphics.Bitmap;

import org.godotengine.godot.Dictionary;
import org.godotengine.godot.Godot;
import org.godotengine.plugin.vision.fixtures.HandFixtures;
import org.godotengine.plugin.vision.fixtures.ImageInfoFixtures;
import org.godotengine.plugin.vision.model.HandInfo;
import org.godotengine.plugin.vision.model.ScanError;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Nested;
import org.junit.jupiter.api.Test;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.concurrent.Executor;
import java.util.concurrent.RejectedExecutionException;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * Tests for the hand landmark half of {@link VisionPlugin}: scan_hands() and set_max_hands().
 *
 * <p>The MediaPipe detector is replaced through the plugin's test hooks with a
 * {@link FakeHandDetector}, and the hand-detection thread with a direct executor, so every
 * signal is emitted synchronously on the test thread.
 */
@DisplayName("VisionPlugin hands")
class VisionPluginHandTest {

	/** Records how it was created and used; returns {@link #result} or throws {@link #failure}. */
	private static final class FakeHandDetector implements HandDetector {
		final int maxHands;
		List<HandInfo> result = Collections.emptyList();
		RuntimeException failure;
		int detectCount;
		boolean closed;
		Bitmap lastBitmap;

		FakeHandDetector(int maxHands) {
			this.maxHands = maxHands;
		}

		@Override
		public List<HandInfo> detect(Bitmap bitmap) {
			detectCount++;
			lastBitmap = bitmap;
			if (failure != null) {
				throw failure;
			}
			return result;
		}

		@Override
		public void close() {
			closed = true;
		}
	}

	private VisionPlugin plugin;
	private final List<FakeHandDetector> createdDetectors = new ArrayList<>();
	private List<HandInfo> nextResult = List.of(HandFixtures.rightHand());

	@BeforeEach
	void setUp() {
		plugin = new VisionPlugin(new Godot());
		plugin.setHandExecutor(Runnable::run);
		plugin.setHandDetectorFactory((maxHands, model) -> {
			FakeHandDetector detector = new FakeHandDetector(maxHands);
			detector.result = nextResult;
			createdDetectors.add(detector);
			return detector;
		});
		plugin.load_hand_model(new byte[] {1, 2, 3});
	}

	private Dictionary lastPayload() {
		return plugin.lastSignalArg();
	}

	private int lastErrorCode() {
		return ((Number) lastPayload().get("code")).intValue();
	}

	@Nested
	@DisplayName("signals")
	class Signals {

		@Test
		@DisplayName("declares hand_landmarks_ready and hand_landmarks_failed")
		void declared() {
			List<String> names = plugin.getPluginSignals().stream().map(Object::toString).toList();
			assertTrue(names.stream().anyMatch(n -> n.contains(VisionPlugin.HAND_LANDMARKS_READY_SIGNAL)));
			assertTrue(names.stream().anyMatch(n -> n.contains(VisionPlugin.HAND_LANDMARKS_FAILED_SIGNAL)));
		}
	}

	@Nested
	@DisplayName("scan_hands() - success")
	class Success {

		@Test
		@DisplayName("emits hand_landmarks_ready with image and hands")
		void emitsReady() {
			plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));

			assertEquals(VisionPlugin.HAND_LANDMARKS_READY_SIGNAL, plugin.lastSignalName());
			Dictionary payload = lastPayload();
			assertEquals(1, ((Object[]) payload.get("hands")).length);
			assertEquals(4, ((Number) ((Dictionary) payload.get("image")).get("width")).intValue());
		}

		@Test
		@DisplayName("passes a bitmap of the image's size to the detector")
		void bitmapSize() {
			plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
			Bitmap bitmap = createdDetectors.get(0).lastBitmap;
			assertEquals(4, bitmap.getWidth());
			assertEquals(2, bitmap.getHeight());
		}

		@Test
		@DisplayName("creates the detector once, on the first scan, with the default limit")
		void lazyCreation() {
			assertTrue(createdDetectors.isEmpty(), "no detector before the first scan");
			plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
			plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
			assertEquals(1, createdDetectors.size());
			assertEquals(VisionPlugin.DEFAULT_MAX_HANDS, createdDetectors.get(0).maxHands);
			assertEquals(2, createdDetectors.get(0).detectCount);
		}
	}

	@Nested
	@DisplayName("set_max_hands()")
	class MaxHands {

		@Test
		@DisplayName("a new limit rebuilds the detector on the next scan")
		void rebuilds() {
			plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
			plugin.set_max_hands(4);
			plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));

			assertEquals(2, createdDetectors.size());
			assertTrue(createdDetectors.get(0).closed, "the old detector is closed");
			assertEquals(4, createdDetectors.get(1).maxHands);
		}

		@Test
		@DisplayName("the same limit keeps the detector")
		void sameLimit() {
			plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
			plugin.set_max_hands(VisionPlugin.DEFAULT_MAX_HANDS);
			plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
			assertEquals(1, createdDetectors.size());
		}

		@Test
		@DisplayName("values are clamped to [1, ABSOLUTE_MAX_HANDS]")
		void clamped() {
			plugin.set_max_hands(0);
			plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
			plugin.set_max_hands(VisionPlugin.ABSOLUTE_MAX_HANDS + 5);
			plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
			assertEquals(1, createdDetectors.get(0).maxHands);
			assertEquals(VisionPlugin.ABSOLUTE_MAX_HANDS, createdDetectors.get(1).maxHands);
		}
	}

	@Nested
	@DisplayName("scan_hands() - failures")
	class Failures {

		@Test
		@DisplayName("no hands -> NO_CODE_DETECTED")
		void noHands() {
			nextResult = Collections.emptyList();
			plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
			assertEquals(VisionPlugin.HAND_LANDMARKS_FAILED_SIGNAL, plugin.lastSignalName());
			assertEquals(ScanError.Code.NO_CODE_DETECTED.ordinal(), lastErrorCode());
		}

		@Test
		@DisplayName("null buffer -> INVALID_IMAGE, detector not created")
		void nullBuffer() {
			plugin.scan_hands(ImageInfoFixtures.nullBufferDict());
			assertEquals(ScanError.Code.INVALID_IMAGE.ordinal(), lastErrorCode());
			assertTrue(createdDetectors.isEmpty());
		}

		@Test
		@DisplayName("zero dimensions -> INVALID_IMAGE")
		void zeroDimensions() {
			plugin.scan_hands(ImageInfoFixtures.zeroDimensionDict());
			assertEquals(ScanError.Code.INVALID_IMAGE.ordinal(), lastErrorCode());
		}

		@Test
		@DisplayName("buffer smaller than the image -> INVALID_IMAGE")
		void undersizedBuffer() {
			Dictionary dict = ImageInfoFixtures.validImageDict(4, 2);
			dict.put("buffer", new byte[3]);
			plugin.scan_hands(dict);
			assertEquals(VisionPlugin.HAND_LANDMARKS_FAILED_SIGNAL, plugin.lastSignalName());
			assertEquals(ScanError.Code.INVALID_IMAGE.ordinal(), lastErrorCode());
		}

		@Test
		@DisplayName("detector throws -> SCANNER_FAILURE with its message")
		void detectorThrows() {
			plugin.setHandDetectorFactory((maxHands, model) -> {
				FakeHandDetector detector = new FakeHandDetector(maxHands);
				detector.failure = new IllegalStateException("boom");
				return detector;
			});
			plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
			assertEquals(ScanError.Code.SCANNER_FAILURE.ordinal(), lastErrorCode());
			assertEquals("boom", lastPayload().get("description"));
		}

		@Test
		@DisplayName("detector creation fails -> INTERNAL_ERROR, retried on the next scan")
		void creationFails() {
			plugin.setHandDetectorFactory((maxHands, model) -> {
				throw new IllegalStateException("model missing");
			});
			plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
			assertEquals(ScanError.Code.INTERNAL_ERROR.ordinal(), lastErrorCode());
			assertTrue(((String) lastPayload().get("description")).contains("model missing"));

			plugin.setHandDetectorFactory((maxHands, model) -> {
				FakeHandDetector detector = new FakeHandDetector(maxHands);
				detector.result = nextResult;
				return detector;
			});
			plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
			assertEquals(VisionPlugin.HAND_LANDMARKS_READY_SIGNAL, plugin.lastSignalName());
		}

		@Test
		@DisplayName("rejected by the executor -> INTERNAL_ERROR")
		void rejected() {
			Executor rejecting = command -> {
				throw new RejectedExecutionException("shut down");
			};
			plugin.setHandExecutor(rejecting);
			plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
			assertEquals(ScanError.Code.INTERNAL_ERROR.ordinal(), lastErrorCode());
		}
	}

	@Test
	@DisplayName("with the real executor: destroy twice is safe, then scan_hands() -> INTERNAL_ERROR")
	void realExecutorAfterDestroy() {
		VisionPlugin realPlugin = new VisionPlugin(new Godot());
		realPlugin.onMainDestroy();
		realPlugin.onMainDestroy();
		realPlugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
		assertEquals(VisionPlugin.HAND_LANDMARKS_FAILED_SIGNAL, realPlugin.lastSignalName());
		Dictionary payload = realPlugin.lastSignalArg();
		assertEquals(ScanError.Code.INTERNAL_ERROR.ordinal(), ((Number) payload.get("code")).intValue());
	}

	@Test
	@DisplayName("onMainDestroy() closes the hand detector")
	void destroyCloses() {
		plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
		plugin.onMainDestroy();
		assertTrue(createdDetectors.get(0).closed);
	}
}
