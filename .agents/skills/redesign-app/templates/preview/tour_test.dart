import 'package:flutter_test/flutter_test.dart';

import 'data.dart';
import 'tour.dart';

/// The full walk in Arabic light; the other segments repeat the main screens.
void main() => runTour((tour, lang, dark) async {
  // final full = lang == 'ar' && !dark;
  // await tour.root(const HomeScreen());
  // await tour.scroll(600);
  // await tour.open(const DetailsScreen(id: 1));
  // if (full) await tour.tap(find.text(tr('احجز', 'Book')));
  // await tour.back();
});
