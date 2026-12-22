//
// © 2026-present https://github.com/cengiz-pz
//

package org.godotengine.plugin.vision;

import android.graphics.Bitmap;

import org.godotengine.godot.Dictionary;
import org.godotengine.godot.Godot;
import org.godotengine.plugin.vision.fixtures.HandFixtures;
import org.godotengine.plugin.vision.fixtures.ImageInfoFixtures;
import org.godotengine.plugin.vision.fixtures.VisionPluginTestHelper;
import org.godotengine.plugin.vision.model.HandInfo;
import org.godotengine.plugin.vision.model.ScanError;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.nio.ByteBuffer;
import java.util.ArrayList;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * Tests for selective export: a feature whose library the export left out must fail with a clear
 * error, and the hand landmarker only runs once Vision.gd has passed it the model file.
 */
@DisplayName("VisionPlugin selective export")
class VisionPluginSelectiveExportTest {

	private static final class RecordingDetector implements HandDetector {
		final byte[] model;

		RecordingDetector(ByteBuffer modelBuffer) {
			model = new byte[modelBuffer.remaining()];
			modelBuffer.get(model);
		}

		@Override
		public List<HandInfo> detect(Bitmap bitmap) {
			return List.of(HandFixtures.rightHand());
		}

		@Override
		public void close() {
		}
	}

	private VisionPlugin plugin;
	private final List<RecordingDetector> detectors = new ArrayList<>();

	@BeforeEach
	void setUp() {
		plugin = new VisionPlugin(new Godot());
		plugin.setHandExecutor(Runnable::run);
		plugin.setHandDetectorFactory((maxHands, model) -> {
			RecordingDetector detector = new RecordingDetector(model);
			detectors.add(detector);
			return detector;
		});
	}

	private Dictionary lastPayload() {
		return plugin.lastSignalArg();
	}

	@Test
	@DisplayName("face mesh not exported: no detector, scan_face() -> INTERNAL_ERROR naming the option")
	void faceMeshNotExported() {
		plugin.setClassAvailable(name -> !name.equals(VisionPlugin.FACE_MESH_CLASS));
		plugin.onGodotSetupCompleted();
		assertNull(VisionPluginTestHelper.readDetector(plugin));

		plugin.scan_face(ImageInfoFixtures.validImageDict());
		assertEquals(VisionPlugin.FACE_MESH_FAILED_SIGNAL, plugin.lastSignalName());
		assertEquals(ScanError.Code.INTERNAL_ERROR.ordinal(), ((Number) lastPayload().get("code")).intValue());
		assertEquals(VisionPlugin.FACE_MESH_NOT_EXPORTED, lastPayload().get("description"));
	}

	@Test
	@DisplayName("hand landmarks not exported: scan_hands() -> INTERNAL_ERROR naming the option")
	void handLandmarksNotExported() {
		plugin.setClassAvailable(name -> !name.equals(VisionPlugin.HAND_LANDMARKER_CLASS));
		plugin.load_hand_model(new byte[] {1});
		plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));

		assertEquals(VisionPlugin.HAND_LANDMARKS_FAILED_SIGNAL, plugin.lastSignalName());
		assertEquals(VisionPlugin.HAND_LANDMARKS_NOT_EXPORTED, lastPayload().get("description"));
		assertTrue(detectors.isEmpty());
	}

	@Test
	@DisplayName("hand model not loaded: scan_hands() -> INTERNAL_ERROR")
	void handModelNotLoaded() {
		plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
		assertEquals(ScanError.Code.INTERNAL_ERROR.ordinal(), ((Number) lastPayload().get("code")).intValue());
		assertEquals(VisionPlugin.HAND_MODEL_NOT_LOADED, lastPayload().get("description"));
		assertTrue(detectors.isEmpty());
	}

	@Test
	@DisplayName("empty or null models are ignored")
	void emptyModelIgnored() {
		plugin.load_hand_model(new byte[0]);
		plugin.load_hand_model(null);
		plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
		assertEquals(VisionPlugin.HAND_MODEL_NOT_LOADED, lastPayload().get("description"));
	}

	@Test
	@DisplayName("the detector is built from the loaded model bytes")
	void detectorGetsModel() {
		plugin.load_hand_model(new byte[] {7, 8, 9});
		plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));

		assertEquals(VisionPlugin.HAND_LANDMARKS_READY_SIGNAL, plugin.lastSignalName());
		assertEquals(1, detectors.size());
		assertArrayEquals(new byte[] {7, 8, 9}, detectors.get(0).model);
	}

	@Test
	@DisplayName("loading a new model rebuilds the detector from it")
	void reloadRebuilds() {
		plugin.load_hand_model(new byte[] {1});
		plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
		plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
		plugin.load_hand_model(new byte[] {2, 2});
		plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));

		assertEquals(2, detectors.size());
		assertArrayEquals(new byte[] {2, 2}, detectors.get(1).model);
	}

	@Test
	@DisplayName("both libraries present by default (as in a full export)")
	void defaultsAvailable() {
		plugin.onGodotSetupCompleted();
		plugin.load_hand_model(new byte[] {1});
		plugin.scan_hands(ImageInfoFixtures.validImageDict(4, 2));
		assertEquals(VisionPlugin.HAND_LANDMARKS_READY_SIGNAL, plugin.lastSignalName());
	}
}
