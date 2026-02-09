import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

class TfliteService {
  Interpreter? _baseInterpreter;
  Interpreter? _hyperrealInterpreter;
  // Labels for Base Model: 0: AI, 1: Morphed, 2: Real
  final List<String> _baseLabels = ['AI', 'Morphed', 'Real'];
  // Labels for Hyperreal Model: 0: AI, 1: Real
  final List<String> _hyperrealLabels = ['AI', 'Real'];

  static final TfliteService _instance = TfliteService._internal();

  factory TfliteService() {
    return _instance;
  }

  TfliteService._internal();

  Future<void> loadModel() async {
    if (_baseInterpreter != null && _hyperrealInterpreter != null) return;
    try {
      if (_baseInterpreter == null) {
        _baseInterpreter = await Interpreter.fromAsset(
          'assets/model_fp32.tflite',
        );
        debugPrint('✅ Base Model loaded successfully');
      }

      if (_hyperrealInterpreter == null) {
        _hyperrealInterpreter = await Interpreter.fromAsset(
          'assets/hyperreal_fp32.tflite',
        );
        debugPrint('✅ Hyperreal Model loaded successfully');
      }

      // Inspect input shape for debug
      var inputTensor = _baseInterpreter!.getInputTensor(0);
      debugPrint(
        'ℹ️ Model Input Shape: ${inputTensor.shape}, Type: ${inputTensor.type}',
      );

      // Inspect output
      var outputTensor = _baseInterpreter!.getOutputTensor(0);
      debugPrint(
        'ℹ️ Model Output Shape: ${outputTensor.shape}, Type: ${outputTensor.type}',
      );
    } catch (e) {
      debugPrint('❌ Failed to load model: $e');
    }
  }

  Future<Map<String, dynamic>> classifyImage(String imagePath) async {
    await loadModel();

    if (_baseInterpreter == null) {
      return {'label': 'Error', 'confidence': 0.0};
    }

    try {
      // 1. Read image
      final imageData = File(imagePath).readAsBytesSync();
      final image = img.decodeImage(imageData);
      if (image == null) return {'label': 'Error', 'confidence': 0.0};

      // 2. Pre-check: Brightness Detection & Conditional Enhancement
      img.Image processedImage = image;
      double brightness = _calculateBrightness(image);
      debugPrint('💡 Image Brightness: ${brightness.toStringAsFixed(2)}');

      // "Do NOT over-enhance dark AI images"
      // If brightness is reasonable (> 40), enhance. If dark, stick to original.
      if (brightness > 40) {
        debugPrint('✨ Light conditions good. Applying enhancement...');
        // Mild contrast/brightness boost
        processedImage = img.adjustColor(
          image,
          contrast: 1.1, // +10% contrast
          brightness: 1.1, // +10% brightness
        );
      } else {
        debugPrint(
          '🌑 Image is dark/low-light. Skipping enhancement to preserve artifacts.',
        );
      }

      // 3. Get input dimensions from model
      var inputTensor = _baseInterpreter!.getInputTensor(0);
      var inputShape = inputTensor.shape;
      // Expected: [1, 224, 224, 3] typically
      int inputHeight = inputShape.length > 2 ? inputShape[1] : 224;
      int inputWidth = inputShape.length > 2 ? inputShape[2] : 224;

      // 4. Preprocess (Resume flow)
      // Use cubic interpolation to match Python PIL defaults (typically Bicubic)
      final imageResized = img.copyResize(
        processedImage, // Use processed image
        width: inputWidth,
        height: inputHeight,
        interpolation: img.Interpolation.cubic,
      );

      // Convert to standard float32 input [1, h, w, 3] with values [0, 255]
      // The model (EfficientNet via preprocess_input) expects [0, 255] input range
      // and handles normalization internally.
      var input = List.generate(
        1,
        (b) => List.generate(
          inputHeight,
          (y) => List.generate(inputWidth, (x) {
            var pixel = imageResized.getPixel(x, y);
            // DO NOT divide by 255.0
            return [pixel.r.toDouble(), pixel.g.toDouble(), pixel.b.toDouble()];
          }),
        ),
      );

      // Verify input sample
      if (input.isNotEmpty && input[0].isNotEmpty && input[0][0].isNotEmpty) {
        debugPrint('🔬 Input sample pixel: ${input[0][0][0]}');
      }

      // 6. Output buffer
      var outputTensor = _baseInterpreter!.getOutputTensor(0);
      var outputShape = outputTensor.shape;
      // Expected: [1, 3]
      var numClasses = outputShape.last;
      // Create output buffer (List<List<double>>)
      var output = List<List<double>>.filled(
        1,
        List<double>.filled(numClasses, 0.0),
      );

      // 7. Run inference
      _baseInterpreter!.run(input, output);

      // 8. Post-process
      List<double> probs = output[0];
      // Debug logits/probs
      debugPrint(
        '🧠 Raw probs: ${probs.map((e) => e.toStringAsFixed(3)).toList()}',
      );

      // Find max
      double maxScore = -1.0;
      int maxIndex = -1;
      for (int i = 0; i < probs.length; i++) {
        if (probs[i] > maxScore) {
          maxScore = probs[i];
          maxIndex = i;
        }
      }

      String label = (maxIndex >= 0 && maxIndex < _baseLabels.length)
          ? _baseLabels[maxIndex]
          : 'Unknown';

      // Confidence Guard: Avoid "always AI" UX if low confidence
      if (maxScore < 0.6) {
        // Optionally handle uncertain cases, or just log widely
        debugPrint('⚠️ Low confidence result ($maxScore). Kept as $label');
      }

      // Check with Hyperreal model if result is "Real"
      if (label == 'Real' && _hyperrealInterpreter != null) {
        debugPrint(
          '🔍 Result is "Real", cross-checking with Hyperreal model...',
        );

        // Verify Hyperreal model input shape (assuming same preprocessing/dimensions but verification is safe)
        var hrInputTensor = _hyperrealInterpreter!.getInputTensor(0);
        var hrInputShape = hrInputTensor.shape;
        int hrInputHeight = hrInputShape.length > 2 ? hrInputShape[1] : 224;
        int hrInputWidth = hrInputShape.length > 2 ? hrInputShape[2] : 224;

        // If dimensions differ, we need to resize again.
        // Assuming likely same dimensions 224x224.
        var hrInput = input;
        if (hrInputHeight != inputHeight || hrInputWidth != inputWidth) {
          debugPrint(
            '⚠️ Resizing for Hyperreal model ($hrInputWidth x $hrInputHeight)',
          );
          final hrImageResized = img.copyResize(
            image,
            width: hrInputWidth,
            height: hrInputHeight,
            interpolation: img.Interpolation.cubic,
          );
          hrInput = List.generate(
            1,
            (b) => List.generate(
              hrInputHeight,
              (y) => List.generate(hrInputWidth, (x) {
                var pixel = hrImageResized.getPixel(x, y);
                return [
                  pixel.r.toDouble(),
                  pixel.g.toDouble(),
                  pixel.b.toDouble(),
                ];
              }),
            ),
          );
        }

        // Hyperreal output buffer
        var hrOutputTensor = _hyperrealInterpreter!.getOutputTensor(0);
        var hrNumClasses = hrOutputTensor.shape.last;
        var hrOutput = List<List<double>>.filled(
          1,
          List<double>.filled(hrNumClasses, 0.0),
        );

        _hyperrealInterpreter!.run(hrInput, hrOutput);

        List<double> hrProbs = hrOutput[0];
        debugPrint(
          '🧠 Hyperreal probs: ${hrProbs.map((e) => e.toStringAsFixed(3)).toList()}',
        );

        double hrMaxScore = -1.0;
        int hrMaxIndex = -1;
        for (int i = 0; i < hrProbs.length; i++) {
          if (hrProbs[i] > hrMaxScore) {
            hrMaxScore = hrProbs[i];
            hrMaxIndex = i;
          }
        }

        String hrLabel =
            (hrMaxIndex >= 0 && hrMaxIndex < _hyperrealLabels.length)
            ? _hyperrealLabels[hrMaxIndex]
            : 'Unknown';

        // Override logic based on test_hyper.py:
        // Threshold: 0.70. If confidence < 0.70, treat as 'INCONCLUSIVE' -> 'AI'.
        // If >= 0.70, trust the label.
        const double hyperConfidenceThreshold = 0.70;

        if (hrMaxScore < hyperConfidenceThreshold) {
          debugPrint(
            '⚠️ Hyperreal model INCONCLUSIVE (Conf: ${hrMaxScore.toStringAsFixed(3)} < $hyperConfidenceThreshold). Defaulting to AI.',
          );
          label = 'AI';
          maxScore = hrMaxScore;
          probs = hrProbs;
        } else if (hrLabel == 'AI') {
          debugPrint(
            '⚠️ Hyperreal model detected AI! Overriding Base "Real" result.',
          );
          label = 'AI';
          maxScore = hrMaxScore;
          probs = hrProbs;
        } else if (hrLabel == 'Real') {
          debugPrint('✅ Hyperreal model confirms result: Real');
          // Update confidence to the second model's confidence
          maxScore = hrMaxScore;
          probs = hrProbs;
        }
      }

      debugPrint('🏷️ Final Classification Result: $label ($maxScore)');

      return {'label': label, 'confidence': maxScore, 'probs': probs};
    } catch (e) {
      debugPrint('❌ inference error: $e');
      return {'label': 'Error', 'confidence': 0.0};
    }
  }

  void close() {
    _baseInterpreter?.close();
    _baseInterpreter = null;
    _hyperrealInterpreter?.close();
    _hyperrealInterpreter = null;
  }

  /// Calculates average brightness (0-255)
  double _calculateBrightness(img.Image image) {
    // Resize to small thumbnail for speed (e.g., 64x64)
    // Grayscale conversion logic
    final thumb = img.copyResize(image, width: 64);
    final grayscale = img.grayscale(thumb);

    double totalIntensity = 0;
    int count = 0;

    for (var y = 0; y < grayscale.height; y++) {
      for (var x = 0; x < grayscale.width; x++) {
        final pixel = grayscale.getPixel(x, y);
        // In grayscale, r=g=b=luminance
        totalIntensity += pixel.r;
        count++;
      }
    }

    if (count == 0) return 0.0;
    return totalIntensity / count;
  }
}
