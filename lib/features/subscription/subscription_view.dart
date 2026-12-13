import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/components/liquid_chrome_button.dart';
import '../../core/localization/fitness_copy.dart';
import '../../core/localization/fitness_text.dart';
import '../../core/navigation/onboarding_page_route.dart';
import '../../core/theme/ds_motion.dart';
import '../../core/theme/fitness_theme.dart';
import '../auth/views/auth_view.dart';
import '../profile/repositories/settings_repository.dart';
import '../profile/views/privacy_settings_view.dart';
import '../../core/branding/setcraft_brand.dart';
import 'subscription_service.dart';

/// Clear store pricing with a short timeline for eligible native trials.
class SubscriptionView extends StatefulWidget {
  final SubscriptionService? service;
  final FutureOr<void> Function()? onContinue;
  final Future<bool> Function()? beforePurchase;
  final bool blocking;
  final SubscriptionPreparation? preparation;
  const SubscriptionView(
      {super.key,
      this.service,
      this.onContinue,
      this.beforePurchase,
      this.blocking = false,
      this.preparation});
  @override
  State<SubscriptionView> createState() => _SubscriptionViewState();
}

class _SubscriptionViewState extends State<SubscriptionView> {
  late final service = widget.service ?? SubscriptionService.shared;
  String _interval = 'annual';
  String? _loadError;
  bool _refreshing = false, _purchasing = false, _leaving = false;
  bool _awaitingUnlock = false, _continuing = false, _managing = false;

  @override
  void initState() {
    super.initState();
    service.addListener(_verified);
    final prepared = widget.preparation;
    if (prepared == null ||
        !identical(prepared.service, service) ||
        !prepared.isCurrent ||
        _memberWithoutPrices) {
      _refresh();
    } else {
      _selectAvailableOffer();
    }
  }

  void _selectAvailableOffer() {
    if (!service.offers.containsKey(_interval) && service.offers.isNotEmpty) {
      _interval = service.offers.keys.first;
    }
  }

  // The service skips the store catalogue for members (no prices needed to
  // open the app), but this screen always shows plans and prices: App Review
  // accounts are often already subscribed (3.1.2c).
  bool get _memberWithoutPrices =>
      service.access?.hasAccess == true && service.offers.isEmpty;

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _loadError = null;
    });
    try {
      await service.initialize();
      if (_memberWithoutPrices) await service.loadProducts();
      if (mounted) setState(_selectAvailableOffer);
    } catch (failure) {
      if (mounted) {
        setState(() => _loadError = SubscriptionService.message(failure));
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _verified() {
    if (!_awaitingUnlock || service.access?.hasAccess != true) return;
    _awaitingUnlock = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && service.access?.hasAccess == true) _continue();
    });
  }

  Future<void> _continue() async {
    if (_continuing || service.access?.hasAccess != true) return;
    setState(() => _continuing = true);
    _awaitingUnlock = false;
    try {
      if (widget.onContinue != null) {
        await widget.onContinue!();
      } else if (mounted) {
        Navigator.maybePop(context);
      }
    } finally {
      if (mounted) setState(() => _continuing = false);
    }
  }

  Future<void> _purchase() async {
    if (_purchasing ||
        service.busy ||
        service.awaitingConfirmation ||
        !service.plansAvailable) {
      return;
    }
    setState(() => _purchasing = true);
    _awaitingUnlock = true;
    try {
      if (widget.beforePurchase != null && !await widget.beforePurchase!()) {
        _awaitingUnlock = false;
        return;
      }
      if (!mounted) {
        _awaitingUnlock = false;
        return;
      }
      await service.purchase(_interval);
      _verified();
    } finally {
      if (mounted) setState(() => _purchasing = false);
    }
  }

  Future<void> _restore() async {
    if (service.busy) return;
    _awaitingUnlock = true;
    await service.restore();
    _verified();
  }

  Future<void> _redeem() async {
    if (service.busy) return;
    _awaitingUnlock = true;
    await service.redeemCode();
  }

  Future<void> _manage() async {
    if (_managing || service.busy) return;
    setState(() => _managing = true);
    try {
      await service.manage();
    } finally {
      if (mounted) setState(() => _managing = false);
    }
  }

  Future<void> _more() async {
    final action = await showModalBottomSheet<String>(
        context: context,
        sheetAnimationStyle: DSMotion.sheetStyle(context),
        backgroundColor: FitnessTheme.surface,
        showDragHandle: true,
        builder: (context) => SafeArea(
            child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ListTile(
                      title: const FitnessText('Privacy & data'),
                      onTap: () => Navigator.pop(context, 'privacy')),
                  ListTile(
                      title: const FitnessText('Sign out'),
                      onTap: () => Navigator.pop(context, 'signout')),
                ]))));
    if (!mounted) return;
    if (action == 'privacy') {
      await Navigator.push(
          context, AppPageRoute<void>(page: const PrivacySettingsView()));
    } else if (action == 'signout' && !_leaving) {
      setState(() => _leaving = true);
      try {
        await SettingsRepository().signOut();
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
              AppPageRoute<void>(page: const AuthView(initialSignIn: true)),
              (_) => false);
        }
      } catch (_) {
        if (mounted) {
          setState(() {
            _leaving = false;
            _loadError = 'Could not sign out · Please retry';
          });
        }
      }
    }
  }

  SubscriptionCatalogIssue? get _issue {
    if (_loadError != null) return SubscriptionCatalogIssue.connection;
    if (service.catalogIssue != null) return service.catalogIssue;
    if (!service.android && !service.ios) {
      return SubscriptionCatalogIssue.mobileOnly;
    }
    if (service.access?.billingReady == false) {
      return SubscriptionCatalogIssue.setupPending;
    }
    if (service.offers.isEmpty) {
      return service.storeReady
          ? SubscriptionCatalogIssue.productsMissing
          : SubscriptionCatalogIssue.storeUnavailable;
    }
    return null;
  }

  @override
  void dispose() {
    service.removeListener(_verified);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FitnessTheme(
      child: AnimatedBuilder(
          animation: service,
          builder: (context, _) {
            final unlocked = service.access?.hasAccess == true;
            final offer = service.offers[_interval];
            final issue = _issue;
            final busy = _refreshing ||
                _purchasing ||
                service.busy ||
                _leaving ||
                _continuing;
            final pending = service.awaitingConfirmation;
            final trial = !unlocked && issue == null && offer?.hasTrial == true;
            final period =
                fitnessText(context, _interval == 'annual' ? 'year' : 'month');
            final renewal = offer == null ? null : '${offer.price}/$period';
            final message = service.error ?? service.notice;
            // Opened from Settings (no onContinue): members manage their
            // subscription here instead of being sent into the app.
            final manage = unlocked && widget.onContinue == null;
            final action = unlocked
                ? manage
                    ? 'Manage subscription'
                    : 'Open my plan'
                : trial
                    ? 'Start my 14-day trial'
                    : _interval == 'annual'
                        ? 'Continue with yearly'
                        : 'Continue with monthly';
            return PopScope(
                canPop: !widget.blocking,
                child: Scaffold(
                    backgroundColor: Colors.black,
                    body: Stack(children: [
                      SafeArea(
                          child: Center(
                              child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 520),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                                24, 4, 12, 4),
                                            child: Row(children: [
                                              const Expanded(
                                                  child: Align(
                                                      alignment:
                                                          Alignment.centerLeft,
                                                      child:
                                                          SetcraftWordmark())),
                                              IconButton(
                                                  tooltip: fitnessText(
                                                      context, 'More options'),
                                                  onPressed: busy || pending
                                                      ? null
                                                      : _more,
                                                  icon: const Icon(
                                                      Icons.more_horiz,
                                                      size: 22,
                                                      color:
                                                          FitnessTheme.muted)),
                                              if (!widget.blocking &&
                                                  Navigator.canPop(context))
                                                IconButton(
                                                    key: const ValueKey(
                                                        'membership-close'),
                                                    tooltip:
                                                        MaterialLocalizations
                                                                .of(context)
                                                            .closeButtonTooltip,
                                                    onPressed: busy
                                                        ? null
                                                        : () =>
                                                            Navigator.maybePop(
                                                                context),
                                                    icon: const Icon(
                                                        Icons.close_rounded,
                                                        size: 22)),
                                            ])),
                                        Expanded(
                                            child: ListView(
                                                key: const ValueKey(
                                                    'membership-scroll'),
                                                padding:
                                                    const EdgeInsets.fromLTRB(
                                                        24, 12, 24, 20),
                                                children: [
                                              if (!unlocked &&
                                                  issue == null &&
                                                  offer != null) ...[
                                                const _Eyebrow(),
                                                const SizedBox(height: 10),
                                              ],
                                              // Kept smaller than the plan
                                              // prices: Apple wants the billed
                                              // amount to be the most prominent
                                              // pricing element, not the trial.
                                              FitnessText(
                                                  unlocked
                                                      ? 'Your membership is active'
                                                      : trial
                                                          ? 'Your first 14 days are free'
                                                          : 'Unlock your full plan',
                                                  key: const ValueKey(
                                                      'membership-headline'),
                                                  style: const TextStyle(
                                                      fontSize: 24,
                                                      height: 1.12,
                                                      letterSpacing: -.8,
                                                      fontWeight:
                                                          FontWeight.w700)),
                                              if (unlocked) ...[
                                                const SizedBox(height: 10),
                                                FitnessText(
                                                    _accessSummary(
                                                        service.access!),
                                                    key: const ValueKey(
                                                        'membership-access'),
                                                    style: const TextStyle(
                                                        fontSize: 13,
                                                        height: 1.5,
                                                        color: FitnessTheme
                                                            .muted)),
                                              ],
                                              // App Review 3.1.2(c): always say
                                              // what each subscription period
                                              // includes, in every state (trial,
                                              // paid, already subscribed).
                                              const SizedBox(height: 16),
                                              const _IncludedBox(),
                                              // Plans, prices and terms are shown
                                              // to members too, so an account that
                                              // is already subscribed (like an App
                                              // Review sandbox account) still sees
                                              // what each price buys.
                                              const SizedBox(height: 20),
                                              FitnessText(
                                                  unlocked
                                                      ? 'Membership plans'
                                                      : 'Choose your membership',
                                                  key: const ValueKey(
                                                      'membership-plans'),
                                                  style: const TextStyle(
                                                      fontSize: 18,
                                                      letterSpacing: -.3,
                                                      fontWeight:
                                                          FontWeight.w600)),
                                              const SizedBox(height: 10),
                                              for (final interval in [
                                                'annual',
                                                'monthly'
                                              ])
                                                if (service.offers[interval]
                                                    case final candidate?)
                                                  Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                              bottom: 10),
                                                      // Members see a price list
                                                      // with their own plan marked,
                                                      // not a checkout to choose
                                                      // from.
                                                      child: _PlanChoice(
                                                          key: ValueKey(
                                                              'membership-$interval'),
                                                          interval: interval,
                                                          offer: candidate,
                                                          member: unlocked,
                                                          savings: !unlocked &&
                                                                  interval ==
                                                                      'annual'
                                                              ? service
                                                                  .annualSavings
                                                              : null,
                                                          selected: unlocked
                                                              ? interval ==
                                                                  service
                                                                      .currentInterval
                                                              : interval ==
                                                                  _interval,
                                                          onTap: unlocked ||
                                                                  busy ||
                                                                  pending
                                                              ? null
                                                              : () => setState(
                                                                  () => _interval =
                                                                      interval))),
                                              // Below the plan cards, outline and
                                              // no price text, so the billed amount
                                              // stays the most prominent pricing
                                              // element (App Store subscription
                                              // guidance). Apple's sheet shows the
                                              // offer once a code is typed.
                                              if (!unlocked &&
                                                  service.canRedeemCode) ...[
                                                const SizedBox(height: 4),
                                                _CodeButton(
                                                    onPressed: service.busy ||
                                                            _refreshing ||
                                                            _purchasing
                                                        ? null
                                                        : _redeem),
                                              ],
                                              if (trial && renewal != null) ...[
                                                const SizedBox(height: 14),
                                                _TrialTimeline(price: renewal),
                                              ],
                                              if (offer != null &&
                                                  issue == null) ...[
                                                const SizedBox(height: 14),
                                                _SubscriptionTerms(
                                                    member: unlocked,
                                                    trial: trial,
                                                    store: service.storeName,
                                                    plans: [
                                                      for (final interval
                                                          in unlocked
                                                              ? const [
                                                                  'annual',
                                                                  'monthly'
                                                                ]
                                                              : [_interval])
                                                        if (service.offers[
                                                                interval]
                                                            case final plan?)
                                                          (
                                                            interval,
                                                            plan,
                                                            '${plan.price}/${fitnessText(context, interval == 'annual' ? 'year' : 'month')}'
                                                          ),
                                                    ]),
                                              ],
                                              if (_refreshing &&
                                                  service.offers.isEmpty)
                                                const Padding(
                                                    padding:
                                                        EdgeInsets.symmetric(
                                                            vertical: 20),
                                                    child: Center(
                                                        child: CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                            color: FitnessTheme
                                                                .silver))),
                                              if (!_refreshing && issue != null)
                                                Padding(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        vertical: 12),
                                                    child: _AvailabilityNotice(
                                                        issue: issue,
                                                        store:
                                                            service.storeName,
                                                        detail: _loadError ??
                                                            service
                                                                .catalogError)),
                                              if (!_refreshing &&
                                                  issue != null &&
                                                  issue !=
                                                      SubscriptionCatalogIssue
                                                          .mobileOnly)
                                                Align(
                                                    alignment:
                                                        Alignment.centerLeft,
                                                    child: TextButton(
                                                        key: const ValueKey(
                                                            'membership-retry'),
                                                        onPressed: busy
                                                            ? null
                                                            : _refresh,
                                                        child:
                                                            const FitnessText(
                                                                'Retry'))),
                                            ])),
                                        DecoratedBox(
                                            decoration: const BoxDecoration(
                                                color: Colors.black,
                                                border: Border(
                                                    top: BorderSide(
                                                        color: Color(
                                                            0x1AFFFFFF)))),
                                            // Very large text sizes would let the
                                            // fixed footer cover the plans, so
                                            // it grows only up to 130%.
                                            child: MediaQuery
                                                .withClampedTextScaling(
                                                    maxScaleFactor: 1.3,
                                                    child: Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .fromLTRB(
                                                                24, 12, 24, 4),
                                                        child: Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .stretch,
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              if (message !=
                                                                  null)
                                                                Padding(
                                                                    padding: const EdgeInsets
                                                                        .only(
                                                                        bottom:
                                                                            10),
                                                                    child: Semantics(
                                                                        liveRegion:
                                                                            true,
                                                                        child: FitnessText(
                                                                            message,
                                                                            textAlign: TextAlign
                                                                                .center,
                                                                            style: const TextStyle(
                                                                                fontSize: 12,
                                                                                height: 1.4,
                                                                                color: FitnessTheme.muted)))),
                                                              if (!unlocked &&
                                                                  renewal !=
                                                                      null)
                                                                Padding(
                                                                    padding: const EdgeInsets
                                                                        .only(
                                                                        bottom:
                                                                            10),
                                                                    child: FitnessText(
                                                                        trial
                                                                            ? '14 days free, then {price}. Auto-renews.'
                                                                            : 'Billed {price} · auto-renews',
                                                                        values: {
                                                                          'price':
                                                                              renewal
                                                                        },
                                                                        textAlign:
                                                                            TextAlign
                                                                                .center,
                                                                        style: const TextStyle(
                                                                            fontSize:
                                                                                12,
                                                                            height:
                                                                                1.4,
                                                                            color:
                                                                                FitnessTheme.muted))),
                                                              LiquidChromeButton(
                                                                  key: const ValueKey(
                                                                      'membership-primary-action'),
                                                                  title: pending
                                                                      ? 'Waiting for confirmation'
                                                                      : action,
                                                                  loadingTitle: _refreshing
                                                                      ? 'Loading prices'
                                                                      : _continuing
                                                                          ? 'Opening your plan'
                                                                          : _managing
                                                                              ? 'Opening subscription settings'
                                                                              : 'Opening checkout',
                                                                  pill: true,
                                                                  solid: true,
                                                                  showArrow: false,
                                                                  isLoading: busy,
                                                                  onPressed: busy || pending
                                                                      ? null
                                                                      : unlocked
                                                                          ? manage
                                                                              ? _manage
                                                                              : _continue
                                                                          : service.plansAvailable && issue == null
                                                                              ? _purchase
                                                                              : null),
                                                              if (!unlocked &&
                                                                  offer != null)
                                                                Padding(
                                                                    padding: const EdgeInsets
                                                                        .only(
                                                                        top: 8),
                                                                    child: FitnessText(
                                                                        'Cancel anytime in {store}',
                                                                        values: {
                                                                          'store':
                                                                              service.storeName
                                                                        },
                                                                        textAlign:
                                                                            TextAlign
                                                                                .center,
                                                                        style: const TextStyle(
                                                                            fontSize:
                                                                                11,
                                                                            color:
                                                                                FitnessTheme.muted))),
                                                              Wrap(
                                                                  alignment:
                                                                      WrapAlignment
                                                                          .center,
                                                                  crossAxisAlignment:
                                                                      WrapCrossAlignment
                                                                          .center,
                                                                  spacing: 12,
                                                                  children: [
                                                                    _legal(
                                                                        'Restore purchases',
                                                                        _restore),
                                                                    _legal(
                                                                        'Terms of Use (EULA)',
                                                                        () => service
                                                                            .openLegal('termsUrl')),
                                                                    _legal(
                                                                        'Privacy Policy',
                                                                        () => service
                                                                            .openLegal('privacyUrl')),
                                                                  ]),
                                                            ])))),
                                      ])))),
                    ])));
          }));

  Widget _legal(String label, VoidCallback action) => TextButton(
      style: TextButton.styleFrom(
          foregroundColor: FitnessTheme.muted,
          padding: const EdgeInsets.symmetric(horizontal: 1),
          minimumSize: const Size(40, 44)),
      onPressed: service.busy || _refreshing || _purchasing ? null : action,
      child: FitnessText(label, style: const TextStyle(fontSize: 11)));

  String _accessSummary(SubscriptionAccess access) {
    final end = access.state == 'trial' ? access.trialEnd : access.paidEnd;
    final date = end == null
        ? ''
        : DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
            .format(end.toLocal());
    return fitnessText(
        context,
        access.state == 'trial'
            ? 'Trial active until {date}'
            : 'Membership active until {date}',
        values: {'date': date});
  }
}

/// Opens Apple's offer code sheet (iOS). Secondary style on purpose.
class _CodeButton extends StatelessWidget {
  const _CodeButton({required this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
          key: const ValueKey('membership-redeem-code'),
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              disabledForegroundColor: FitnessTheme.muted,
              side: const BorderSide(color: Color(0xFF5A5A5E)),
              minimumSize: const Size(0, 52),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26))),
          icon: const Icon(Icons.local_offer_outlined, size: 19),
          label: const FitnessText('Have a code?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))));
}

/// What a Setcraft membership unlocks, shown on the paywall for every plan.
const membershipBenefits = [
  'Weekly training plans built for your goal',
  'Guided workouts with set, rep and weight logging',
  'Nutrition, calorie and water tracking',
  'Body scans and progress charts',
];

const _chip = Color(0xFFF2F2F2);

/// A dark rounded box that groups one part of the paywall. No images: the
/// look comes from borders and a soft gradient only.
class _Panel extends StatelessWidget {
  final Widget child;
  final bool raised;
  const _Panel({super.key, required this.child, this.raised = true});
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0x1FFFFFFF)),
          color: raised ? null : const Color(0xFF0A0A0B),
          gradient: raised
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF17181C), Color(0xFF0C0C0E)])
              : null),
      child: child);
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow();
  @override
  Widget build(BuildContext context) => Align(
      alignment: Alignment.centerLeft,
      child: Container(
          key: const ValueKey('membership-eyebrow'),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
              color: const Color(0x14FFFFFF),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: const Color(0x33FFFFFF))),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.check_circle_rounded,
                size: 14, color: FitnessTheme.silver),
            SizedBox(width: 6),
            Flexible(
                child: FitnessText('Your plan is ready',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: FitnessTheme.silver))),
          ])));
}

class _IncludedBox extends StatelessWidget {
  const _IncludedBox();
  @override
  Widget build(BuildContext context) => _Panel(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const FitnessText("What's included",
            key: ValueKey('membership-included'),
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        for (final benefit in membershipBenefits)
          Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                        color: Color(0x1AFFFFFF), shape: BoxShape.circle),
                    child: const Icon(Icons.check_rounded,
                        size: 14, color: FitnessTheme.silver)),
                const SizedBox(width: 12),
                Expanded(
                    child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: FitnessText(benefit,
                            style:
                                const TextStyle(fontSize: 13, height: 1.35)))),
              ])),
        const SizedBox(height: 2),
        Container(height: 1, color: const Color(0x14FFFFFF)),
        const SizedBox(height: 10),
        const FitnessText(
            'Every monthly or yearly period includes full access to all of the above.',
            style: TextStyle(
                fontSize: 11.5, height: 1.4, color: FitnessTheme.muted)),
      ]));
}

class _PlanChoice extends StatelessWidget {
  final String interval;
  final MembershipOffer offer;
  final bool selected;

  /// Members see the plans as a price list: no radio, and [selected] marks
  /// the plan they are on as "Current plan".
  final bool member;
  final int? savings;
  final VoidCallback? onTap;
  const _PlanChoice(
      {super.key,
      required this.interval,
      required this.offer,
      required this.selected,
      this.member = false,
      this.savings,
      this.onTap});
  @override
  Widget build(BuildContext context) {
    final annual = interval == 'annual';
    final month = NumberFormat.simpleCurrency(
            name: offer.currencyCode,
            locale: Localizations.localeOf(context).toLanguageTag())
        .format(offer.amount / 12);
    final title = offer.product.title.trim();
    // Large text sizes stack the price under the plan name instead of
    // squeezing it beside the name.
    final side = MediaQuery.textScalerOf(context).scale(10) <= 12.5;
    // App Review 3.1.2: the billed amount is the largest price on the card;
    // the monthly breakdown and the savings badge stay smaller.
    final amount = Text(offer.price,
        style: const TextStyle(
            fontSize: 28,
            height: 1.05,
            fontWeight: FontWeight.w700,
            letterSpacing: -.8));
    final per = FitnessText(annual ? '/year' : '/month',
        style: const TextStyle(fontSize: 12, color: FitnessTheme.muted));
    final Widget price = side
        ? Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [amount, const SizedBox(width: 3), per])
        : Wrap(
            spacing: 3,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [amount, per]);
    final name =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FitnessText(annual ? 'Yearly' : 'Monthly',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            if ((member && selected) || (annual && savings != null))
              Container(
                  key: member && selected
                      ? const ValueKey('membership-current')
                      : null,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: _chip, borderRadius: BorderRadius.circular(99)),
                  child: FitnessText(
                      member && selected ? 'Current plan' : 'Save {percent}%',
                      values: {'percent': savings ?? 0},
                      style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.black))),
          ]),
      // App Review 3.1.2: show the auto-renewing subscription's name as set
      // in the store.
      if (title.isNotEmpty) ...[
        const SizedBox(height: 3),
        Text(title,
            key: ValueKey('membership-$interval-title'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 11, height: 1.3, color: FitnessTheme.muted)),
      ],
    ]);
    return Semantics(
        button: !member,
        selected: selected,
        child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                    color: selected ? Colors.white : const Color(0x24FFFFFF),
                    width: selected ? 1.6 : 1),
                color: selected ? null : const Color(0xFF0C0C0E),
                gradient: selected
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF25272D), Color(0xFF141417)])
                    : null),
            child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: onTap,
                    child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 18, 16),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(children: [
                                if (!member) ...[
                                  _Radio(selected: selected),
                                  const SizedBox(width: 12),
                                ],
                                Expanded(child: name),
                                if (side) ...[
                                  const SizedBox(width: 12),
                                  price,
                                ],
                              ]),
                              Padding(
                                  padding:
                                      EdgeInsets.only(left: member ? 0 : 34),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (!side) ...[
                                          const SizedBox(height: 10),
                                          price,
                                        ],
                                        const SizedBox(height: 10),
                                        FitnessText(
                                            annual
                                                ? '12 months of training plans, workouts, nutrition tracking and body scans · {price}/month, billed yearly'
                                                : '1 month of training plans, workouts, nutrition tracking and body scans · billed monthly',
                                            values: {'price': month},
                                            style: const TextStyle(
                                                fontSize: 11.5,
                                                height: 1.4,
                                                color: FitnessTheme.muted)),
                                      ])),
                            ]))))));
  }
}

class _Radio extends StatelessWidget {
  final bool selected;
  const _Radio({required this.selected});
  @override
  Widget build(BuildContext context) => AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? Colors.white : Colors.transparent,
          border: Border.all(
              color: selected ? Colors.white : FitnessTheme.muted, width: 1.5)),
      child: selected
          ? Center(
              child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                      color: Colors.black, shape: BoxShape.circle)))
          : null);
}

/// App Review 3.1.2: the subscription's name, length, price, what the price
/// buys, and how renewal and cancellation work, next to the purchase button.
class _SubscriptionTerms extends StatelessWidget {
  /// Each plan to describe: its interval, offer and renewal price.
  final List<(String, MembershipOffer, String)> plans;
  final bool trial;

  /// Members already bought, so both plans are described and the
  /// "charged at purchase" line is left out.
  final bool member;
  final String store;
  const _SubscriptionTerms(
      {required this.plans,
      required this.trial,
      required this.store,
      this.member = false});
  @override
  Widget build(BuildContext context) {
    const style =
        TextStyle(fontSize: 11.5, height: 1.45, color: FitnessTheme.muted);
    return _Panel(
        key: const ValueKey('membership-terms'),
        raised: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const FitnessText('Subscription details',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          for (final (interval, offer, price) in plans) ...[
            FitnessText(
                interval == 'annual'
                    ? '{name} is a 1-year subscription that renews automatically for {price}. It includes training plans, guided workouts, nutrition tracking and body scans for the whole year.'
                    : '{name} is a 1-month subscription that renews automatically for {price}. It includes training plans, guided workouts, nutrition tracking and body scans for the whole month.',
                values: {
                  'name': offer.product.title.trim().isNotEmpty
                      ? offer.product.title.trim()
                      : fitnessText(
                          context,
                          interval == 'annual'
                              ? 'Setcraft yearly membership'
                              : 'Setcraft monthly membership'),
                  'price': price
                },
                style: style),
            const SizedBox(height: 6),
          ],
          if (!member) ...[
            FitnessText(
                trial
                    ? 'It starts with a 14-day free trial. Payment is charged to your {store} account when the trial ends.'
                    : 'Payment is charged to your {store} account at confirmation of purchase.',
                values: {'store': store},
                style: style),
            const SizedBox(height: 6),
          ],
          FitnessText(
              'The subscription renews at the same price unless it is canceled at least 24 hours before the end of the current period. Manage or cancel it anytime in your {store} account settings.',
              values: {'store': store},
              style: style),
        ]));
  }
}

class _AvailabilityNotice extends StatelessWidget {
  final SubscriptionCatalogIssue issue;
  final String store;
  final String? detail;
  const _AvailabilityNotice(
      {required this.issue, required this.store, this.detail});
  @override
  Widget build(BuildContext context) {
    final title = switch (issue) {
      SubscriptionCatalogIssue.mobileOnly => 'Continue on your phone',
      SubscriptionCatalogIssue.setupPending =>
        'Payment is unavailable right now',
      SubscriptionCatalogIssue.storeUnavailable => 'Connect to {store}',
      SubscriptionCatalogIssue.productsMissing =>
        'Membership is unavailable right now',
      SubscriptionCatalogIssue.connection => 'Check your connection',
    };
    final text = switch (issue) {
      SubscriptionCatalogIssue.mobileOnly =>
        'Membership is available in the iOS and Android app',
      SubscriptionCatalogIssue.setupPending =>
        'Your plan is saved · Please try again later',
      SubscriptionCatalogIssue.storeUnavailable => 'Open {store} and try again',
      SubscriptionCatalogIssue.productsMissing => 'Please try again shortly',
      SubscriptionCatalogIssue.connection =>
        detail ?? 'Please try again shortly',
    };
    return Semantics(
        liveRegion: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FitnessText(title,
              values: {'store': store},
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          FitnessText(text,
              values: {'store': store},
              style: const TextStyle(
                  fontSize: 12, height: 1.4, color: FitnessTheme.muted)),
        ]));
  }
}

class _TrialTimeline extends StatelessWidget {
  final String price;
  const _TrialTimeline({required this.price});
  @override
  Widget build(BuildContext context) {
    const rows = [
      ('Day 1', 'Explore your full plan', Icons.lock_open_rounded),
      ('Day 12', "We'll email you a reminder", Icons.mark_email_unread_rounded),
      ('Day 14', 'Your membership begins', Icons.check_rounded),
    ];
    return _Panel(
        key: const ValueKey('membership-trial-timeline'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const FitnessText('How your free trial works',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          for (var i = 0; i < rows.length; i++)
            IntrinsicHeight(
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  SizedBox(
                      width: 28,
                      child: Column(children: [
                        Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                                color: _chip, shape: BoxShape.circle),
                            child: Icon(rows[i].$3,
                                size: 15, color: Colors.black)),
                        if (i < rows.length - 1)
                          Expanded(
                              child: Container(
                                  width: 1.5, color: const Color(0x40FFFFFF))),
                      ])),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Padding(
                          padding: EdgeInsets.only(
                              top: 3, bottom: i == rows.length - 1 ? 0 : 18),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                FitnessText(rows[i].$1,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 3),
                                FitnessText(rows[i].$2,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        height: 1.4,
                                        color: FitnessTheme.muted)),
                                // Day 14: the price billed once the trial
                                // is over.
                                if (i == rows.length - 1) ...[
                                  const SizedBox(height: 3),
                                  Text(price,
                                      key: const ValueKey(
                                          'membership-trial-price'),
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: FitnessTheme.silver)),
                                ],
                              ]))),
                ])),
        ]));
  }
}
