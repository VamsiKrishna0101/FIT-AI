import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/cache/cache_scope.dart';
import '../../core/theme/ds_motion.dart';
import 'subscription_service.dart';
import 'subscription_view.dart';

/// Remembers "Continue free" for one account, so the plan reveal and the
/// paywall do not return on every launch. It survives sign-out.
class FreeChoice {
  /// The last answer read or saved, for screens prepared before they open.
  static bool last = false;

  static Future<String> _key() async =>
      'setcraft_continue_free_v1_${await CacheScope.userId()}';

  static Future<bool> made() async {
    try {
      final key = await _key();
      await FreeSteps.load();
      return last =
          (await SharedPreferences.getInstance()).getBool(key) == true;
    } catch (_) {
      return last = false;
    }
  }

  static Future<void> save() async {
    last = true;
    try {
      final key = await _key();
      await (await SharedPreferences.getInstance()).setBool(key, true);
    } catch (_) {/* The app still opens now; the paywall may return later. */}
  }

  static Future<void> clear() async {
    last = false;
    try {
      final key = await _key();
      await (await SharedPreferences.getInstance()).remove(key);
    } catch (_) {/* A stale choice only skips one paywall. */}
  }
}

/// How far one account is with the short questions after "Continue free":
/// 1 reminders, 2 creator code, 3 finished. It survives sign-out.
class FreeSteps {
  static int step = 1;

  static Future<String> _key() async =>
      'setcraft_free_steps_v1_${await CacheScope.userId()}';

  static Future<void> load() async {
    final key = await _key();
    step = (await SharedPreferences.getInstance()).getInt(key) ?? 1;
  }

  static Future<void> save(int value) async {
    step = value;
    try {
      final key = await _key();
      await (await SharedPreferences.getInstance()).setInt(key, value);
    } catch (_) {/* The question may return on the next launch. */}
  }
}

/// What a free member tapped, in the words of the Pro sheet.
enum ProFeature {
  plan('Let Mochi plan your week',
      'A new plan each week, built around your goal, your days and your equipment.'),
  food('Track your food and water',
      'Log meals and water, and see your calories and protein each day.'),
  recovery('Know when you are ready',
      'Log your sleep and soreness, and train at the right level each day.'),
  routines('Save it once. Repeat it anytime.',
      'Keep your favorite workouts and start them again on any day.'),
  schedule('Make the week your own',
      'Move training days, set rest days and rename workouts.'),
  shop('Give Mochi a new look',
      'Spend the Aura you earn on outfits and transformations.'),
  any('This is part of Pro',
      'Get weekly plans, food and water tracking, recovery and saved routines.');

  final String title, body;
  const ProFeature(this.title, this.body);
}

/// True only when the server confirmed this account has no Pro. While that is
/// unknown (offline), actions go ahead and the server decides.
bool proLocked([SubscriptionService? service]) {
  final access = (service ?? SubscriptionService.shared).access;
  return access != null && !access.hasAccess;
}

/// Runs before a Pro action: true for Pro members, otherwise opens the sheet
/// and answers whether the member unlocked Pro there.
Future<bool> ensurePro(BuildContext context, ProFeature feature,
    {SubscriptionService? service}) async {
  if (!proLocked(service)) return true;
  return showProSheet(context, feature, service: service);
}

bool _sheetOpen = false;

Future<bool> showProSheet(BuildContext context, ProFeature feature,
    {SubscriptionService? service}) async {
  if (_sheetOpen) return false;
  final membership = service ?? SubscriptionService.shared;
  _sheetOpen = true;
  try {
    await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        sheetAnimationStyle: DSMotion.sheetStyle(context),
        backgroundColor: const Color(0xFF111113),
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            side: BorderSide(color: Color(0x24FFFFFF))),
        builder: (_) =>
            SubscriptionView(service: membership, feature: feature));
  } finally {
    _sheetOpen = false;
  }
  return membership.access?.hasAccess == true;
}

/// Small white "Pro" label.
class ProPill extends StatelessWidget {
  const ProPill({super.key});
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(99)),
      child: const Text('Pro',
          style: TextStyle(
              fontSize: 11.5,
              height: 1.2,
              fontWeight: FontWeight.w600,
              color: Colors.black)));
}
