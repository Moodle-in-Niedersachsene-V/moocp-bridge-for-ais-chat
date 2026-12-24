/// A failure the teacher (and the AI) gets to read, in German.
class AisException implements Exception {
  const AisException(this.message);
  final String message;
  @override
  String toString() => message;
}
