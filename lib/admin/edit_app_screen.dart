import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/app_config_service.dart';
import '../models/plan_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';
import '../utils/app_theme.dart';

/// "Edit the app": design, emergency numbers, nearby places and pricing plans.
/// Changes apply to drivers right away.
class EditAppScreen extends StatefulWidget {
  const EditAppScreen({super.key});

  @override
  State<EditAppScreen> createState() => _EditAppScreenState();
}

class _EditAppScreenState extends State<EditAppScreen> {
  /// Bumped on reset so text fields rebuild with fresh values.
  int _rev = 0;

  Widget _lbl(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 6),
        child: Text(context.tr(t), style: const TextStyle(fontWeight: FontWeight.w600)),
      );

  @override
  Widget build(BuildContext context) {
    final cfg = context.watch<AppConfigService>();

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Edit the app'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 32),
        children: [
          Text(context.tr('You can change how the app looks. Changes show to drivers right away.'),
              style: TextStyle(color: context.appMute, height: 1.4)),

          // ---- live preview
          Container(
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.accentDark,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(cfg.appName,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(cfg.tagline, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(cfg.bannerTitle,
                    style: const TextStyle(color: Colors.white, fontSize: 13)),
              ),
            ]),
          ),

          _lbl('App name'),
          TextFormField(
            key: ValueKey('name$_rev'),
            initialValue: cfg.name,
            maxLength: 24,
            decoration: const InputDecoration(counterText: ''),
            onChanged: (v) {
              cfg.name = v;
              cfg.touch();
            },
          ),
          _lbl('Tagline'),
          TextFormField(
            key: ValueKey('tag$_rev'),
            initialValue: cfg.tag,
            maxLength: 60,
            decoration: const InputDecoration(counterText: ''),
            onChanged: (v) {
              cfg.tag = v;
              cfg.touch();
            },
          ),
          _lbl('Banner title'),
          TextFormField(
            key: ValueKey('banner$_rev'),
            initialValue: cfg.banner,
            maxLength: 40,
            decoration: const InputDecoration(counterText: ''),
            onChanged: (v) {
              cfg.banner = v;
              cfg.touch();
            },
          ),

          _lbl('Accent color'),
          Row(children: [
            for (var i = 0; i < AppColors.accents.length; i++)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Tooltip(
                  message: AppColors.accents[i].$4,
                  child: GestureDetector(
                    onTap: () {
                      cfg.accent = i;
                      cfg.touch();
                    },
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.accents[i].$1,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: i == cfg.accent ? context.appInk : context.appLine,
                          width: i == cfg.accent ? 3 : 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ]),

          // ---- emergency numbers
          _lbl('Emergency numbers'),
          for (final e in cfg.em)
            Padding(
              key: ValueKey('em${e.uid}'),
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                Expanded(
                  child: TextFormField(
                    initialValue: e.name,
                    maxLength: 20,
                    decoration: InputDecoration(hintText: context.tr('Name'), counterText: ''),
                    onChanged: (v) {
                      e.name = v;
                      cfg.touch();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 96,
                  child: TextFormField(
                    initialValue: e.number,
                    maxLength: 8,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(hintText: context.tr('Number'), counterText: ''),
                    onChanged: (v) {
                      e.number = v;
                      cfg.touch();
                    },
                  ),
                ),
                IconButton(
                  tooltip: context.tr('Remove'),
                  icon: const Icon(Icons.close, color: AppColors.danger),
                  onPressed: () {
                    cfg.em.remove(e);
                    cfg.touch();
                  },
                ),
              ]),
            ),
          OutlinedButton(
            onPressed: () {
              cfg.em.add(EmergencyEntry('', ''));
              cfg.touch();
            },
            child: Text(context.tr('+ Add number')),
          ),

          // ---- nearby places
          _lbl('Nearby places'),
          for (final n in cfg.places)
            Padding(
              key: ValueKey('nb${n.uid}'),
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(children: [
                Expanded(
                  child: TextFormField(
                    initialValue: n.name,
                    maxLength: 24,
                    decoration: InputDecoration(hintText: context.tr('Place type'), counterText: ''),
                    onChanged: (v) {
                      n.name = v;
                      cfg.touch();
                    },
                  ),
                ),
                IconButton(
                  tooltip: context.tr('Remove'),
                  icon: const Icon(Icons.close, color: AppColors.danger),
                  onPressed: () {
                    cfg.places.remove(n);
                    cfg.touch();
                  },
                ),
              ]),
            ),
          OutlinedButton(
            onPressed: () {
              cfg.places.add(PlaceEntry(''));
              cfg.touch();
            },
            child: Text(context.tr('+ Add place')),
          ),

          // ---- pricing plans
          _lbl('Pricing plans'),
          for (final p in cfg.plans) _PlanEditor(key: ValueKey('plan${p.uid}'), plan: p, cfg: cfg),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  cfg.plans.add(PlanModel(name: 'New plan', price: 'EGP 0', per: '/month'));
                  cfg.touch();
                  context.toast('Plan added');
                },
                child: Text(context.tr('+ Add plan')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  cfg.resetPlans();
                  setState(() => _rev++);
                  context.toast('Plans reset');
                },
                child: Text(context.tr('Reset plans')),
              ),
            ),
          ]),

          const SizedBox(height: 22),
          ElevatedButton(
            onPressed: () {
              cfg.resetDesign();
              setState(() => _rev++);
              context.toast('Back to the default design');
            },
            child: Text(context.tr('Reset to default')),
          ),
        ],
      ),
    );
  }
}

class _PlanEditor extends StatelessWidget {
  const _PlanEditor({super.key, required this.plan, required this.cfg});

  final PlanModel plan;
  final AppConfigService cfg;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: context.cardBox,
      child: Column(children: [
        Row(children: [
          Expanded(
            child: TextFormField(
              initialValue: plan.name,
              maxLength: 20,
              decoration: InputDecoration(hintText: context.tr('Plan name'), counterText: ''),
              onChanged: (v) {
                plan.name = v;
                cfg.touch();
              },
            ),
          ),
          IconButton(
            tooltip: context.tr('Remove plan'),
            icon: const Icon(Icons.close, color: AppColors.danger),
            onPressed: () {
              cfg.plans.remove(plan);
              cfg.touch();
            },
          ),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: TextFormField(
              initialValue: plan.price,
              maxLength: 16,
              decoration: InputDecoration(hintText: context.tr('Price e.g. EGP 49'), counterText: ''),
              onChanged: (v) {
                plan.price = v;
                cfg.touch();
              },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 96,
            child: TextFormField(
              initialValue: plan.per,
              maxLength: 10,
              decoration: InputDecoration(hintText: context.tr('/month'), counterText: ''),
              onChanged: (v) {
                plan.per = v;
                cfg.touch();
              },
            ),
          ),
        ]),
        const SizedBox(height: 8),
        TextFormField(
          initialValue: plan.features.join('\n'),
          minLines: 3,
          maxLines: 6,
          decoration: InputDecoration(hintText: context.tr('One feature per line')),
          onChanged: (v) {
            plan.features =
                v.split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
            cfg.touch();
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(context.tr('Mark as popular')),
          value: plan.popular,
          activeColor: context.accent,
          onChanged: (v) {
            plan.popular = v;
            cfg.touch();
          },
        ),
      ]),
    );
  }
}
