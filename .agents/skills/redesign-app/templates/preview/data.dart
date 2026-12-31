import 'package:<pkg>/src/config/language/languages.dart';

/// What the fake server answers with. The runner sets it before each shot.
enum PreviewState { full, empty, error }

PreviewState previewState = PreviewState.full;
bool get isEmpty => previewState == PreviewState.empty;

/// Server texts follow the app language, like the real API.
String tr(String ar, String en) =>
    Languages.currentLanguage == Languages.arabic ? ar : en;

/// The signed-in user, in the shape `UserModel.fromJson` expects.
final Map<String, dynamic> user = {
  'id': 7,
  'name': 'سارة أحمد',
  'full_name': 'سارة أحمد',
  'image': 'https://x/p1.png',
  'phone': '500000001',
  'country_code': '966',
  'full_phone': '966500000001',
  'email': 'demo@example.com',
  'token': 't',
};

/// Paginated list in the shape this API uses.
Map<String, dynamic> page(List<Object?> items) => {
  'data': isEmpty ? <Object?>[] : items,
  'pagination': {
    'total_items': isEmpty ? 0 : items.length,
    'per_page': 15,
    'current_page': 1,
    'total_pages': 1,
  },
};

/// `data` of the response for a request. Copy the shapes from the models'
/// `fromJson` or the Postman examples. Null is reported as MISSING at the end
/// of the run: add every path until nothing is missing.
dynamic fake(String path, String method, Map<String, dynamic> query) {
  if (method != 'GET') return <String, dynamic>{};
  return switch (path) {
    // 'home' => {'banners': [], 'categories': []},
    // 'notifications' => page([...]),
    _ => null,
  };
}
