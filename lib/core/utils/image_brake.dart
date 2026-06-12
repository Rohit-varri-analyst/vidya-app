import 'dart:typed_data';
import 'package:image/image.dart' as img;
import '../constants/constants.dart';

/// ImageBrake processes camera and gallery inputs locally to minimize size
/// before network transmissions.
class ImageBrake {
  /// Compresses input image bytes to a grayscale JPEG format under 25KB,
  /// downscaling if the dimensions exceed 800px.
  static Uint8List compressToGrayscaleJpg(Uint8List originalBytes) {
    // 1. Decode original image bytes
    img.Image? decoded = img.decodeImage(originalBytes);
    if (decoded == null) {
      throw Exception('Invalid image data: Could not decode bytes.');
    }

    img.Image processed = decoded;

    // 2. Downscale the image if any dimension exceeds 800px
    const double limit = VidyaLimits.maxImageWidthPx;
    if (processed.width > limit || processed.height > limit) {
      if (processed.width > processed.height) {
        processed = img.copyResize(processed, width: limit.toInt());
      } else {
        processed = img.copyResize(processed, height: limit.toInt());
      }
    }

    // 3. Force Grayscale Compression
    processed = img.grayscale(processed);

    // 4. Iteratively reduce JPEG encoding quality to fit within the 25KB budget
    int quality = 70; // Start with decent compression
    Uint8List compressedBytes;

    do {
      compressedBytes = Uint8List.fromList(img.encodeJpg(processed, quality: quality));
      
      // Stop if payload fits within constraints or we reach minimum acceptable quality
      if (compressedBytes.length <= VidyaLimits.maxImagePayloadBytes || quality <= 10) {
        break;
      }
      
      quality -= 10; // Progressively scale down quality
    } while (quality > 0);

    return compressedBytes;
  }
}
