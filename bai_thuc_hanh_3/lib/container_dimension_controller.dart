import 'package:flutter/foundation.dart';

class ContainerDimensionController extends ChangeNotifier {
  double _radius = 50.0;
  String? _errorText;

  double get radius => _radius;
  String? get errorText => _errorText;

  void updateRadius(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      _errorText = 'Vui lòng nhập bán kính từ 10 đến 200';
      notifyListeners();
      return;
    }

    final newRadius = double.tryParse(trimmed);
    if (newRadius == null || newRadius < 10 || newRadius > 200) {
      _errorText = 'Bán kính phải nằm trong khoảng 10 đến 200 pixel';
      notifyListeners();
      return;
    }

    _radius = newRadius;
    _errorText = null;
    notifyListeners();
  }
}