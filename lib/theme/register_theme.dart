import 'package:flutter/material.dart';

/// Available themes: System + 6 handcrafted themes with distinct materials.
enum RegisterThemeId {
  system('system', 'System', 'Follows device light/dark', Color(0xFF284D7A)),
  archivalPaper(
    'archival_paper',
    'Archival Paper',
    'Dot-grid cream paper · Ink stamps',
    Color(0xFFF7F2E8),
  ),
  archivalDark(
    'archival_dark',
    'Archival Dark',
    'Charcoal dot-grid · Warm ink on dark',
    Color(0xFF141311),
  ),
  maroonFolio(
    'maroon_folio',
    'Maroon Folio',
    'Warm maroon paper · Ruled lines · Serif',
    Color(0xFF4B1D28),
  ),
  militaryLog(
    'military_log',
    'Military Log',
    'Olive green & gunmetal grey · Tactical',
    Color(0xFF323832),
  ),
  saddleLeather(
    'saddle_leather',
    'Saddle Leather',
    'Cognac brown · Stitched leather keys',
    Color(0xFF2E1D13),
  ),
  brushedSteel(
    'brushed_steel',
    'Brushed Steel',
    'Metal plate chassis · Rivets & bevels',
    Color(0xFF272B31),
  );

  const RegisterThemeId(this.id, this.label, this.description, this.swatchColor);
  final String id;
  final String label;
  final String description;
  final Color swatchColor;

  static RegisterThemeId fromId(String? id) {
    // Map legacy theme IDs gracefully to the new curated set.
    return switch (id) {
      'paper_light' => RegisterThemeId.archivalPaper,
      'ledger_dark' => RegisterThemeId.archivalDark,
      'rose' => RegisterThemeId.maroonFolio,
      'cocoa' => RegisterThemeId.saddleLeather,
      'matcha_mint' => RegisterThemeId.militaryLog,
      'neon_blue' || 'midnight_plum' => RegisterThemeId.brushedSteel,
      _ => RegisterThemeId.values.firstWhere(
          (e) => e.id == id,
          orElse: () => RegisterThemeId.system,
        ),
    };
  }
}

enum RegisterSurfacePattern {
  dotGrid,
  ruledLines,
  tacticalHatch,
  leatherGrain,
  brushedMetal,
}

/// Visual material & copy personality for each Register theme.
class RegisterThemeSpec extends ThemeExtension<RegisterThemeSpec> {
  const RegisterThemeSpec({
    required this.pattern,
    required this.borderColor,
    required this.cardRadius,
    required this.buttonRadius,
    required this.tabRadius,
    required this.borderWidth,
    required this.useSerifDisplay,
    required this.useMonoDisplay,
    required this.useStitchedBorder,
    required this.useCornerRivets,
    required this.useMetallicBevel,
    required this.eyebrowAll,
    required this.eyebrowAcc,
    required this.todayStamp,
    required this.addLabel,
    required this.spendLabel,
    required this.emptyIcon,
  });

  final RegisterSurfacePattern pattern;
  final Color borderColor;
  final double cardRadius;
  final double buttonRadius;
  final double tabRadius;
  final double borderWidth;
  final bool useSerifDisplay;
  final bool useMonoDisplay;
  final bool useStitchedBorder;
  final bool useCornerRivets;
  final bool useMetallicBevel;
  final String eyebrowAll;
  final String eyebrowAcc;
  final String todayStamp;
  final String addLabel;
  final String spendLabel;
  final IconData emptyIcon;

  static const archivalPaper = RegisterThemeSpec(
    pattern: RegisterSurfacePattern.dotGrid,
    borderColor: Color(0xFF1E1A16),
    cardRadius: 14,
    buttonRadius: 12,
    tabRadius: 10,
    borderWidth: 1.5,
    useSerifDisplay: false,
    useMonoDisplay: false,
    useStitchedBorder: false,
    useCornerRivets: false,
    useMetallicBevel: false,
    eyebrowAll: 'REGISTER · TOTAL REMAINING',
    eyebrowAcc: 'LEDGER',
    todayStamp: 'TODAY',
    addLabel: 'Add',
    spendLabel: 'Spend',
    emptyIcon: Icons.menu_book_rounded,
  );

  static const archivalDark = RegisterThemeSpec(
    pattern: RegisterSurfacePattern.dotGrid,
    borderColor: Color(0xFF474038),
    cardRadius: 14,
    buttonRadius: 12,
    tabRadius: 10,
    borderWidth: 1.5,
    useSerifDisplay: false,
    useMonoDisplay: false,
    useStitchedBorder: false,
    useCornerRivets: false,
    useMetallicBevel: false,
    eyebrowAll: 'REGISTER · TOTAL REMAINING',
    eyebrowAcc: 'LEDGER',
    todayStamp: 'TODAY',
    addLabel: 'Add',
    spendLabel: 'Spend',
    emptyIcon: Icons.menu_book_rounded,
  );

  static const maroonFolio = RegisterThemeSpec(
    pattern: RegisterSurfacePattern.ruledLines,
    borderColor: Color(0xFF934B5B),
    cardRadius: 14,
    buttonRadius: 12,
    tabRadius: 10,
    borderWidth: 1.5,
    useSerifDisplay: true,
    useMonoDisplay: false,
    useStitchedBorder: false,
    useCornerRivets: false,
    useMetallicBevel: false,
    eyebrowAll: 'FOLIO · TREASURY BALANCE',
    eyebrowAcc: 'FOLIO',
    todayStamp: 'CURRENT',
    addLabel: 'Credit',
    spendLabel: 'Debit',
    emptyIcon: Icons.history_edu_rounded,
  );

  static const militaryLog = RegisterThemeSpec(
    pattern: RegisterSurfacePattern.tacticalHatch,
    borderColor: Color(0xFF636E5F),
    cardRadius: 6,
    buttonRadius: 5,
    tabRadius: 4,
    borderWidth: 1.5,
    useSerifDisplay: false,
    useMonoDisplay: true,
    useStitchedBorder: false,
    useCornerRivets: false,
    useMetallicBevel: false,
    eyebrowAll: 'FIELD LOG // TOTAL FUNDS',
    eyebrowAcc: 'SECTOR',
    todayStamp: 'ACTIVE',
    addLabel: 'LOG IN',
    spendLabel: 'EXPEND',
    emptyIcon: Icons.shield_outlined,
  );

  static const saddleLeather = RegisterThemeSpec(
    pattern: RegisterSurfacePattern.leatherGrain,
    borderColor: Color(0xFF6E4A35),
    cardRadius: 14,
    buttonRadius: 12,
    tabRadius: 10,
    borderWidth: 1.5,
    useSerifDisplay: true,
    useMonoDisplay: false,
    useStitchedBorder: true,
    useCornerRivets: false,
    useMetallicBevel: false,
    eyebrowAll: 'SADDLEBOUND · POCKET',
    eyebrowAcc: 'POUCH',
    todayStamp: 'TODAY',
    addLabel: 'Deposit',
    spendLabel: 'Outlay',
    emptyIcon: Icons.work_outline_rounded,
  );

  static const brushedSteel = RegisterThemeSpec(
    pattern: RegisterSurfacePattern.brushedMetal,
    borderColor: Color(0xFF66707E),
    cardRadius: 8,
    buttonRadius: 7,
    tabRadius: 6,
    borderWidth: 1.5,
    useSerifDisplay: false,
    useMonoDisplay: true,
    useStitchedBorder: false,
    useCornerRivets: true,
    useMetallicBevel: true,
    eyebrowAll: 'CHASSIS // NET RESERVE',
    eyebrowAcc: 'UNIT',
    todayStamp: 'LIVE',
    addLabel: 'CREDIT',
    spendLabel: 'DEBIT',
    emptyIcon: Icons.precision_manufacturing_outlined,
  );

  @override
  RegisterThemeSpec copyWith({
    RegisterSurfacePattern? pattern,
    Color? borderColor,
    double? cardRadius,
    double? buttonRadius,
    double? tabRadius,
    double? borderWidth,
    bool? useSerifDisplay,
    bool? useMonoDisplay,
    bool? useStitchedBorder,
    bool? useCornerRivets,
    bool? useMetallicBevel,
    String? eyebrowAll,
    String? eyebrowAcc,
    String? todayStamp,
    String? addLabel,
    String? spendLabel,
    IconData? emptyIcon,
  }) {
    return RegisterThemeSpec(
      pattern: pattern ?? this.pattern,
      borderColor: borderColor ?? this.borderColor,
      cardRadius: cardRadius ?? this.cardRadius,
      buttonRadius: buttonRadius ?? this.buttonRadius,
      tabRadius: tabRadius ?? this.tabRadius,
      borderWidth: borderWidth ?? this.borderWidth,
      useSerifDisplay: useSerifDisplay ?? this.useSerifDisplay,
      useMonoDisplay: useMonoDisplay ?? this.useMonoDisplay,
      useStitchedBorder: useStitchedBorder ?? this.useStitchedBorder,
      useCornerRivets: useCornerRivets ?? this.useCornerRivets,
      useMetallicBevel: useMetallicBevel ?? this.useMetallicBevel,
      eyebrowAll: eyebrowAll ?? this.eyebrowAll,
      eyebrowAcc: eyebrowAcc ?? this.eyebrowAcc,
      todayStamp: todayStamp ?? this.todayStamp,
      addLabel: addLabel ?? this.addLabel,
      spendLabel: spendLabel ?? this.spendLabel,
      emptyIcon: emptyIcon ?? this.emptyIcon,
    );
  }

  @override
  RegisterThemeSpec lerp(ThemeExtension<RegisterThemeSpec>? other, double t) {
    if (other is! RegisterThemeSpec) return this;
    return t < 0.5 ? this : other;
  }
}

/// Register's theme color palette.
class RegisterColors extends ThemeExtension<RegisterColors> {
  const RegisterColors({
    required this.paperBg,
    required this.cardBg,
    required this.ruledLine,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.incomeGreen,
    required this.expenseRed,
    required this.transferAmber,
    required this.accentBlue,
    required this.tabBarBg,
  });

  final Color paperBg;
  final Color cardBg;
  final Color ruledLine;
  final Color inkPrimary;
  final Color inkSecondary;
  final Color incomeGreen;
  final Color expenseRed;
  final Color transferAmber;
  final Color accentBlue;
  final Color tabBarBg;

  static const light = RegisterColors(
    paperBg: Color(0xFFF7F2E8),
    cardBg: Color(0xFFFFFDF8),
    ruledLine: Color(0xFFE6DDD0),
    inkPrimary: Color(0xFF1E1A16),
    inkSecondary: Color(0xFF6F665C),
    incomeGreen: Color(0xFF236B43),
    expenseRed: Color(0xFF9E2B2B),
    transferAmber: Color(0xFFB36B16),
    accentBlue: Color(0xFF284D7A),
    tabBarBg: Color(0xFFECE3D3),
  );

  static const dark = RegisterColors(
    paperBg: Color(0xFF141311),
    cardBg: Color(0xFF1E1C19),
    ruledLine: Color(0xFF332E28),
    inkPrimary: Color(0xFFF3EFE6),
    inkSecondary: Color(0xFFA59B8E),
    incomeGreen: Color(0xFF48A872),
    expenseRed: Color(0xFFD96262),
    transferAmber: Color(0xFFE2A550),
    accentBlue: Color(0xFF7CA7DB),
    tabBarBg: Color(0xFF191714),
  );

  static const maroonFolio = RegisterColors(
    paperBg: Color(0xFF2B1520),
    cardBg: Color(0xFF381C2A),
    ruledLine: Color(0xFF542C3F),
    inkPrimary: Color(0xFFFBF4EC),
    inkSecondary: Color(0xFFD4B5C2),
    incomeGreen: Color(0xFF6CE09C),
    expenseRed: Color(0xFFFF7D7D),
    transferAmber: Color(0xFFF0B45A),
    accentBlue: Color(0xFFE8B878),
    tabBarBg: Color(0xFF210F18),
  );

  static const militaryLog = RegisterColors(
    paperBg: Color(0xFF323832),
    cardBg: Color(0xFF40473F),
    ruledLine: Color(0xFF586155),
    inkPrimary: Color(0xFFE8EDE3),
    inkSecondary: Color(0xFFAEB7A8),
    incomeGreen: Color(0xFF5B8A53),
    expenseRed: Color(0xFFB85246),
    transferAmber: Color(0xFFC99438),
    accentBlue: Color(0xFF8FB37B),
    tabBarBg: Color(0xFF282D28),
  );

  static const saddleLeather = RegisterColors(
    paperBg: Color(0xFF2E1D13),
    cardBg: Color(0xFF3D271A),
    ruledLine: Color(0xFF5C3D2B),
    inkPrimary: Color(0xFFF8ECDD),
    inkSecondary: Color(0xFFD4B59A),
    incomeGreen: Color(0xFF4C7C52),
    expenseRed: Color(0xFF9E4337),
    transferAmber: Color(0xFFC98842),
    accentBlue: Color(0xFFE2A25D),
    tabBarBg: Color(0xFF24160E),
  );

  static const brushedSteel = RegisterColors(
    paperBg: Color(0xFF272B31),
    cardBg: Color(0xFF343942),
    ruledLine: Color(0xFF525965),
    inkPrimary: Color(0xFFF0F4F8),
    inkSecondary: Color(0xFFA6B0BD),
    incomeGreen: Color(0xFF479B74),
    expenseRed: Color(0xFFB8525C),
    transferAmber: Color(0xFFC99848),
    accentBlue: Color(0xFF7EB6E8),
    tabBarBg: Color(0xFF1F2328),
  );

  @override
  RegisterColors copyWith({
    Color? paperBg,
    Color? cardBg,
    Color? ruledLine,
    Color? inkPrimary,
    Color? inkSecondary,
    Color? incomeGreen,
    Color? expenseRed,
    Color? transferAmber,
    Color? accentBlue,
    Color? tabBarBg,
  }) {
    return RegisterColors(
      paperBg: paperBg ?? this.paperBg,
      cardBg: cardBg ?? this.cardBg,
      ruledLine: ruledLine ?? this.ruledLine,
      inkPrimary: inkPrimary ?? this.inkPrimary,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      incomeGreen: incomeGreen ?? this.incomeGreen,
      expenseRed: expenseRed ?? this.expenseRed,
      transferAmber: transferAmber ?? this.transferAmber,
      accentBlue: accentBlue ?? this.accentBlue,
      tabBarBg: tabBarBg ?? this.tabBarBg,
    );
  }

  @override
  RegisterColors lerp(ThemeExtension<RegisterColors>? other, double t) {
    if (other is! RegisterColors) return this;
    return RegisterColors(
      paperBg: Color.lerp(paperBg, other.paperBg, t)!,
      cardBg: Color.lerp(cardBg, other.cardBg, t)!,
      ruledLine: Color.lerp(ruledLine, other.ruledLine, t)!,
      inkPrimary: Color.lerp(inkPrimary, other.inkPrimary, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      incomeGreen: Color.lerp(incomeGreen, other.incomeGreen, t)!,
      expenseRed: Color.lerp(expenseRed, other.expenseRed, t)!,
      transferAmber: Color.lerp(transferAmber, other.transferAmber, t)!,
      accentBlue: Color.lerp(accentBlue, other.accentBlue, t)!,
      tabBarBg: Color.lerp(tabBarBg, other.tabBarBg, t)!,
    );
  }
}

ThemeData buildRegisterThemeForId(
  RegisterThemeId themeId,
  Brightness systemBrightness,
) {
  final RegisterColors rc;
  final RegisterThemeSpec spec;
  final Brightness brightness;

  switch (themeId) {
    case RegisterThemeId.system:
      brightness = systemBrightness;
      rc = brightness == Brightness.dark
          ? RegisterColors.dark
          : RegisterColors.light;
      spec = brightness == Brightness.dark
          ? RegisterThemeSpec.archivalDark
          : RegisterThemeSpec.archivalPaper;
    case RegisterThemeId.archivalPaper:
      brightness = Brightness.light;
      rc = RegisterColors.light;
      spec = RegisterThemeSpec.archivalPaper;
    case RegisterThemeId.archivalDark:
      brightness = Brightness.dark;
      rc = RegisterColors.dark;
      spec = RegisterThemeSpec.archivalDark;
    case RegisterThemeId.maroonFolio:
      brightness = Brightness.dark;
      rc = RegisterColors.maroonFolio;
      spec = RegisterThemeSpec.maroonFolio;
    case RegisterThemeId.militaryLog:
      brightness = Brightness.dark;
      rc = RegisterColors.militaryLog;
      spec = RegisterThemeSpec.militaryLog;
    case RegisterThemeId.saddleLeather:
      brightness = Brightness.dark;
      rc = RegisterColors.saddleLeather;
      spec = RegisterThemeSpec.saddleLeather;
    case RegisterThemeId.brushedSteel:
      brightness = Brightness.dark;
      rc = RegisterColors.brushedSteel;
      spec = RegisterThemeSpec.brushedSteel;
  }

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: rc.paperBg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: rc.accentBlue,
      brightness: brightness,
      surface: rc.cardBg,
    ),
    extensions: [rc, spec],
    appBarTheme: AppBarTheme(
      backgroundColor: rc.cardBg,
      foregroundColor: rc.inkPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      color: rc.cardBg,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(spec.cardRadius),
        side: BorderSide(color: rc.ruledLine, width: spec.borderWidth),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: rc.ruledLine,
      thickness: 1,
      space: 1,
    ),
  );
}
