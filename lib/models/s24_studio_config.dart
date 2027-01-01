class S24StudioConfig {
  // Wallpaper & Live Wallpaper
  final String wallpaperMode; // 'aurora' | 'photo' | 'video'
  final String? wallpaperSourcePath;
  final int primaryColorHex;
  final int secondaryColorHex;
  final bool parallaxEnabled;
  final bool doubleTapCycleEnabled;
  final bool showFinanceOverlayOnWallpaper;
  final bool hideBalanceOnLockScreen;
  final int autoRotateHours; // 0 = off, 6, 12, 24

  // Charging Animation
  final bool chargingAnimationEnabled;
  final bool chargingFullscreenOverlay;
  final String chargingStyle; // 'plasma' | 'liquid' | 'cyber' | 'aurora_edge'
  final int chargingDisplaySeconds; // 10 | 15 | 20 | 0

  // KWGT + Pixel Widgets & Clock Faces
  final String clockFaceStyle; // 's24_stack' | 'pixel_scallop' | 'pixel_clover' | 'analog_minimal' | 'flip_card' | 'finance_combo'
  final String widgetShape; // 'squircle' | 'pill' | 'circle' | 'scallop' | 'clover'
  final String widgetSizePreset; // 'compact_2x2' | 'medium_4x2' | 'large_4x3'
  final String widgetThemeStyle; // 'glass' | 'amoled' | 'light' | 'gradient' | 'pixel_pastel'
  final String fontStyle; // 'sans' | 'rounded' | 'condensed' | 'mono'
  final double widgetOpacity;
  final double widgetBorderWidth;
  final bool widgetShadowEnabled;
  final double widgetTextScale;
  final bool use24HourClock;
  final bool showDateOnWidget;
  final bool maskWidgetBalance;
  final String musicWidgetStyle; // 'pixel_wave' | 'vinyl_card' | 'minimal_bar'
  final String customQuote;
  final String countdownLabel;
  final int countdownDays;

  // App Icon & Feedback
  final String activeIconKey; // 'default' | 'dark' | 'emerald' | 'gold' | 'minimal'
  final bool hapticsEnabled;

  // Intruder Security
  final bool intruderSelfieEnabled;
  final int failedPinThreshold;
  final bool deviceAdminMonitorEnabled;

  const S24StudioConfig({
    this.wallpaperMode = 'aurora',
    this.wallpaperSourcePath,
    this.primaryColorHex = 0xFFFF6B6B,
    this.secondaryColorHex = 0xFF9B51E0,
    this.parallaxEnabled = true,
    this.doubleTapCycleEnabled = false,
    this.showFinanceOverlayOnWallpaper = true,
    this.hideBalanceOnLockScreen = true,
    this.autoRotateHours = 0,
    this.chargingAnimationEnabled = true,
    this.chargingFullscreenOverlay = false,
    this.chargingStyle = 'plasma',
    this.chargingDisplaySeconds = 15,
    this.clockFaceStyle = 's24_stack',
    this.widgetShape = 'squircle',
    this.widgetSizePreset = 'medium_4x2',
    this.widgetThemeStyle = 'glass',
    this.fontStyle = 'sans',
    this.widgetOpacity = 0.90,
    this.widgetBorderWidth = 1.5,
    this.widgetShadowEnabled = true,
    this.widgetTextScale = 1.0,
    this.use24HourClock = false,
    this.showDateOnWidget = true,
    this.maskWidgetBalance = false,
    this.musicWidgetStyle = 'pixel_wave',
    this.customQuote = 'Stay consistent, build wealth.',
    this.countdownLabel = 'Savings Target',
    this.countdownDays = 30,
    this.activeIconKey = 'default',
    this.hapticsEnabled = true,
    this.intruderSelfieEnabled = false,
    this.failedPinThreshold = 5,
    this.deviceAdminMonitorEnabled = false,
  });

  S24StudioConfig copyWith({
    String? wallpaperMode,
    String? wallpaperSourcePath,
    bool clearWallpaperSource = false,
    int? primaryColorHex,
    int? secondaryColorHex,
    bool? parallaxEnabled,
    bool? doubleTapCycleEnabled,
    bool? showFinanceOverlayOnWallpaper,
    bool? hideBalanceOnLockScreen,
    int? autoRotateHours,
    bool? chargingAnimationEnabled,
    bool? chargingFullscreenOverlay,
    String? chargingStyle,
    int? chargingDisplaySeconds,
    String? clockFaceStyle,
    String? widgetShape,
    String? widgetSizePreset,
    String? widgetThemeStyle,
    String? fontStyle,
    double? widgetOpacity,
    double? widgetBorderWidth,
    bool? widgetShadowEnabled,
    double? widgetTextScale,
    bool? use24HourClock,
    bool? showDateOnWidget,
    bool? maskWidgetBalance,
    String? musicWidgetStyle,
    String? customQuote,
    String? countdownLabel,
    int? countdownDays,
    String? activeIconKey,
    bool? hapticsEnabled,
    bool? intruderSelfieEnabled,
    int? failedPinThreshold,
    bool? deviceAdminMonitorEnabled,
  }) {
    return S24StudioConfig(
      wallpaperMode: wallpaperMode ?? this.wallpaperMode,
      wallpaperSourcePath: clearWallpaperSource
          ? null
          : (wallpaperSourcePath ?? this.wallpaperSourcePath),
      primaryColorHex: primaryColorHex ?? this.primaryColorHex,
      secondaryColorHex: secondaryColorHex ?? this.secondaryColorHex,
      parallaxEnabled: parallaxEnabled ?? this.parallaxEnabled,
      doubleTapCycleEnabled:
          doubleTapCycleEnabled ?? this.doubleTapCycleEnabled,
      showFinanceOverlayOnWallpaper:
          showFinanceOverlayOnWallpaper ?? this.showFinanceOverlayOnWallpaper,
      hideBalanceOnLockScreen:
          hideBalanceOnLockScreen ?? this.hideBalanceOnLockScreen,
      autoRotateHours: autoRotateHours ?? this.autoRotateHours,
      chargingAnimationEnabled:
          chargingAnimationEnabled ?? this.chargingAnimationEnabled,
      chargingFullscreenOverlay:
          chargingFullscreenOverlay ?? this.chargingFullscreenOverlay,
      chargingStyle: chargingStyle ?? this.chargingStyle,
      chargingDisplaySeconds:
          chargingDisplaySeconds ?? this.chargingDisplaySeconds,
      clockFaceStyle: clockFaceStyle ?? this.clockFaceStyle,
      widgetShape: widgetShape ?? this.widgetShape,
      widgetSizePreset: widgetSizePreset ?? this.widgetSizePreset,
      widgetThemeStyle: widgetThemeStyle ?? this.widgetThemeStyle,
      fontStyle: fontStyle ?? this.fontStyle,
      widgetOpacity: widgetOpacity ?? this.widgetOpacity,
      widgetBorderWidth: widgetBorderWidth ?? this.widgetBorderWidth,
      widgetShadowEnabled: widgetShadowEnabled ?? this.widgetShadowEnabled,
      widgetTextScale: widgetTextScale ?? this.widgetTextScale,
      use24HourClock: use24HourClock ?? this.use24HourClock,
      showDateOnWidget: showDateOnWidget ?? this.showDateOnWidget,
      maskWidgetBalance: maskWidgetBalance ?? this.maskWidgetBalance,
      musicWidgetStyle: musicWidgetStyle ?? this.musicWidgetStyle,
      customQuote: customQuote ?? this.customQuote,
      countdownLabel: countdownLabel ?? this.countdownLabel,
      countdownDays: countdownDays ?? this.countdownDays,
      activeIconKey: activeIconKey ?? this.activeIconKey,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      intruderSelfieEnabled:
          intruderSelfieEnabled ?? this.intruderSelfieEnabled,
      failedPinThreshold: failedPinThreshold ?? this.failedPinThreshold,
      deviceAdminMonitorEnabled:
          deviceAdminMonitorEnabled ?? this.deviceAdminMonitorEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'wallpaper_mode': wallpaperMode,
        'wallpaper_source_path': wallpaperSourcePath,
        'primary_color_hex': primaryColorHex,
        'secondary_color_hex': secondaryColorHex,
        'parallax_enabled': parallaxEnabled,
        'double_tap_cycle_enabled': doubleTapCycleEnabled,
        'show_finance_overlay': showFinanceOverlayOnWallpaper,
        'hide_balance_on_lock': hideBalanceOnLockScreen,
        'auto_rotate_hours': autoRotateHours,
        'charging_animation_enabled': chargingAnimationEnabled,
        'charging_fullscreen_overlay': chargingFullscreenOverlay,
        'charging_style': chargingStyle,
        'charging_display_seconds': chargingDisplaySeconds,
        'clock_face_style': clockFaceStyle,
        'widget_shape': widgetShape,
        'widget_size_preset': widgetSizePreset,
        'widget_theme_style': widgetThemeStyle,
        'font_style': fontStyle,
        'widget_opacity': widgetOpacity,
        'widget_border_width': widgetBorderWidth,
        'widget_shadow_enabled': widgetShadowEnabled,
        'widget_text_scale': widgetTextScale,
        'use_24h_clock': use24HourClock,
        'show_date_on_widget': showDateOnWidget,
        'mask_widget_balance': maskWidgetBalance,
        'music_widget_style': musicWidgetStyle,
        'custom_quote': customQuote,
        'countdown_label': countdownLabel,
        'countdown_days': countdownDays,
        'active_icon_key': activeIconKey,
        'haptics_enabled': hapticsEnabled,
        'intruder_selfie_enabled': intruderSelfieEnabled,
        'failed_pin_threshold': failedPinThreshold,
        'device_admin_monitor_enabled': deviceAdminMonitorEnabled,
      };

  factory S24StudioConfig.fromJson(Map<String, dynamic> json) =>
      S24StudioConfig(
        wallpaperMode: json['wallpaper_mode'] as String? ?? 'aurora',
        wallpaperSourcePath: json['wallpaper_source_path'] as String?,
        primaryColorHex:
            (json['primary_color_hex'] as num?)?.toInt() ?? 0xFFFF6B6B,
        secondaryColorHex:
            (json['secondary_color_hex'] as num?)?.toInt() ?? 0xFF9B51E0,
        parallaxEnabled: json['parallax_enabled'] as bool? ?? true,
        doubleTapCycleEnabled:
            json['double_tap_cycle_enabled'] as bool? ?? false,
        showFinanceOverlayOnWallpaper:
            json['show_finance_overlay'] as bool? ?? true,
        hideBalanceOnLockScreen: json['hide_balance_on_lock'] as bool? ?? true,
        autoRotateHours: (json['auto_rotate_hours'] as num?)?.toInt() ?? 0,
        chargingAnimationEnabled:
            json['charging_animation_enabled'] as bool? ?? true,
        chargingFullscreenOverlay:
            json['charging_fullscreen_overlay'] as bool? ?? false,
        chargingStyle: json['charging_style'] as String? ?? 'plasma',
        chargingDisplaySeconds:
            (json['charging_display_seconds'] as num?)?.toInt() ?? 15,
        clockFaceStyle: json['clock_face_style'] as String? ?? 's24_stack',
        widgetShape: json['widget_shape'] as String? ?? 'squircle',
        widgetSizePreset: json['widget_size_preset'] as String? ?? 'medium_4x2',
        widgetThemeStyle: json['widget_theme_style'] as String? ?? 'glass',
        fontStyle: json['font_style'] as String? ?? 'sans',
        widgetOpacity: (json['widget_opacity'] as num?)?.toDouble() ?? 0.90,
        widgetBorderWidth:
            (json['widget_border_width'] as num?)?.toDouble() ?? 1.5,
        widgetShadowEnabled: json['widget_shadow_enabled'] as bool? ?? true,
        widgetTextScale: (json['widget_text_scale'] as num?)?.toDouble() ?? 1.0,
        use24HourClock: json['use_24h_clock'] as bool? ?? false,
        showDateOnWidget: json['show_date_on_widget'] as bool? ?? true,
        maskWidgetBalance: json['mask_widget_balance'] as bool? ?? false,
        musicWidgetStyle: json['music_widget_style'] as String? ?? 'pixel_wave',
        customQuote: json['custom_quote'] as String? ??
            'Stay consistent, build wealth.',
        countdownLabel:
            json['countdown_label'] as String? ?? 'Savings Target',
        countdownDays: (json['countdown_days'] as num?)?.toInt() ?? 30,
        activeIconKey: json['active_icon_key'] as String? ?? 'default',
        hapticsEnabled: json['haptics_enabled'] as bool? ?? true,
        intruderSelfieEnabled:
            json['intruder_selfie_enabled'] as bool? ?? false,
        failedPinThreshold:
            (json['failed_pin_threshold'] as num?)?.toInt() ?? 5,
        deviceAdminMonitorEnabled:
            json['device_admin_monitor_enabled'] as bool? ?? false,
      );
}
