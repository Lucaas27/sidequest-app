import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sidequest/core/theme/app_colors.dart';

void main() {
  test('Cobalt v2 tokens match the prototype values', () {
    expect(AppColors.paper, const Color(0xFFFAF5EC));
    expect(AppColors.ink, const Color(0xFF272222));
    expect(AppColors.inkSoft, const Color(0xFF5B5148));
    expect(AppColors.hero, const Color(0xFF2F3ED1));
    expect(AppColors.lavender, const Color(0xFFE3E7FF));
    expect(AppColors.selectedTint, const Color(0xFFD7DFFF));
    expect(AppColors.peach, const Color(0xFFFFDFCE));
    expect(AppColors.sand, const Color(0xFFEEE6D9));
    expect(AppColors.tangerine, const Color(0xFFFF7846));
  });
}
