//
// © 2026-present https://github.com/cengiz-pz
//

package android.graphics;

import java.nio.Buffer;

/**
 * Bitmap stub - stands in for the real Android Bitmap in JVM unit tests.
 * {@code createBitmap} returns a live (non-null) stub instance so that the
 * production code path that calls {@code copyPixelsFromBuffer} does not NPE.
 */
public class Bitmap {

	public enum Config { ARGB_8888, RGB_565, ALPHA_8
	}

	private final int width;
	private final int height;

	private Bitmap(int width, int height) {
		this.width = width;
		this.height = height;
	}

	// -- Factory ------------------------------------------------------------

	public static Bitmap createBitmap(int width, int height, Config config) {
		return new Bitmap(width, height);
	}

	// -- Stub methods -------------------------------------------------------

	/** No-op - the buffer is ignored in tests; the bitmap data is irrelevant. */
	public void copyPixelsFromBuffer(Buffer src) {
		// Like the real Bitmap (4 bytes per ARGB_8888 pixel), reject a buffer that is too small.
		if (src.remaining() < width * height * 4) {
			throw new RuntimeException("Buffer not large enough for pixels");
		}
	}

	public int getWidth() {
		return width;
	}

	public int getHeight() {
		return height;
	}
}
