import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/app_config_service.dart';
import '../services/auth_service.dart';
import '../services/settings_service.dart';
import '../services/supabase_service.dart';
import '../utils/app_strings.dart';
import '../utils/app_theme.dart';

class PricingScreen extends StatelessWidget {
  const PricingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final plans = context.watch<AppConfigService>().plans;
    final db = context.watch<SupabaseService>();
    final me = context.watch<AuthService>().me;
    final current = me == null ? null : db.planOf(me.email);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        const ScreenHeader(
          title: 'Pricing',
          subtitle: 'Choose the plan that fits you',
        ),
        if (plans.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Center(
              child: Text(
                context.tr('No plans yet.'),
                style: TextStyle(color: context.appMute),
              ),
            ),
          ),
        for (final p in plans)
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 14),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.appCard,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: p.popular ? context.accent : context.appLine,
                    width: p.popular ? 2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: p.price,
                            style: const TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (p.per.isNotEmpty)
                            TextSpan(
                              text: '  ${p.per}',
                              style: TextStyle(
                                fontSize: 14,
                                color: context.appMute,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final f in p.features)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('✓ '),
                              style: TextStyle(
                                color: context.accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                f,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: current == p.name
                          ? null
                          : () {
                              if (me == null)
                                return context.toast('Please log in first');
                              db.choosePlan(me.email, p.name);
                              context.read<SettingsService>().buzz();
                              context.toast(
                                '${context.tr('Plan selected')}: ${p.name}',
                              );
                            },
                      child: Text(
                        current == p.name
                            ? '✓ ${context.tr('Current plan')}'
                            : '${context.tr('Choose')} ${p.name}',
                      ),
                    ),
                  ],
                ),
              ),
              if (p.popular)
                PositionedDirectional(
                  top: 3,
                  end: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: context.accent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      context.tr('Popular'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 14),
        Text(
          context.tr('Demo build: no real payment is taken.'),
          textAlign: TextAlign.center,
          style: TextStyle(color: context.appMute, fontSize: 11),
        ),
      ],
    );
  }
}
