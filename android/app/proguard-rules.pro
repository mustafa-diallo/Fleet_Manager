# ML Kit : seul l'alphabet latin est embarqué. Le greffon mentionne les autres
# écritures sans les fournir ; on évite que R8 interrompe la compilation.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
