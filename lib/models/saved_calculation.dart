class SavedCalculation {
  final int? id;
  final String title;
  final String type; // e.g., 'SIP', 'EMI'
  final String inputsJson; // Store raw inputs as JSON string
  final String resultSummary; // Quick summary like "Invested: ₹1.2L | Returns: ₹2.4L"
  final DateTime date;

  SavedCalculation({
    this.id,
    required this.title,
    required this.type,
    required this.inputsJson,
    required this.resultSummary,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'type': type,
      'inputsJson': inputsJson,
      'resultSummary': resultSummary,
      'date': date.toIso8601String(),
    };
  }

  factory SavedCalculation.fromMap(Map<String, dynamic> map) {
    return SavedCalculation(
      id: map['id'],
      title: map['title'],
      type: map['type'],
      inputsJson: map['inputsJson'],
      resultSummary: map['resultSummary'],
      date: DateTime.parse(map['date']),
    );
  }
}
