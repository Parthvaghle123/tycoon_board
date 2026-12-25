import 'package:material_ui/material_ui.dart';

import '../../domain/city_group.dart';

/// Light (price strip) and dark (name) shade of each city group.
const cityGroupColors = {
  CityGroup.lime: (Color(0xFF9CC552), Color(0xFF6FA02A)),
  CityGroup.blue: (Color(0xFF63B1F5), Color(0xFF2F83DF)),
  CityGroup.maroon: (Color(0xFFCB4575), Color(0xFF8E1F48)),
  CityGroup.amber: (Color(0xFFFBC04E), Color(0xFFEC9A22)),
  CityGroup.green: (Color(0xFF4DBE87), Color(0xFF237548)),
  CityGroup.brown: (Color(0xFFC4854E), Color(0xFF7B4417)),
  CityGroup.purple: (Color(0xFF8455E6), Color(0xFF4B1DA8)),
  CityGroup.utility: (Color(0xFF4FC3C7), Color(0xFF1B7480)),
  CityGroup.red: (Color(0xFFF27A66), Color(0xFFDD3B27)),
};
