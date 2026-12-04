# Decima uses ONNX Runtime through JNI. R8 cannot infer these references.
# Required when Android release minification/resource shrinking is enabled.
-keep class ai.onnxruntime.** { *; }
-keepclassmembers class ai.onnxruntime.** { *; }
-dontwarn ai.onnxruntime.**
