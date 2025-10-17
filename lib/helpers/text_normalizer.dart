/// Global text normalization helper to convert text to title case
/// and avoid duplicate words when filtering
class TextNormalizer {
  /// Convert text to title case (first letter of each word uppercase)
  /// This helps avoid duplicates like "phones", "Phones", "PHONES"
  static String toTitleCase(String text) {
    if (text.isEmpty) return text;

    // Split by spaces and capitalize each word
    final words = text.toLowerCase().trim().split(RegExp(r'\s+'));
    final titleCaseWords = words.map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1);
    }).toList();

    return titleCaseWords.join(' ');
  }

  /// Normalize text for storage (title case)
  static String normalizeForStorage(String text) {
    return toTitleCase(text);
  }

  /// Normalize text for display (title case)
  static String normalizeForDisplay(String text) {
    return toTitleCase(text);
  }

  /// Normalize text for comparison (title case)
  static String normalizeForComparison(String text) {
    return toTitleCase(text);
  }

  /// Check if two texts are equal after normalization
  static bool areEqual(String text1, String text2) {
    return normalizeForComparison(text1) == normalizeForComparison(text2);
  }
}
