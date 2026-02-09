import tensorflow as tf
import numpy as np
from PIL import Image

# ============================
# CONFIG
# ============================
TFLITE_MODEL_PATH = r"C:\Users\adilr\Pictures\project\exported_hyperreal_model\hyperreal_fp32.tflite"
IMAGE_PATH = r"C:\Users\adilr\Desktop\morph.jpg"  # change image here

IMG_SIZE = 224

# ⚠️ MUST match training folder order (alphabetical)
# 0 -> hyperreal_ai
# 1 -> real
CLASS_NAMES = ["hyperreal_ai", "real"]

CONFIDENCE_THRESHOLD = 0.70

# ============================
# LOAD MODEL
# ============================
interpreter = tf.lite.Interpreter(model_path=TFLITE_MODEL_PATH)
interpreter.allocate_tensors()

input_details = interpreter.get_input_details()
output_details = interpreter.get_output_details()

# ============================
# LOAD IMAGE
# ============================
img = Image.open(IMAGE_PATH).convert("RGB")
img = img.resize((IMG_SIZE, IMG_SIZE))
img = np.array(img).astype(np.float32)

# ❌ DO NOT normalize (matches training)
img = np.expand_dims(img, axis=0)

# ============================
# INFERENCE
# ============================
interpreter.set_tensor(input_details[0]["index"], img)
interpreter.invoke()

output = interpreter.get_tensor(output_details[0]["index"])[0]

pred_index = int(np.argmax(output))
confidence = float(output[pred_index])
label = CLASS_NAMES[pred_index]

# ============================
# DECISION LOGIC
# ============================
if confidence < CONFIDENCE_THRESHOLD:
    final_verdict = "INCONCLUSIVE"
else:
    final_verdict = label.upper()

# ============================
# OUTPUT
# ============================
print("\n🧠 Hyper‑Real Model Test Result")
print("--------------------------------")
print(f"Raw output   : {output}")
print(f"Prediction   : {label}")
print(f"Confidence   : {confidence:.3f}")
print(f"Final verdict: {final_verdict}")
