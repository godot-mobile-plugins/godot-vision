//
// © 2026-present https://github.com/cengiz-pz
//

package org.godotengine.plugin.vision;

import android.app.Activity;
import android.graphics.Bitmap;
import android.util.Log;
import android.view.View;

import com.google.mlkit.vision.common.InputImage;
import com.google.mlkit.vision.facemesh.FaceMeshDetection;
import com.google.mlkit.vision.facemesh.FaceMeshDetector;
import com.google.mlkit.vision.facemesh.FaceMeshDetectorOptions;

import java.io.Closeable;
import java.nio.ByteBuffer;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.concurrent.Executor;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.function.Predicate;

import org.godotengine.godot.Godot;
import org.godotengine.godot.Dictionary;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import org.godotengine.plugin.vision.model.FaceScanResult;
import org.godotengine.plugin.vision.model.HandInfo;
import org.godotengine.plugin.vision.model.HandScanResult;
import org.godotengine.plugin.vision.model.ImageInfo;
import org.godotengine.plugin.vision.model.ScanError;
import static org.godotengine.plugin.vision.model.ScanError.Code;

/**
 * Godot Android plugin entry point.
 *
 * <p>Notes for plugin authors targeting Godot 4.8+:
 * <ul>
 *   <li>Lifecycle: {@code onMainCreate}, {@code onMain*} and the activity callbacks run on the
 *       host (UI) thread; {@code onGodotSetupCompleted}, {@code onGodotMainLoopStarted} and
 *       {@code onGodotTerminating} run on the render thread. Use {@code runOnHostThread} /
 *       {@code runOnRenderThread} to switch.</li>
 *   <li>{@code Godot.alert()} (and {@code OS.alert()} from GDScript) now blocks the render thread
 *       until the dialog is dismissed. Do not call it from the render thread, and expect frame
 *       rendering to pause while it is shown.</li>
 *   <li>Remote dependencies returned by the editor plugin's {@code _get_android_dependencies()}
 *       are resolved inside the export project's {@code fusedDepsLib} module
 *       (com.android.fused-library), not in the app module. Only {@code platform()} /
 *       {@code enforcedPlatform()} entries stay in the app module.</li>
 *   <li>With the "gradle_build/minification" export option, R8 keeps every GodotPlugin subclass
 *       and every {@code @UsedByGodot} member. Anything else reached via reflection needs a rule
 *       in {@code android/config/consumer-rules.pro}.</li>
 * </ul>
 */
public class VisionPlugin extends GodotPlugin {
	public static final String CLASS_NAME = VisionPlugin.class.getSimpleName();
	static final String LOG_TAG = "godot::" + CLASS_NAME;

	static final String FACE_MESH_READY_SIGNAL = "face_mesh_ready";
	static final String FACE_MESH_FAILED_SIGNAL = "face_mesh_failed";
	static final String HAND_LANDMARKS_READY_SIGNAL = "hand_landmarks_ready";
	static final String HAND_LANDMARKS_FAILED_SIGNAL = "hand_landmarks_failed";

	/** Default and maximum hand limits; mirror DEFAULT_MAX_HANDS / ABSOLUTE_MAX_HANDS in Vision.gd. */
	static final int DEFAULT_MAX_HANDS = 2;
	static final int ABSOLUTE_MAX_HANDS = 10;

	// -- Selective export -----------------------------------------------------
	//
	// The export preset options vision/face_mesh and vision/hand_landmarks
	// leave a feature's library out of the app. The plugin then finds the
	// library's classes missing at runtime, and reports an error for that
	// feature instead of crashing.

	static final String FACE_MESH_CLASS = "com.google.mlkit.vision.facemesh.FaceMeshDetection";
	static final String HAND_LANDMARKER_CLASS = "com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker";
	static final String FACE_MESH_NOT_EXPORTED =
			"Face mesh detection was not exported: enable the vision/face_mesh export option";
	static final String HAND_LANDMARKS_NOT_EXPORTED =
			"Hand landmark detection was not exported: enable the vision/hand_landmarks export option";
	static final String HAND_MODEL_NOT_LOADED =
			"Hand landmark model not loaded (load_hand_model() was not called with the model file)";

	private Predicate<String> classAvailable = VisionPlugin::isClassPresent;

	/** Detector is held as a field so it can be closed and recreated. */
	private FaceMeshDetector faceMeshDetector;

	// -- Hand landmarker -----------------------------------------------------
	//
	// MediaPipe's HandLandmarker detects synchronously, so it runs on a
	// dedicated single thread to keep the Godot thread free. The detector is
	// created on that thread on the first scan_hands() call (loading the model
	// takes a moment) and is only ever touched from it.

	private Executor handExecutor = Executors.newSingleThreadExecutor();
	private HandDetector.Factory handDetectorFactory =
			(maxHands, model) -> new MediaPipeHandDetector(getActivity(), maxHands, model);
	private HandDetector handDetector;
	private int handDetectorMaxHands;
	private volatile int maxHands = DEFAULT_MAX_HANDS;
	/** The hand_landmarker.task contents, from load_hand_model(). Only used on the hand thread. */
	private ByteBuffer handModel;

	public VisionPlugin(Godot godot) {
		super(godot);
	}

	@Override
	public String getPluginName() {
		return CLASS_NAME;
	}

	@Override
	public Set<SignalInfo> getPluginSignals() {
		Set<SignalInfo> signals = new HashSet<>();
		signals.add(new SignalInfo(FACE_MESH_READY_SIGNAL, Dictionary.class));
		signals.add(new SignalInfo(FACE_MESH_FAILED_SIGNAL, Dictionary.class));
		signals.add(new SignalInfo(HAND_LANDMARKS_READY_SIGNAL, Dictionary.class));
		signals.add(new SignalInfo(HAND_LANDMARKS_FAILED_SIGNAL, Dictionary.class));
		return signals;
	}

	@Override
	public View onMainCreate(Activity activity) {
		return super.onMainCreate(activity);
	}

	@Override
	public void onGodotSetupCompleted() {
		super.onGodotSetupCompleted();
		if (classAvailable.test(FACE_MESH_CLASS)) {
			initDetector();
		} else {
			Log.i(LOG_TAG, "ML Kit face mesh detection is not in this export; scan_face() is disabled");
		}
	}

	// -------------------------------------------------------------------------
	// set_max_faces
	// Called from GDScript: _plugin_singleton.set_max_faces(n)
	//
	// NOTE: ML Kit's FaceMeshDetectorOptions.Builder does not expose a
	// setMaxNumFaces() method — the face limit is fixed internally by the SDK
	// (default 5).  This method exists solely to keep the GDScript API
	// consistent with the iOS plugin, which does support a configurable limit
	// via MediaPipe.  Calls on Android are silently accepted and logged so
	// cross-platform GDScript code that calls set_max_faces() does not error.
	// -------------------------------------------------------------------------
	@UsedByGodot
	public void set_max_faces(int aMaxFaces) {
		Log.d(LOG_TAG, "set_max_faces(" + aMaxFaces + ") called - "
				+ "ML Kit FaceMeshDetector does not support a configurable face limit; "
				+ "the SDK default (5) is used on Android.");
	}

	// -------------------------------------------------------------------------
	// scan_face
	// Called from GDScript via: _plugin_singleton.scan_face(image_info_dict)
	//
	// The dictionary is expected to contain the fields produced by
	// ImageInfo.create_from_image() on the GDScript side:
	//   buffer       - byte[]  raw RGBA8 pixels
	//   width        - long
	//   height       - long
	//   format       - long    (Godot Image.FORMAT_RGBA8 == 4)
	//   has_mipmaps  - bool
	//
	// On success emits face_mesh_ready with a result dictionary whose "image"
	// key holds the full ImageInfo dictionary (see FaceScanResult.buildRawData()).
	// On failure emits face_mesh_failed with a ScanError dictionary.
	// -------------------------------------------------------------------------
	@UsedByGodot
	public void scan_face(Dictionary imageDict) {
		Log.d(LOG_TAG, "scan_face() invoked");

		if (faceMeshDetector == null) {
			String description = classAvailable.test(FACE_MESH_CLASS)
					? "Detector not initialised"
					: FACE_MESH_NOT_EXPORTED;
			emitSignal(FACE_MESH_FAILED_SIGNAL,
					new ScanError(Code.INTERNAL_ERROR, description).buildRawData());
			return;
		}

		ImageInfo imageInfo = new ImageInfo(imageDict);
		byte[] buffer = imageInfo.getBuffer();
		int width = imageInfo.getWidth();
		int height = imageInfo.getHeight();

		if (buffer == null || width <= 0 || height <= 0) {
			emitSignal(FACE_MESH_FAILED_SIGNAL,
					new ScanError(Code.INVALID_IMAGE, "Invalid image data").buildRawData());
			return;
		}

		try {
			Bitmap bitmap = createBitmap(imageInfo);

			InputImage mlImage = InputImage.fromBitmap(bitmap, 0 /* rotationDegrees */);

			// Capture imageInfo for use in the success listener lambda.
			final ImageInfo capturedImageInfo = imageInfo;

			faceMeshDetector.process(mlImage)
					.addOnSuccessListener(faceMeshes -> {
						if (faceMeshes == null || faceMeshes.isEmpty()) {
							emitSignal(FACE_MESH_FAILED_SIGNAL,
									new ScanError(Code.NO_CODE_DETECTED, "No faces detected")
											.buildRawData());
							return;
						}
						FaceScanResult result = new FaceScanResult(faceMeshes, capturedImageInfo);
						emitSignal(FACE_MESH_READY_SIGNAL, result.buildRawData());
					})
					.addOnFailureListener(e -> {
						Log.e(LOG_TAG, "Face mesh detection failed", e);
						emitSignal(FACE_MESH_FAILED_SIGNAL,
								new ScanError(Code.SCANNER_FAILURE, e.getMessage()).buildRawData());
					});

		} catch (Exception e) {
			Log.e(LOG_TAG, "Error processing image", e);
			emitSignal(FACE_MESH_FAILED_SIGNAL,
					new ScanError(Code.INTERNAL_ERROR, e.getMessage()).buildRawData());
		}
	}

	// -------------------------------------------------------------------------
	// set_max_hands
	// Called from GDScript: _plugin_singleton.set_max_hands(n)
	//
	// Clamped to [1, ABSOLUTE_MAX_HANDS]. The hand detector is rebuilt with the
	// new limit on the next scan_hands() call.
	// -------------------------------------------------------------------------
	@UsedByGodot
	public void set_max_hands(int aMaxHands) {
		maxHands = Math.max(1, Math.min(aMaxHands, ABSOLUTE_MAX_HANDS));
		Log.d(LOG_TAG, "set_max_hands(" + aMaxHands + ") -> " + maxHands);
	}

	// -------------------------------------------------------------------------
	// load_hand_model
	// Called from GDScript (Vision.gd) with the contents of
	// res://assets/VisionPlugin/hand_landmarker.task before the first
	// scan_hands(). Godot packs project files, so Android code can't open the
	// model by path; the export plugin adds the file only when the
	// vision/hand_landmarks export option is enabled.
	// -------------------------------------------------------------------------
	@UsedByGodot
	public void load_hand_model(byte[] model) {
		Log.d(LOG_TAG, "load_hand_model(" + (model == null ? 0 : model.length) + " bytes)");
		if (model == null || model.length == 0) {
			return;
		}

		// MediaPipe needs a direct buffer.
		ByteBuffer buffer = ByteBuffer.allocateDirect(model.length);
		buffer.put(model);
		buffer.flip();

		try {
			handExecutor.execute(() -> {
				handModel = buffer;
				// A detector built from an earlier model is rebuilt on the next scan.
				closeHandDetector();
			});
		} catch (Exception e) {
			Log.e(LOG_TAG, "Could not load the hand model", e);
		}
	}

	// -------------------------------------------------------------------------
	// scan_hands
	// Called from GDScript via: _plugin_singleton.scan_hands(image_info_dict)
	//
	// Takes the same image dictionary as scan_face(). On success emits
	// hand_landmarks_ready with a HandScanResult dictionary; on failure, or
	// when no hands are found, emits hand_landmarks_failed with a ScanError
	// dictionary. Detection runs on the hand-detection thread; GodotPlugin.emitSignal
	// hands the signal over to Godot's render thread.
	// -------------------------------------------------------------------------
	@UsedByGodot
	public void scan_hands(Dictionary imageDict) {
		Log.d(LOG_TAG, "scan_hands() invoked");

		ImageInfo imageInfo = new ImageInfo(imageDict);
		if (imageInfo.getBuffer() == null || imageInfo.getWidth() <= 0 || imageInfo.getHeight() <= 0) {
			emitSignal(HAND_LANDMARKS_FAILED_SIGNAL,
					new ScanError(Code.INVALID_IMAGE, "Invalid image data").buildRawData());
			return;
		}

		try {
			handExecutor.execute(() -> detectHands(imageInfo));
		} catch (Exception e) {
			// The executor rejects work once the plugin has been destroyed.
			emitSignal(HAND_LANDMARKS_FAILED_SIGNAL,
					new ScanError(Code.INTERNAL_ERROR, "Hand detection unavailable: " + e.getMessage())
							.buildRawData());
		}
	}

	@Override
	public void onMainDestroy() {
		closeDetector();
		if (handExecutor instanceof ExecutorService) {
			// Close the detector on its own thread, after any queued scans.
			ExecutorService executorService = (ExecutorService) handExecutor;
			if (!executorService.isShutdown()) {
				executorService.execute(this::closeHandDetector);
				executorService.shutdown();
			}
		} else {
			closeHandDetector();
		}
	}

	// -------------------------------------------------------------------------
	// Private helpers
	// -------------------------------------------------------------------------

	/**
	 * Creates (or recreates) the FaceMeshDetector using the current maxFaces
	 * value.  Any previously open detector is closed first to release resources.
	 */
	private void initDetector() {
		closeDetector();
		FaceMeshDetectorOptions options = new FaceMeshDetectorOptions.Builder().build();
		faceMeshDetector = FaceMeshDetection.getClient(options);
		Log.d(LOG_TAG, "FaceMeshDetector initialised");
	}

	/**
	 * Runs on the hand-detection thread: (re)creates the detector when needed,
	 * detects hands in the image and emits the result.
	 */
	private void detectHands(ImageInfo imageInfo) {
		int wantedMaxHands = maxHands;
		if (handDetector != null && handDetectorMaxHands != wantedMaxHands) {
			closeHandDetector();
		}

		if (handDetector == null) {
			if (!classAvailable.test(HAND_LANDMARKER_CLASS)) {
				emitSignal(HAND_LANDMARKS_FAILED_SIGNAL,
						new ScanError(Code.INTERNAL_ERROR, HAND_LANDMARKS_NOT_EXPORTED).buildRawData());
				return;
			}
			if (handModel == null) {
				emitSignal(HAND_LANDMARKS_FAILED_SIGNAL,
						new ScanError(Code.INTERNAL_ERROR, HAND_MODEL_NOT_LOADED).buildRawData());
				return;
			}
			try {
				handDetector = handDetectorFactory.create(wantedMaxHands, handModel.duplicate());
				handDetectorMaxHands = wantedMaxHands;
				Log.d(LOG_TAG, "HandDetector initialised (max hands: " + wantedMaxHands + ")");
			} catch (Exception e) {
				Log.e(LOG_TAG, "Failed to initialise HandDetector", e);
				emitSignal(HAND_LANDMARKS_FAILED_SIGNAL,
						new ScanError(Code.INTERNAL_ERROR, "Hand landmarker failed to initialise: " + e.getMessage())
								.buildRawData());
				return;
			}
		}

		Bitmap bitmap;
		try {
			bitmap = createBitmap(imageInfo);
		} catch (Exception e) {
			// For example, a buffer smaller than width * height * 4 bytes.
			Log.e(LOG_TAG, "Error converting image for hand detection", e);
			emitSignal(HAND_LANDMARKS_FAILED_SIGNAL,
					new ScanError(Code.INVALID_IMAGE, e.getMessage()).buildRawData());
			return;
		}

		List<HandInfo> hands;
		try {
			hands = handDetector.detect(bitmap);
		} catch (Exception e) {
			Log.e(LOG_TAG, "Hand landmark detection failed", e);
			emitSignal(HAND_LANDMARKS_FAILED_SIGNAL,
					new ScanError(Code.SCANNER_FAILURE, e.getMessage()).buildRawData());
			return;
		}

		if (hands == null || hands.isEmpty()) {
			emitSignal(HAND_LANDMARKS_FAILED_SIGNAL,
					new ScanError(Code.NO_CODE_DETECTED, "No hands detected").buildRawData());
			return;
		}

		emitSignal(HAND_LANDMARKS_READY_SIGNAL, new HandScanResult(hands, imageInfo).buildRawData());
	}

	/** Closes and nulls the hand detector. Runs on the hand-detection thread. */
	private void closeHandDetector() {
		if (handDetector != null) {
			try {
				handDetector.close();
			} catch (Exception e) {
				Log.e(LOG_TAG, "Error closing HandDetector", e);
			}
			handDetector = null;
			Log.d(LOG_TAG, "HandDetector closed");
		}
	}

	/**
	 * Copies the RGBA8 pixels of {@code imageInfo} into an ARGB_8888 Bitmap.
	 *
	 * <p>Godot Image.get_data() with FORMAT_RGBA8 gives packed RGBA bytes.
	 * copyPixelsFromBuffer interprets the buffer as RGBA in the buffer's byte
	 * order, which matches Godot's FORMAT_RGBA8 layout directly.
	 */
	private static Bitmap createBitmap(ImageInfo imageInfo) {
		Bitmap bitmap = Bitmap.createBitmap(imageInfo.getWidth(), imageInfo.getHeight(), Bitmap.Config.ARGB_8888);
		bitmap.copyPixelsFromBuffer(ByteBuffer.wrap(imageInfo.getBuffer()));
		return bitmap;
	}

	/** Test hook: replaces the hand-detection thread, e.g. with a direct executor. */
	void setHandExecutor(Executor executor) {
		this.handExecutor = executor;
	}

	/** Test hook: decides whether an optional library's class is in the app. */
	void setClassAvailable(Predicate<String> predicate) {
		this.classAvailable = predicate;
	}

	private static boolean isClassPresent(String className) {
		try {
			Class.forName(className, false, VisionPlugin.class.getClassLoader());
			return true;
		} catch (ClassNotFoundException | LinkageError e) {
			return false;
		}
	}

	/** Test hook: replaces the factory that creates the hand detector. */
	void setHandDetectorFactory(HandDetector.Factory factory) {
		this.handDetectorFactory = factory;
	}

	/** Closes and nulls the current detector, suppressing any IOException. */
	private void closeDetector() {
		if (faceMeshDetector != null) {
			try {
				((Closeable) faceMeshDetector).close();
			} catch (java.io.IOException e) {
				Log.e(LOG_TAG, "Error closing FaceMeshDetector", e);
			}
			faceMeshDetector = null;
			Log.d(LOG_TAG, "FaceMeshDetector closed");
		}
	}
}
