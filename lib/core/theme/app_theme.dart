import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_icons.dart';

/// Rayons et ombre partagés par les composants.
abstract final class AppFormes {
  static const double rayonCarte = 12;
  static const double rayonChamp = 10;
  static const List<BoxShadow> ombre = [
    BoxShadow(color: Color(0x0A142B4A), blurRadius: 12, offset: Offset(0, 3)),
  ];
}

abstract final class AppTheme {
  static ThemeData clair() {
    const schema = ColorScheme.light(
      primary: AppColors.bleu,
      onPrimary: Colors.white,
      primaryContainer: AppColors.bleuPale,
      onPrimaryContainer: AppColors.marine,
      secondary: AppColors.orange,
      onSecondary: AppColors.marine,
      surface: AppColors.carte,
      onSurface: AppColors.texte,
      onSurfaceVariant: AppColors.texteSecondaire,
      error: AppColors.rouge,
      onError: Colors.white,
      outline: AppColors.bordure,
      outlineVariant: AppColors.bordure,
    );

    final formeBouton = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppFormes.rayonChamp),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: schema,
      fontFamily: 'Manrope',
      scaffoldBackgroundColor: AppColors.fond,
      textTheme: _textes,
      splashFactory: InkSparkle.splashFactory,
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(AppIcons.retour, size: 22),
        closeButtonIconBuilder: (_) => const Icon(AppIcons.fermer, size: 22),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.fond,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.texte,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        shadowColor: AppColors.bordure,
        centerTitle: false,
        titleSpacing: 20,
        titleTextStyle: TextStyle(
          fontFamily: 'Manrope',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.texte,
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.bordure, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 50),
          shape: formeBouton,
          textStyle: _textes.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 50),
          shape: formeBouton,
          foregroundColor: AppColors.texte,
          backgroundColor: AppColors.carte,
          side: const BorderSide(color: AppColors.bordure),
          textStyle: _textes.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.bleu,
          shape: formeBouton,
          textStyle: _textes.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.carte,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        hintStyle: const TextStyle(color: AppColors.texteSecondaire),
        errorMaxLines: 3,
        border: _bordChamp(AppColors.bordure),
        enabledBorder: _bordChamp(AppColors.bordure),
        focusedBorder: _bordChamp(AppColors.bleu, 1.6),
        errorBorder: _bordChamp(AppColors.rouge),
        focusedErrorBorder: _bordChamp(AppColors.rouge, 1.6),
        disabledBorder: _bordChamp(AppColors.bordure),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.carte,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.bordure,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.carte,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: _textes.titleLarge,
        contentTextStyle: _textes.bodyMedium?.copyWith(color: AppColors.texteSecondaire),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.marine,
        contentTextStyle: _textes.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppFormes.rayonChamp)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
      ),
    );
  }

  static OutlineInputBorder _bordChamp(Color couleur, [double largeur = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppFormes.rayonChamp),
      borderSide: BorderSide(color: couleur, width: largeur),
    );
  }

  /// La police est fixée ici aussi : les styles donnés aux boutons, dialogues et
  /// messages n'héritent pas de `fontFamily`.
  static final TextTheme _textes = const TextTheme(
    displaySmall: TextStyle(
      fontSize: 34,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      height: 1.1,
      color: AppColors.texte,
    ),
    headlineSmall: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.4,
      height: 1.2,
      color: AppColors.texte,
    ),
    titleLarge: TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
      color: AppColors.texte,
    ),
    titleMedium: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.texte),
    titleSmall: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.texte),
    bodyLarge: TextStyle(fontSize: 15.5, height: 1.45, color: AppColors.texte),
    bodyMedium: TextStyle(fontSize: 14, height: 1.45, color: AppColors.texte),
    bodySmall: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.texteSecondaire),
    labelLarge: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
    labelMedium: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
    labelSmall: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
  ).apply(fontFamily: 'Manrope');
}
