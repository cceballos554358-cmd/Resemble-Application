import 'package:shared_preferences/shared_preferences.dart';
import '../models/category_model.dart';
import '../models/costume_model.dart';
import '../repositories/costume_repository.dart';
import '../utils/constants.dart';

class CostumeController {
  final CostumeRepository _costumeRepository;

  CostumeController({CostumeRepository? costumeRepository})
      : _costumeRepository = costumeRepository ?? CostumeRepository();

  Stream<List<CostumeModel>> streamActiveCostumes() {
    return _costumeRepository.streamActiveCostumes();
  }

  Future<CostumeModel?> getCostumeDetails(String costumeId) async {
    return await _costumeRepository.getCostumeById(costumeId);
  }

  /// Search and filter costumes in-memory or from list
  List<CostumeModel> filterCostumes({
    required List<CostumeModel> source,
    String query = '',
    String? categoryId,
    String? size,
    double? maxPrice,
    bool onlyAvailable = false,
  }) {
    return source.where((costume) {
      // Query filter
      if (query.trim().isNotEmpty) {
        final q = query.trim().toLowerCase();
        final matchesName = costume.costumeName.toLowerCase().contains(q);
        final matchesDesc = costume.description.toLowerCase().contains(q);
        if (!matchesName && !matchesDesc) return false;
      }

      // Category filter
      if (categoryId != null && categoryId.isNotEmpty && categoryId != 'all') {
        if (costume.categoryId != categoryId) return false;
      }

      // Size filter
      if (size != null && size.isNotEmpty && size != 'all') {
        if (!costume.availableSizes.contains(size)) return false;
      }

      // Price filter
      if (maxPrice != null && maxPrice > 0) {
        if (costume.rentalPrice > maxPrice) return false;
      }

      // Availability filter
      if (onlyAvailable && !costume.isAvailable) {
        return false;
      }

      return true;
    }).toList();
  }

  /// Default categories matching Figma design themes
  List<CategoryModel> getStandardCategories() {
    return [
      CategoryModel(
        categoryId: 'all',
        categoryName: 'All Costumes',
        description: 'Browse complete wardrobe',
        iconName: 'grid_view_rounded',
      ),
      CategoryModel(
        categoryId: 'anime_cosplay',
        categoryName: 'Anime & Cosplay',
        description: 'Iconic anime and manga characters',
        iconName: 'theater_masks_rounded',
      ),
      CategoryModel(
        categoryId: 'historical',
        categoryName: 'Historical & Victorian',
        description: 'Timeless eras, royalty, and vintage',
        iconName: 'auto_awesome_rounded',
      ),
      CategoryModel(
        categoryId: 'fantasy_scifi',
        categoryName: 'Fantasy & Sci-Fi',
        description: 'Mythical beings, knights, and futurism',
        iconName: 'flare_rounded',
      ),
      CategoryModel(
        categoryId: 'superheroes',
        categoryName: 'Superheroes',
        description: 'Capes, armor, and heroic figures',
        iconName: 'shield_rounded',
      ),
      CategoryModel(
        categoryId: 'cultural',
        categoryName: 'Cultural & Traditional',
        description: 'Authentic heritage and regional garments',
        iconName: 'palette_rounded',
      ),
      CategoryModel(
        categoryId: 'halloween',
        categoryName: 'Halloween & Horror',
        description: 'Spooky, supernatural, and festive',
        iconName: 'celebration_rounded',
      ),
    ];
  }

  /// Favorites management
  Future<List<String>> getFavoriteIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(AppConstants.prefFavoriteCostumeIds) ?? [];
  }

  Future<bool> toggleFavorite(String costumeId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(AppConstants.prefFavoriteCostumeIds) ?? [];
    bool isNowFav;
    if (list.contains(costumeId)) {
      list.remove(costumeId);
      isNowFav = false;
    } else {
      list.add(costumeId);
      isNowFav = true;
    }
    await prefs.setStringList(AppConstants.prefFavoriteCostumeIds, list);
    return isNowFav;
  }
}
