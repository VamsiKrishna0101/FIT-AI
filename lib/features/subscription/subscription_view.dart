import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/components/liquid_chrome_button.dart';
import '../../core/localization/fitness_copy.dart';
import '../../core/localization/fitness_text.dart';
import '../../core/theme/fitness_theme.dart';
import 'pro_access.dart';
import 'subscription_service.dart';

/// The Setcraft Pro paywall: free and Pro side by side, then the two plans.
/// With a [feature] it is the short sheet a free member sees at a Pro action.
class SubscriptionView extends StatefulWidget {
  final SubscriptionService? service;
  final FutureOr<void> Function()? onContinue;

  /// "Continue free". Without it, that button only closes this screen.
  final VoidCallback? onContinueFree;
  final Future<bool> Function()? beforePurchase;
  final SubscriptionPreparation? preparation;
  final ProFeature? feature;
  const SubscriptionView(
      {super.key,
      this.service,
      this.onContinue,
      this.onContinueFree,
      this.beforePurchase,
      this.preparation,
      this.feature});
  @override
  State<SubscriptionView> createState() => _SubscriptionViewState();
}

class _SubscriptionViewState extends State<SubscriptionView> {
  late final service = widget.service ?? SubscriptionService.shared;
  String _interval = 'annual';
  String? _loadError;
  bool _refreshing = false, _purchasing = false;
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

  Future<void> _useSavedCode() async {
    if (service.busy) return;
    _awaitingUnlock = true;
    await service.redeemSavedCode();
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

  /// Close goes back when there is a screen behind, such as the plan preview.
  void _close() =>
      Navigator.canPop(context) ? Navigator.maybePop(context) : _continueFree();

  void _continueFree() {
    if (widget.onContinueFree != null) {
      widget.onContinueFree!();
    } else {
      Navigator.maybePop(context);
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

  bool get _unlocked => service.access?.hasAccess == true;
  bool get _paying => _purchasing || service.busy || _continuing;
  bool get _busy => _refreshing || _paying;

  @override
  Widget build(BuildContext context) => FitnessTheme(
      child: AnimatedBuilder(
          animation: service,
          builder: (context, _) =>
              widget.feature == null ? _page() : _sheet(widget.feature!)));

  Widget _page() {
    final canLeave = widget.onContinueFree != null || Navigator.canPop(context);
    final media = MediaQuery.of(context);
    // On a short phone the prices and the code button come first, so they never
    // start below the buttons. Some languages have a taller footer.
    final tallFooter = const {'de', 'fr', 'es', 'it'}
        .contains(Localizations.localeOf(context).languageCode);
    final short =
        media.size.height - media.padding.vertical < (tallFooter ? 810 : 740);
    return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                              padding: const EdgeInsets.fromLTRB(20, 0, 9, 0),
                              child: Row(children: [
                                const Expanded(
                                    child: Text('Setcraft Pro',
                                        style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: -.3))),
                                if (canLeave)
                                  _closeButton()
                                else
                                  const SizedBox(height: 44),
                              ])),
                          Expanded(
                              child: ListView(
                                  key: const ValueKey('membership-scroll'),
                                  padding:
                                      const EdgeInsets.fromLTRB(20, 0, 20, 4),
                                  children: [
                                // The headline stays smaller than the plan
                                // prices: Apple wants the billed amount to be
                                // the most prominent pricing element.
                                FitnessText(
                                    _unlocked
                                        ? 'Your membership is active'
                                        : 'Train free.\nGo further with Pro.',
                                    key: const ValueKey('membership-headline'),
                                    style: const TextStyle(
                                        fontSize: 25,
                                        height: 1.14,
                                        letterSpacing: -.8,
                                        fontWeight: FontWeight.w700)),
                                if (_unlocked) ...[
                                  const SizedBox(height: 8),
                                  FitnessText(_accessSummary(service.access!),
                                      key: const ValueKey('membership-access'),
                                      style: const TextStyle(
                                          fontSize: 13,
                                          height: 1.4,
                                          color: FitnessTheme.muted)),
                                ],
                                const SizedBox(height: 10),
                                // App Review 3.1.2(c): what the subscription
                                // includes and what each period costs is shown
                                // in every state, members included.
                                if (short) ..._plans(),
                                const _FreeAndPro(),
                                const SizedBox(height: 8),
                                if (!short) ..._plans(),
                              ])),
                          Padding(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                              child:
                                  _checkout(offerFree: !_unlocked && canLeave)),
                        ])))));
  }

  Widget _sheet(ProFeature feature) => SafeArea(
      top: false,
      child: SingleChildScrollView(
          key: const ValueKey('pro-sheet'),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // App Review 3.1.2(c): the sheet also names the subscription
                // and says everything it includes, not only what was tapped.
                Row(children: [
                  const Expanded(
                      child: Text('Setcraft Pro',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -.3))),
                  _closeButton()
                ]),
                const SizedBox(height: 4),
                FitnessText(feature.title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        height: 1.16,
                        letterSpacing: -.7,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                // The general sheet has nothing to add to the full list.
                if (feature != ProFeature.any) ...[
                  FitnessText(feature.body,
                      style: const TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: FitnessTheme.muted)),
                  const SizedBox(height: 8),
                ],
                const FitnessText(proIncludes,
                    key: ValueKey('pro-sheet-includes'),
                    style: TextStyle(
                        fontSize: 14, height: 1.4, color: Colors.white)),
                const SizedBox(height: 16),
                ..._plans(),
                const SizedBox(height: 4),
                _checkout(offerFree: false),
              ])));

  Widget _closeButton() => IconButton(
      key: const ValueKey('membership-close'),
      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
      style: IconButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          minimumSize: const Size(44, 44)),
      onPressed: _paying ? null : _close,
      icon: Container(
          width: 30,
          height: 30,
          decoration: const BoxDecoration(
              color: Color(0xFF1C1C1E), shape: BoxShape.circle),
          child: const Icon(Icons.close_rounded,
              size: 17, color: Color(0xFFC9C9CE))));

  List<Widget> _plans() {
    final issue = _issue;
    return [
      for (final interval in ['annual', 'monthly'])
        if (service.offers[interval] case final offer?)
          Padding(
              padding: const EdgeInsets.only(bottom: 8),
              // Members see a price list with their own plan marked, not a
              // checkout to choose from.
              child: _PlanChoice(
                  key: ValueKey('membership-$interval'),
                  interval: interval,
                  offer: offer,
                  member: _unlocked,
                  savings: !_unlocked && interval == 'annual'
                      ? service.annualSavings
                      : null,
                  selected: interval ==
                      (_unlocked ? service.currentInterval : _interval),
                  onTap: _unlocked || _busy || service.awaitingConfirmation
                      ? null
                      : () => setState(() => _interval = interval))),
      if (_refreshing && service.offers.isEmpty)
        const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: FitnessTheme.silver))),
      if (!_refreshing && issue != null) ...[
        Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: _AvailabilityNotice(
                issue: issue,
                store: service.storeName,
                detail: _loadError ?? service.catalogError)),
        if (issue != SubscriptionCatalogIssue.mobileOnly)
          Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                  key: const ValueKey('membership-retry'),
                  onPressed: _busy ? null : _refresh,
                  child: const FitnessText('Retry'))),
      ],
      if (!_unlocked && service.canRedeemCode) _codeButton(),
    ];
  }

  /// A saved code with a store offer, or null.
  String? get _storeCode {
    final code = service.creatorCode;
    return !_unlocked &&
            code?.usable == true &&
            code!.inAppStore &&
            service.canRedeemCode
        ? code.code
        : null;
  }

  /// Codes always go through Apple: its own sheet to type one, or its own page
  /// for a saved one. Apple shows what the code changes, never this screen.
  Widget _codeButton() {
    final code = _storeCode;
    return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: FilledButton.icon(
            key: ValueKey(code == null
                ? 'membership-redeem-code'
                : 'membership-use-code'),
            onPressed: _busy ? null : (code == null ? _redeem : _useSavedCode),
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF2C2C2E),
                disabledBackgroundColor: const Color(0xFF1C1C1E),
                foregroundColor: Colors.white,
                disabledForegroundColor: FitnessTheme.muted,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                minimumSize: const Size.fromHeight(46),
                shape: const StadiumBorder()),
            icon: const Icon(Icons.local_offer_outlined, size: 18),
            label: FitnessText(code == null ? 'Have a code?' : 'Use {code}',
                values: {if (code != null) 'code': code},
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -.2))));
  }

  Widget _checkout({required bool offerFree}) {
    final offer = service.offers[_interval];
    final issue = _issue;
    final pending = service.awaitingConfirmation;
    final annual = _interval == 'annual';
    final trial = !_unlocked && issue == null && offer?.hasTrial == true;
    // Opened from Settings (no onContinue): members manage their subscription
    // here instead of being sent into the app.
    final manage = _unlocked && widget.onContinue == null;
    final message = service.error ?? service.notice;
    final code = service.creatorCode;
    final savedCode = !_unlocked && code?.usable == true ? code!.code : null;
    const note =
        TextStyle(fontSize: 12, height: 1.35, color: FitnessTheme.muted);
    // Very large text would let the fixed footer cover the plans, so it grows
    // only up to 130%.
    return MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (message != null)
                Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Semantics(
                        liveRegion: true,
                        child: FitnessText(message,
                            textAlign: TextAlign.center, style: note))),
              if (!_unlocked && offer != null)
                Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FitnessText(
                        trial
                            ? '14 days free, then {price}'
                            : 'Billed {price} · auto-renews',
                        key: const ValueKey('membership-billing'),
                        values: {
                          'price':
                              '${offer.price}/${fitnessText(context, annual ? 'year' : 'month')}'
                        },
                        textAlign: TextAlign.center,
                        style: note)),
              LiquidChromeButton(
                  key: const ValueKey('membership-primary-action'),
                  title: pending
                      ? 'Waiting for confirmation'
                      : _unlocked
                          ? manage
                              ? 'Manage subscription'
                              : 'Open my plan'
                          : trial
                              ? 'Start my 14-day trial'
                              : annual
                                  ? 'Continue with yearly'
                                  : 'Continue with monthly',
                  loadingTitle: _refreshing
                      ? 'Loading prices'
                      : _continuing
                          ? 'Opening your plan'
                          : _managing
                              ? 'Opening subscription settings'
                              : 'Opening checkout',
                  height: 50,
                  pill: true,
                  solid: true,
                  showArrow: false,
                  isLoading: _busy,
                  onPressed: _busy || pending
                      ? null
                      : _unlocked
                          ? manage
                              ? _manage
                              : _continue
                          : service.plansAvailable && issue == null
                              ? _purchase
                              : null),
              if (offerFree)
                Padding(
                    padding: const EdgeInsets.only(top: 9),
                    child: OutlinedButton(
                        key: const ValueKey('membership-continue-free'),
                        onPressed: _paying ? null : _continueFree,
                        style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            disabledForegroundColor: FitnessTheme.muted,
                            side: const BorderSide(
                                color: Colors.white, width: 1.5),
                            minimumSize: const Size(0, 50),
                            shape: const StadiumBorder()),
                        child: const FitnessText('Continue free',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -.2)))),
              if (offer != null)
                Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: FitnessText(
                        'Renews automatically until canceled. Cancel in {store} settings at least 24 hours before renewal.',
                        key: const ValueKey('membership-terms'),
                        values: {'store': service.storeName},
                        textAlign: TextAlign.center,
                        style: note.copyWith(fontSize: 11))),
              Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    _link('Restore', _restore),
                    // Only that a code is saved. What it changes is for the
                    // store to show, never this screen.
                    if (savedCode != null && _storeCode == null)
                      FitnessText('Code {code} saved',
                          key: const ValueKey('membership-saved-code'),
                          values: {'code': savedCode},
                          style: const TextStyle(
                              fontSize: 11, color: FitnessTheme.muted)),
                    _link('Terms of Use (EULA)',
                        () => service.openLegal('termsUrl')),
                    _link('Privacy Policy',
                        () => service.openLegal('privacyUrl')),
                  ]),
            ]));
  }

  Widget _link(String label, VoidCallback action) => TextButton(
      style: TextButton.styleFrom(
          foregroundColor: FitnessTheme.muted,
          padding: const EdgeInsets.symmetric(horizontal: 1),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          minimumSize: const Size(36, 36)),
      onPressed: _busy ? null : action,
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

/// Each row of the table and whether the free version has it. Keep this in
/// step with what the server allows without a membership.
const membershipRows = [
  ('Workouts and set logging', true),
  ('Progress and Mochi XP', true),
  ('AI weekly plans', false),
  ('Food and water tracking', false),
  ('Recovery check-ins', false),
  ('Saved routines', false),
  ('Mochi shop', false),
];

/// The Pro rows above as one sentence, for the short sheet.
const proIncludes =
    'Includes AI weekly plans, food and water tracking, recovery check-ins, saved routines and the Mochi shop.';

class _FreeAndPro extends StatelessWidget {
  const _FreeAndPro();

  Widget _row(Widget name, Widget free, Widget pro) => Row(children: [
        Expanded(child: name),
        SizedBox(width: 60, child: Center(child: free)),
        SizedBox(width: 48, child: Center(child: pro)),
      ]);

  @override
  Widget build(BuildContext context) => Container(
      key: const ValueKey('membership-included'),
      padding: const EdgeInsets.fromLTRB(16, 2, 8, 2),
      decoration: BoxDecoration(
          color: const Color(0xFF111113),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0x1CFFFFFF))),
      child: Column(children: [
        ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 30),
            child: _row(
                const SizedBox(),
                const FittedBox(
                    child: FitnessText('Free',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: FitnessTheme.muted))),
                const FittedBox(child: ProPill()))),
        for (final (name, free) in membershipRows)
          Semantics(
              label:
                  '${fitnessText(context, name)}: ${free ? '${fitnessText(context, 'Free')}, ' : ''}Pro',
              excludeSemantics: true,
              child: Container(
                  constraints: const BoxConstraints(minHeight: 26),
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  decoration: const BoxDecoration(
                      border:
                          Border(top: BorderSide(color: Color(0x14FFFFFF)))),
                  child: _row(
                      FitnessText(name,
                          style: const TextStyle(
                              fontSize: 13.5, height: 1.3, letterSpacing: -.1)),
                      free
                          ? const _Check()
                          : Container(
                              width: 11,
                              height: 1.6,
                              color: const Color(0xFF5A5A5E)),
                      const _Check()))),
      ]));
}

class _Check extends StatelessWidget {
  const _Check();
  @override
  Widget build(BuildContext context) =>
      const Icon(Icons.check_rounded, size: 18, color: Colors.white);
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
    final current = member && selected;
    // Large text sizes stack the price under the plan name instead of
    // squeezing it beside the name.
    final side = MediaQuery.textScalerOf(context).scale(10) <= 12.5;
    // App Review 3.1.2: the billed amount is the largest price on the screen.
    final amount = Text(offer.price,
        style: const TextStyle(
            fontSize: 27,
            height: 1.1,
            fontWeight: FontWeight.w700,
            letterSpacing: -.8));
    final per = FitnessText(annual ? '/year' : '/month',
        style: const TextStyle(fontSize: 12, color: FitnessTheme.muted));
    final Widget price = side
        ? Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [amount, const SizedBox(width: 2), per])
        : Wrap(
            spacing: 3,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [amount, per]);
    return Semantics(
        button: !member,
        selected: selected,
        child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: selected ? Colors.white : const Color(0x24FFFFFF),
                    width: selected ? 1.6 : 1),
                color: selected
                    ? const Color(0xFF1C1C1F)
                    : const Color(0xFF0C0C0E)),
            child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: onTap,
                    child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 11, 15, 11),
                        child: Row(children: [
                          if (!member) ...[
                            _Radio(selected: selected),
                            const SizedBox(width: 11),
                          ],
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Wrap(
                                    spacing: 7,
                                    runSpacing: 3,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      FitnessText(annual ? 'Yearly' : 'Monthly',
                                          style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: -.2)),
                                      if (current || savings != null)
                                        Container(
                                            key: current
                                                ? const ValueKey(
                                                    'membership-current')
                                                : null,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(99)),
                                            child: FitnessText(
                                                current
                                                    ? 'Current plan'
                                                    : 'Save {percent}%',
                                                values: {
                                                  'percent': savings ?? 0
                                                },
                                                style: const TextStyle(
                                                    fontSize: 10.5,
                                                    height: 1.2,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.black))),
                                    ]),
                                const SizedBox(height: 2),
                                FitnessText(
                                    annual
                                        ? '12 months of full Pro'
                                        : '1 month of full Pro',
                                    style: const TextStyle(
                                        fontSize: 11.5,
                                        height: 1.35,
                                        color: FitnessTheme.muted)),
                                if (!side) ...[
                                  const SizedBox(height: 6),
                                  price
                                ],
                              ])),
                          if (side) ...[const SizedBox(width: 8), price],
                        ]))))));
  }
}

class _Radio extends StatelessWidget {
  final bool selected;
  const _Radio({required this.selected});
  @override
  Widget build(BuildContext context) => AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 21,
      height: 21,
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
