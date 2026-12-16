import 'dart:async';
import 'package:flutter/material.dart';
import '../controllers/costume_controller.dart';
import '../models/category_model.dart';
import '../models/costume_model.dart';

class CostumeProvider extends ChangeNotifier {
  final CostumeController _controller;

  List<CostumeModel> _costumes = [];
  List<CategoryModel> _categories = [];
  List<String> _favoriteCostumeIds = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Filter state
  String _searchQuery = '';
  String _selectedCategoryId = 'all';
  String? _selectedSize;
  double? _maxPrice;
  bool _onlyAvailable = false;

  StreamSubscription? _costumesSubscription;

  CostumeProvider({CostumeController? controller})
      : _controller = controller ?? CostumeController() {
    _categories = _controller.getStandardCategories();
    _loadFavorites();
    _initSubscription();
  }

  List<CostumeModel> get allCostumes => _costumes;
  List<CategoryModel> get categories => _categories;
  List<String> get favoriteCostumeIds => _favoriteCostumeIds;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;
  String get selectedCategoryId => _selectedCategoryId;
  String? get selectedSize => _selectedSize;
  double? get maxPrice => _maxPrice;
  bool get onlyAvailable => _onlyAvailable;

  /// Filtered list based on active filters
  List<CostumeModel> get filteredCostumes {
    return _controller.filterCostumes(
      source: _costumes,
      query: _searchQuery,
      categoryId: _selectedCategoryId,
      size: _selectedSize,
      maxPrice: _maxPrice,
      onlyAvailable: _onlyAvailable,
    );
  }

  List<CostumeModel> get favoriteCostumes {
    return _costumes
        .where((c) => _favoriteCostumeIds.contains(c.costumeId))
        .toList();
  }

  void _initSubscription() {
    _isLoading = true;
    notifyListeners();

    _costumesSubscription = _controller.streamActiveCostumes().listen((data) {
      _costumes = data;
      _isLoading = false;
      notifyListeners();
    }, onError: (err) {
      _errorMessage = err.toString();
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> _loadFavorites() async {
    _favoriteCostumeIds = await _controller.getFavoriteIds();
    notifyListeners();
  }

  bool isFavorite(String costumeId) {
    return _favoriteCostumeIds.contains(costumeId);
  }

  Future<void> toggleFavorite(String costumeId) async {
    final isFav = await _controller.toggleFavorite(costumeId);
    if (isFav) {
      if (!_favoriteCostumeIds.contains(costumeId)) {
        _favoriteCostumeIds.add(costumeId);
      }
    } else {
      _favoriteCostumeIds.remove(costumeId);
    }
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(String categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void setFilterCriteria({
    String? size,
    double? maxPrice,
    bool? onlyAvailable,
  }) {
    if (size != null) _selectedSize = size;
    if (maxPrice != null) _maxPrice = maxPrice;
    if (onlyAvailable != null) _onlyAvailable = onlyAvailable;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = '';
    _selectedCategoryId = 'all';
    _selectedSize = null;
    _maxPrice = null;
    _onlyAvailable = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _costumesSubscription?.cancel();
    super.dispose();
  }
}
