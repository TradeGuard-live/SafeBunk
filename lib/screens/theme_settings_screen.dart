import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/enums.dart';
import '../providers/safebunk_store.dart';
import '../providers/theme_provider.dart';
import '../theme/safebunk_theme.dart';

class ThemeSettingsScreen extends StatelessWidget {
  const ThemeSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final store = context.read<SafeBunkStore>();
    final sb = context.sbTheme;
    final cs = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Themes & Aesthetics')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            'Choose your SafeBunk vibe',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            'Themes instantly update every card, dialog, bottom sheet, navigation bar, notes editor, and notification preview.',
            style: TextStyle(color: sb.mutedTextColor, fontSize: 13),
          ),
          const SizedBox(height: 16),

          // Live Sample Component Preview
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Live Theme Preview',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      Chip(
                        label: Text(themeProvider.themeId.label),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                sb.heroGradientStart,
                                sb.heroGradientEnd,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '84.5%',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 20,
                                ),
                              ),
                              Text(
                                'Safe to bunk 3 classes',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        children: [
                          FilledButton(
                            onPressed: () {},
                            child: const Text('Present'),
                          ),
                          const SizedBox(height: 6),
                          OutlinedButton(
                            onPressed: () {},
                            child: const Text('Simulator'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          ...SafeBunkThemes.allSpecs.map((spec) {
            final isActive = themeProvider.themeId == spec.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isActive ? cs.primary : sb.cardBorderColor,
                    width: isActive ? 2.2 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () async {
                    await themeProvider.setTheme(spec.id);
                    await store.updateAppSettings(
                      store.appSettings.copyWith(themeId: spec.id),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        // Palette Swatch Stack
                        Container(
                          width: 68,
                          height: 54,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: spec.swatches[0],
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.grey.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _Dot(spec.swatches[1]),
                                  _Dot(spec.swatches[2]),
                                  _Dot(spec.swatches[3]),
                                ],
                              ),
                              Container(
                                height: 8,
                                decoration: BoxDecoration(
                                  color: spec.swatches[1],
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    spec.name,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (spec.id == SafeBunkThemeId.mintDefault)
                                    Container(
                                      margin: const EdgeInsets.only(left: 8),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: sb.accentSoftColor,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'DEFAULT',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          color: cs.primary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                spec.subtitle,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: sb.mutedTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          isActive
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: isActive ? cs.primary : sb.mutedTextColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;

  const _Dot(this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
