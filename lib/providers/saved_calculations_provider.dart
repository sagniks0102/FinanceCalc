import 'package:flutter/foundation.dart';
import '../models/saved_calculation.dart';
import '../utils/database_helper.dart';

class SavedCalculationsProvider with ChangeNotifier {
  List<SavedCalculation> _calculations = [];
  bool _isLoading = false;

  List<SavedCalculation> get calculations => _calculations;
  bool get isLoading => _isLoading;

  SavedCalculationsProvider() {
    loadCalculations();
  }

  Future<void> loadCalculations() async {
    _isLoading = true;
    notifyListeners();

    _calculations = await DatabaseHelper.instance.getCalculations();
    
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addCalculation(SavedCalculation calculation) async {
    await DatabaseHelper.instance.insertCalculation(calculation);
    await loadCalculations();
  }

  Future<void> deleteCalculation(int id) async {
    await DatabaseHelper.instance.deleteCalculation(id);
    await loadCalculations();
  }
}
