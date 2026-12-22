import 'package:purchases_flutter/purchases_flutter.dart' as rc;
import 'package:purchases_ui_flutter/purchases_ui_flutter.dart';
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';
import 'package:in_app_purchase_storekit/store_kit_wrappers.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/secure_session_store.dart';

class SubscriptionAccess {
  final Map<String, dynamic> data;
  final Stopwatch _elapsed = Stopwatch()..start();
  SubscriptionAccess(this.data);
  String get state => data['state'] as String? ?? 'unavailable';
  bool get trialAvailable => state == 'available';
  bool get billingReady => data['billingReady'] == true;
  DateTime? get trialEnd => DateTime.tryParse('${data['trialEndsAt'] ?? ''}');
  DateTime? get paidEnd => DateTime.tryParse('${data['paidUntil'] ?? ''}');
  DateTime? get _serverTime => DateTime.tryParse('${data['serverTime'] ?? ''}');
  DateTime get now => (_serverTime ?? DateTime.now()).add(_elapsed.elapsed);
  bool get hasAccess =>
      _serverTime != null &&
      ((state == 'trial' && trialEnd?.isAfter(now) == true) ||
          (state == 'active' && paidEnd?.isAfter(now) == true));
  bool get legacyTrial => state == 'trial' && data['trialSource'] != 'store';
  int get daysRemaining => trialEnd == null
      ? 0
      : (trialEnd!.difference(now).inSeconds / 86400).ceil().clamp(0, 14);
}

/// The creator code this account keeps for later. The app never says what a
/// code is worth: only the store shows the price.
@immutable
class CreatorCode {
  final String? code;

  /// False when the code was switched off after it was saved.
  final bool usable;

  /// The same code exists in the App Store, so Apple's page can open with it.
  final bool inAppStore;

  /// Codes can be added or changed until the first subscription.
  final bool canChange;
  const CreatorCode(
      {this.code,
      this.usable = false,
      this.inAppStore = false,
      this.canChange = true});
  static CreatorCode? from(Object? data) => data is Map
      ? CreatorCode(
          code: data['code'] as String?,
          usable: data['usable'] == true,
          inAppStore: data['inAppStore'] == true,
          canChange: data['canChange'] == true)
      : null;
}

/// A free first pricing phase must never replace the renewal price.
@immutable
class MembershipOffer {
  final rc.Package? package;
  final ProductDetails product;
  final String price;
  final double amount;
  final int trialDays;
  const MembershipOffer(
      {this.package,
      required this.product,
      required this.price,
      required this.amount,
      this.trialDays = 0});
  bool get hasTrial => trialDays == 14;
  String get currencyCode => product.currencyCode;
}

/// Reuses a completed check for this transition, only within the same session.
/// The gate still evaluates expiry and keeps its normal refresh protection.
class SubscriptionPreparation {
  final SubscriptionService service;
  final String owner;
  final SubscriptionAccess snapshot;
  final int sessionRevision;
  const SubscriptionPreparation._(
      this.service, this.owner, this.snapshot, this.sessionRevision);
  bool get isCurrent =>
      SecureSessionStore.shared.revision == sessionRevision &&
      service._owner == owner &&
      identical(service.access, snapshot);
}

enum SubscriptionCatalogIssue {
  mobileOnly,
  setupPending,
  storeUnavailable,
  productsMissing,
  connection,
}

class SubscriptionService extends ChangeNotifier {
  static final shared = SubscriptionService();
  final ApiClient api;
  final InAppPurchase? _store;
  InAppPurchase get store => _store ?? InAppPurchase.instance;
  SubscriptionService({ApiClient? api, InAppPurchase? store})
      : api = api ?? ApiClient.shared,
        _store = store;
  SubscriptionAccess? access;
  final products = <String, ProductDetails>{};
  final offers = <String, MembershipOffer>{};
  String? error, notice, _owner;
  bool busy = false, storeReady = false, awaitingConfirmation = false;
  SubscriptionCatalogIssue? catalogIssue;
  String? catalogError;

  /// Null until a server that knows creator codes has answered.
  CreatorCode? creatorCode;

  /// The store product a member is subscribed to, when the store reports it.
  String? activeProductId;

  /// 'annual' or 'monthly' for a member whose plan is known, otherwise null.
  String? get currentInterval {
    final id = activeProductId;
    if (id == null || access?.hasAccess != true) return null;
    for (final offer in offers.entries) {
      final product = offer.value.product.id;
      if (id == product || id.startsWith('$product:')) return offer.key;
    }
    return null;
  }

  Future<void>? _initializing;
  int? _initializingRevision;
  StreamSubscription<List<PurchaseDetails>>? _purchases;
  Future<void> _purchaseQueue = Future.value();
  bool get android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get ios => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  String get storeName => ios ? 'App Store' : 'Google Play';
  bool get plansAvailable =>
      (android || ios) &&
      access?.billingReady == true &&
      storeReady &&
      catalogIssue == null &&
      offers.isNotEmpty;

  bool get _usesRevenueCat => _store == null;
  bool get usesRevenueCat =>
      _usesRevenueCat && access?.data['billingProvider'] == 'revenuecat';
  static bool _rcConfigured = false;
  static String? _rcActiveKey;
  Future<void> _configureRevenueCat() async {
    final user = await SecureSessionStore.shared.userId;
    if (user == null) throw StateError('Please sign in again.');
    final key = ios
        ? const String.fromEnvironment('REVENUECAT_IOS_KEY',
            defaultValue: 'appl_JeWpuFoZFkyUzLKctzvLubqjHYi')
        : const String.fromEnvironment('REVENUECAT_ANDROID_KEY',
            defaultValue: 'goog_TjCyRQNurkiEiFOdMSNaaIBcncs');
    if (key.isEmpty) {
      throw StateError('Store billing is not configured for this release.');
    }
    if (!_rcConfigured || _rcActiveKey != key) {
      await rc.Purchases.configure(
          rc.PurchasesConfiguration(key)..appUserID = user);
      _rcConfigured = true;
      _rcActiveKey = key;
    } else if (await rc.Purchases.appUserID != user) {
      await rc.Purchases.logIn(user);
    }
  }

  Future<void> _syncRevenueCat(String owner) async {
    if (owner != await SecureSessionStore.shared.userId) return;
    final result = await api
        .post<Map<String, dynamic>>('/api/subscription/revenuecat/sync');
    if (owner != await SecureSessionStore.shared.userId) return;
    creatorCode =
        CreatorCode.from(result.data!['data']['creatorCode']) ?? creatorCode;
    access =
        SubscriptionAccess(Map<String, dynamic>.from(result.data!['data']));
    notifyListeners();
  }

  void _listen() {
    if (_usesRevenueCat) return;
    if ((!android && !ios) || _purchases != null) return;
    _purchases = store.purchaseStream.listen((purchases) {
      _purchaseQueue = _purchaseQueue
          .then((_) => _verify(purchases))
          .catchError((Object failure) {
        error = message(failure);
        awaitingConfirmation = false;
        notifyListeners();
      });
    }, onError: (Object failure) {
      error = message(failure);
      awaitingConfirmation = false;
      notifyListeners();
    });
  }

  Future<void> initialize() async {
    final revision = SecureSessionStore.shared.revision;
    if (_initializing != null && _initializingRevision == revision) {
      return _initializing!;
    }
    final pending = _initialize();
    _initializing = pending;
    _initializingRevision = revision;
    try {
      await pending;
    } finally {
      if (identical(_initializing, pending)) _initializing = null;
    }
  }

  Future<void> _initialize() async {
    _listen();
    await refresh();
    if (access?.hasAccess == true) return;
    final owner = _owner;
    final revision = SecureSessionStore.shared.revision;
    try {
      await loadProducts();
    } catch (failure) {
      if (owner != _owner ||
          revision != SecureSessionStore.shared.revision ||
          owner != await SecureSessionStore.shared.userId) {
        return;
      }
      // Keep the last confirmed price visible during a temporary store outage.
      // Checkout stays disabled until a successful catalogue refresh.
      catalogIssue = SubscriptionCatalogIssue.connection;
      catalogError = message(failure);
      notifyListeners();
    }
  }

  Future<SubscriptionPreparation> prepareAccountEntry() async {
    await initialize();
    final owner = await SecureSessionStore.shared.userId;
    final snapshot = access;
    if (owner == null || _owner != owner || snapshot == null) {
      throw StateError('Your session changed. Please sign in again.');
    }
    return SubscriptionPreparation._(
        this, owner, snapshot, SecureSessionStore.shared.revision);
  }

  Future<void> refresh() async {
    final owner = await SecureSessionStore.shared.userId;
    if (_owner != owner) {
      access = null;
      products.clear();
      offers.clear();
      error = null;
      notice = null;
      awaitingConfirmation = false;
      catalogIssue = null;
      catalogError = null;
      activeProductId = null;
      creatorCode = null;
      _owner = owner;
    }
    if (owner == null) {
      notifyListeners();
      return;
    }
    final response = await api.get<Map<String, dynamic>>(
        '/api/subscription/status',
        queryParameters: {'platform': ios ? 'ios' : 'android'});
    if (owner != await SecureSessionStore.shared.userId) return;
    creatorCode = CreatorCode.from(response.data!['data']['creatorCode']);
    access =
        SubscriptionAccess(Map<String, dynamic>.from(response.data!['data']));
    notifyListeners();
  }

  // Compatibility for older callers; new trials always use native checkout.
  Future<void> startTrial() => purchase('annual');
  Future<void> loadProducts() async {
    if (_usesRevenueCat) {
      if (!android && !ios) {
        catalogIssue = SubscriptionCatalogIssue.mobileOnly;
        notifyListeners();
        return;
      }
      final owner = await SecureSessionStore.shared.userId;
      await _configureRevenueCat();
      rc.Offering? offering;
      try {
        final offerings = await rc.Purchases.getOfferings();
        offering = offerings.current ??
            (offerings.all.isNotEmpty ? offerings.all.values.first : null);
      } catch (failure) {
        debugPrint('RevenueCat StoreKit query: ');
      }
      if (owner != await SecureSessionStore.shared.userId) return;
      offers.clear();
      if (offering != null) {
        // Only advertise a trial the store will actually honour: a free
        // 14-day introductory offer the customer has not already used.
        var eligibility = <String, rc.IntroEligibility>{};
        try {
          eligibility =
              await rc.Purchases.checkTrialOrIntroductoryPriceEligibility([
            for (final package in [offering.monthly, offering.annual])
              if (package != null) package.storeProduct.identifier,
          ]);
        } catch (failure) {
          debugPrint('RevenueCat trial eligibility unavailable');
        }
        for (final entry in {
          'monthly': offering.monthly,
          'annual': offering.annual
        }.entries) {
          final package = entry.value;
          if (package == null) continue;
          final p = package.storeProduct;
          offers[entry.key] = MembershipOffer(
              package: package,
              product: ProductDetails(
                  id: p.identifier,
                  title: p.title,
                  description: p.description,
                  price: p.priceString,
                  rawPrice: p.price,
                  currencyCode: p.currencyCode),
              price: p.priceString,
              amount: p.price,
              trialDays: revenueCatTrialDays(p.introductoryPrice,
                          eligibility[p.identifier]?.status) ==
                      14
                  ? 14
                  : 0);
        }
      }
      // Members see which plan they are on.
      activeProductId = null;
      if (access?.hasAccess == true) {
        try {
          final info = await rc.Purchases.getCustomerInfo();
          if (owner != await SecureSessionStore.shared.userId) return;
          activeProductId = info.entitlements.active.values
                  .map((entitlement) => entitlement.productIdentifier)
                  .firstOrNull ??
              info.activeSubscriptions.firstOrNull;
        } catch (failure) {
          debugPrint('RevenueCat customer info unavailable');
        }
      }
      // Prices and trials come only from the store. With no store products the
      // paywall shows an unavailable notice with Retry instead.
      storeReady = true;
      catalogIssue =
          offers.isEmpty ? SubscriptionCatalogIssue.productsMissing : null;
      catalogError = null;
      notifyListeners();
      return;
    }
    _listen();
    final owner = _owner, snapshot = access;
    final revision = SecureSessionStore.shared.revision;
    void unavailable(SubscriptionCatalogIssue issue) {
      products.clear();
      offers.clear();
      storeReady = false;
      catalogIssue = issue;
      catalogError = null;
      notifyListeners();
    }

    if (!android && !ios) {
      unavailable(SubscriptionCatalogIssue.mobileOnly);
      return;
    }
    if (snapshot?.billingReady != true) {
      unavailable(SubscriptionCatalogIssue.setupPending);
      return;
    }
    final available = await store.isAvailable();
    if (owner != _owner ||
        revision != SecureSessionStore.shared.revision ||
        owner != await SecureSessionStore.shared.userId) {
      return;
    }
    if (!available) {
      unavailable(SubscriptionCatalogIssue.storeUnavailable);
      return;
    }
    final ids =
        Map<String, dynamic>.from(snapshot!.data['products'] as Map? ?? {});
    final productIds =
        ids.values.whereType<String>().where((id) => id.isNotEmpty).toSet();
    if (productIds.isEmpty) {
      unavailable(SubscriptionCatalogIssue.productsMissing);
      return;
    }
    final plans =
        Map<String, dynamic>.from(snapshot.data['basePlans'] as Map? ?? {});
    final response = await store.queryProductDetails(productIds);
    if (response.error != null) {
      throw StateError('Could not load $storeName prices. Please retry.');
    }
    final loaded = <String, MembershipOffer>{};
    if (android) {
      for (final interval in ['monthly', 'annual']) {
        for (final product
            in response.productDetails.whereType<GooglePlayProductDetails>()) {
          if (product.id != ids[interval]) continue;
          final offer = googleOffer(product, plans[interval] as String?,
              allowTrial: snapshot.trialAvailable,
              expectedPeriod: interval == 'annual' ? 'P1Y' : 'P1M');
          if (offer != null && (loaded[interval] == null || offer.hasTrial)) {
            loaded[interval] = offer;
          }
        }
      }
    } else {
      // StoreKit 2 provides eligibility; native product metadata provides the
      // exact introductory duration. Neither comes from a hardcoded offer.
      final metadata = await SKRequestMaker()
          .startProductRequest(ids.values.cast<String>().toList());
      for (final interval in ['monthly', 'annual']) {
        final product = response.productDetails
            .where((p) => p.id == ids[interval])
            .firstOrNull;
        if (product == null || product.rawPrice <= 0) continue;
        final native = metadata.products
            .where((p) => p.productIdentifier == product.id)
            .firstOrNull;
        final term = native?.subscriptionPeriod;
        if (term == null ||
            term.numberOfUnits != 1 ||
            term.unit !=
                (interval == 'annual'
                    ? SKSubscriptionPeriodUnit.year
                    : SKSubscriptionPeriodUnit.month)) {
          continue;
        }
        final intro = native?.introductoryPrice;
        final days = intro == null
            ? 0
            : switch (intro.subscriptionPeriod.unit) {
                SKSubscriptionPeriodUnit.day =>
                  intro.subscriptionPeriod.numberOfUnits *
                      intro.numberOfPeriods,
                SKSubscriptionPeriodUnit.week =>
                  intro.subscriptionPeriod.numberOfUnits *
                      intro.numberOfPeriods *
                      7,
                _ => 0,
              };
        final eligible = days == 14 &&
            intro?.paymentMode == SKProductDiscountPaymentMode.freeTrail &&
            double.tryParse(intro?.price ?? '') == 0 &&
            await SK2Product.isIntroductoryOfferEligible(product.id);
        loaded[interval] = MembershipOffer(
            product: product,
            price: product.price,
            amount: product.rawPrice,
            trialDays: eligible ? 14 : 0);
      }
    }
    if (owner != _owner ||
        revision != SecureSessionStore.shared.revision ||
        owner != await SecureSessionStore.shared.userId) {
      return;
    }
    products.clear();
    offers.clear();
    storeReady = true;
    catalogIssue =
        loaded.isEmpty ? SubscriptionCatalogIssue.productsMissing : null;
    catalogError = null;
    offers.addAll(loaded);
    products.addAll(loaded.map((key, value) => MapEntry(key, value.product)));
    notifyListeners();
  }

  @visibleForTesting
  static MembershipOffer? googleOffer(
      GooglePlayProductDetails product, String? basePlan,
      {required bool allowTrial, String? expectedPeriod}) {
    final index = product.subscriptionIndex;
    final details = product.productDetails.subscriptionOfferDetails;
    if (index == null || details == null || index >= details.length) {
      return null;
    }
    final offer = details[index], phases = details[index].pricingPhases;
    if (offer.basePlanId != basePlan || phases.isEmpty) return null;
    final renewal = phases.last;
    if (renewal.priceAmountMicros <= 0 ||
        renewal.recurrenceMode != RecurrenceMode.infiniteRecurring ||
        renewal.priceCurrencyCode != product.currencyCode ||
        (expectedPeriod != null && renewal.billingPeriod != expectedPeriod)) {
      return null;
    }
    final trial = allowTrial &&
        phases.length == 2 &&
        phases.first.priceAmountMicros == 0 &&
        phases.first.billingCycleCount == 1 &&
        ['P2W', 'P14D'].contains(phases.first.billingPeriod);
    if (!trial && (offer.offerId != null || phases.length != 1)) return null;
    return MembershipOffer(
        product: product,
        price: renewal.formattedPrice,
        amount: renewal.priceAmountMicros / 1000000,
        trialDays: trial ? 14 : 0);
  }

  int? get annualSavings {
    final month = offers['monthly'], year = offers['annual'];
    if (month == null ||
        year == null ||
        month.amount <= 0 ||
        month.currencyCode != year.currencyCode) {
      return null;
    }
    final savings = ((1 - year.amount / (month.amount * 12)) * 100).round();
    return savings > 0 ? savings : null;
  }

  Future<void> purchase(String interval) async {
    if (busy || awaitingConfirmation) return;
    if (_usesRevenueCat) {
      await _run(() async {
        final owner = await SecureSessionStore.shared.userId;
        if (owner == null) throw StateError('Please sign in again.');
        await _configureRevenueCat();
        final selected = offers[interval];
        if (selected?.package != null) {
          try {
            await rc.Purchases.purchasePackage(selected!.package!);
          } on PlatformException catch (e) {
            if (e.code == '1' ||
                e.message?.toLowerCase().contains('cancel') == true) {
              return;
            }
            rethrow;
          }
        } else {
          // Trials always go through the App Store / Google Play checkout so a
          // payment method is on file. Never fall back to a server-side trial.
          throw StateError(
              'Subscriptions are temporarily unavailable. Please try again in a moment.');
        }
        await _syncRevenueCat(owner);
        await refresh();
      });
      return;
    }
    await _run(() async {
      _listen();
      await refresh();
      if (access?.hasAccess == true) return;
      if ((!android && !ios) || access?.billingReady != true) {
        throw StateError(
            'Subscriptions are currently unavailable. Please try again later.');
      }
      // Never silently change a displayed free offer to an immediate payment.
      final displayed = offers[interval];
      await loadProducts();
      final selected = offers[interval];
      if (selected == null) {
        throw StateError('This plan is unavailable. Please retry.');
      }
      if (displayed == null ||
          displayed.price != selected.price ||
          displayed.trialDays != selected.trialDays ||
          displayed.currencyCode != selected.currencyCode) {
        throw StateError(
            'Your store offer has changed. Review the updated price and try again.');
      }
      awaitingConfirmation = true;
      final opened = await store.buyNonConsumable(
          purchaseParam: PurchaseParam(
              productDetails: selected.product,
              applicationUserName: (ios
                  ? access!.data['appleAccountId']
                  : access!.data['accountId']) as String));
      if (!opened) {
        awaitingConfirmation = false;
        throw StateError('Could not open $storeName checkout.');
      }
    });
    if (error != null) awaitingConfirmation = false;
  }

  Future<void> restore() => _run(() async {
        if (_usesRevenueCat) {
          final owner = await SecureSessionStore.shared.userId;
          if (owner == null) throw StateError('Please sign in again.');
          await _configureRevenueCat();
          await rc.Purchases.restorePurchases();
          await _syncRevenueCat(owner);
          notice = access?.hasAccess == true
              ? 'Membership restored'
              : 'No active membership found';
          return;
        }
        _listen();
        if ((!android && !ios) || !await store.isAvailable()) {
          throw StateError('Restore purchases is available in the mobile app');
        }
        await store.restorePurchases();
        await refresh();
        notice =
            'Restoring purchases · Your membership will update after verification';
      });
  Future<void> _verify(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.pending) {
        awaitingConfirmation = true;
        notice =
            'Waiting for $storeName confirmation · You can safely return later';
        notifyListeners();
        continue;
      }
      if (purchase.status == PurchaseStatus.error ||
          purchase.status == PurchaseStatus.canceled) {
        awaitingConfirmation = false;
        notice = null;
        error = purchase.status == PurchaseStatus.canceled
            ? null
            : '$storeName could not complete this purchase · Please try again';
        notifyListeners();
        continue;
      }
      if (purchase.status != PurchaseStatus.purchased &&
          purchase.status != PurchaseStatus.restored) {
        continue;
      }
      final owner = await SecureSessionStore.shared.userId;
      if (owner == null) continue;
      if (access == null) await refresh();
      final ids = access?.data['products'];
      if (ids is! Map || !ids.values.contains(purchase.productID)) continue;
      try {
        final response = await api.post<Map<String, dynamic>>(
            '/api/subscription/${ios ? 'ios' : 'android'}/verify',
            data: ios
                ? {
                    'transactionId': purchase.purchaseID,
                    'signedTransaction':
                        purchase.verificationData.serverVerificationData,
                  }
                : {
                    'purchaseToken':
                        purchase.verificationData.serverVerificationData,
                  });
        if (owner != await SecureSessionStore.shared.userId) continue;
        access = SubscriptionAccess(
            Map<String, dynamic>.from(response.data!['data']));
        error = null;
        notice = null;
        awaitingConfirmation = false;
        if ((response.data!['purchaseActive'] == true || ios) &&
            purchase.pendingCompletePurchase) {
          await store.completePurchase(purchase);
        }
      } catch (failure) {
        error = message(failure);
        awaitingConfirmation = false;
      }
      notifyListeners();
    }
  }

  Future<void> saveCreatorCode(String code) => _creatorCode(() => api
      .put<Map<String, dynamic>>('/api/subscription/creator-code',
          data: {'code': code.trim()}));
  Future<void> removeCreatorCode() => _creatorCode(
      () => api.delete<Map<String, dynamic>>('/api/subscription/creator-code'));

  Future<void> _creatorCode(
      Future<Response<Map<String, dynamic>>> Function() request) async {
    final owner = await SecureSessionStore.shared.userId;
    final response = await request();
    if (owner != await SecureSessionStore.shared.userId) return;
    creatorCode = CreatorCode.from(response.data!['data']);
    notifyListeners();
  }

  static String creatorCodeError(Object failure) {
    if (failure is DioException && failure.response?.data is Map) {
      final text = failure.response!.data['error'];
      if (text is String) return text;
    }
    return 'Could not save your code. Check your connection and try again.';
  }

  /// Opens Apple's own page with the saved code filled in. Apple shows the
  /// price there; without that page, Apple's code sheet opens instead.
  Future<void> redeemSavedCode() => _run(() async {
        final code = creatorCode;
        if (!canRedeemCode || code?.code == null || !code!.inAppStore) {
          throw StateError('Codes can be redeemed in the App Store app.');
        }
        final owner = await SecureSessionStore.shared.userId;
        if (owner == null) throw StateError('Please sign in again.');
        await _configureRevenueCat();
        _watchRedemption(owner);
        _syncOnReturn(owner);
        var opened = false;
        try {
          opened = await launchUrl(savedCodeUrl(code.code!),
              mode: LaunchMode.externalApplication);
        } catch (_) {/* Apple's sheet opens below. */}
        if (!opened) {
          _returning?.dispose();
          _returning = null;
          await rc.Purchases.presentCodeRedemptionSheet();
        }
      });

  static Uri savedCodeUrl(String code) => Uri.https('apps.apple.com', '/redeem',
      {'ctx': 'offercodes', 'id': '6831456886', 'code': code});

  AppLifecycleListener? _returning;

  /// A code used in the App Store app reaches this app only after a sync.
  void _syncOnReturn(String owner) {
    _returning?.dispose();
    _returning = AppLifecycleListener(onResume: () {
      _returning?.dispose();
      _returning = null;
      unawaited(rc.Purchases.syncPurchasesForResult()
          .then((_) => _syncRevenueCat(owner))
          .catchError((Object _) {/* Restore and the next refresh remain. */}));
    });
  }

  /// Offer codes (e.g. SANTA) are redeemed in Apple's own sheet, iOS only.
  bool get canRedeemCode => ios && _usesRevenueCat;
  rc.CustomerInfoUpdateListener? _codeListener;

  Future<void> redeemCode() => _run(() async {
        if (!canRedeemCode) {
          throw StateError('Codes can be redeemed in the App Store app.');
        }
        final owner = await SecureSessionStore.shared.userId;
        if (owner == null) throw StateError('Please sign in again.');
        await _configureRevenueCat();
        _watchRedemption(owner);
        // Returns once the sheet is shown, not when a code is redeemed;
        // the listener below syncs access when the purchase lands.
        await rc.Purchases.presentCodeRedemptionSheet();
      });

  void _watchRedemption(String owner) {
    if (_codeListener != null) return;
    _codeListener = (info) {
      if (info.entitlements.active.isEmpty) return;
      _stopWatchingRedemption();
      unawaited(_syncRevenueCat(owner).catchError((Object failure) {
        error = message(failure);
        notifyListeners();
      }));
    };
    rc.Purchases.addCustomerInfoUpdateListener(_codeListener!);
  }

  void _stopWatchingRedemption() {
    final listener = _codeListener;
    if (listener == null) return;
    _codeListener = null;
    rc.Purchases.removeCustomerInfoUpdateListener(listener);
  }

  Future<void> manage() => _run(() async {
        if (_usesRevenueCat) {
          final owner = await SecureSessionStore.shared.userId;
          if (owner == null) throw StateError('Please sign in again.');
          await _configureRevenueCat();
          await RevenueCatUI.presentCustomerCenter();
          await _syncRevenueCat(owner);
          return;
        }
        final uri = ios
            ? Uri.parse('https://apps.apple.com/account/subscriptions')
            : Uri.https('play.google.com', '/store/account/subscriptions');
        if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
          throw StateError('Open $storeName and manage your subscriptions.');
        }
      });
  Future<void> openLegal(String key) => _run(() async {
        final fallback = key == 'termsUrl'
            ? 'https://sites.google.com/view/setcraft-legal/terms-of-use'
            : 'https://sites.google.com/view/setcraft-legal';
        final raw = (access?.data[key] as String?) ?? fallback;
        final uri = Uri.tryParse(raw);
        if (uri == null ||
            uri.scheme != 'https' ||
            !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
          throw StateError(
              'This document is unavailable. Please try again later.');
        }
      });
  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    busy = true;
    error = null;
    notice = null;
    notifyListeners();
    try {
      await action();
    } catch (failure) {
      error = message(failure);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  static String message(Object failure) {
    if (failure is MissingPluginException) {
      return 'Billing is unavailable. Please update Setcraft and try again.';
    }
    if (failure is PlatformException) {
      final detail = failure.message;
      if (detail != null && detail.trim().isNotEmpty) return detail;
    }
    if (failure is DioException && failure.response?.data is Map) {
      final text = failure.response!.data['error'];
      if (text is String) return text;
    }
    if (failure is StateError) return failure.message.toString();
    return 'Could not refresh your membership. Please retry.';
  }

  @override
  void dispose() {
    _purchases?.cancel();
    _returning?.dispose();
    _stopWatchingRedemption();
    super.dispose();
  }
}

/// Days of a free introductory trial, or 0 if the offer is not a free trial
/// or the store says this customer already used it.
int revenueCatTrialDays(rc.IntroductoryPrice? intro,
    [rc.IntroEligibilityStatus? eligibility]) {
  if (intro == null || intro.price != 0) return 0;
  if (eligibility ==
          rc.IntroEligibilityStatus.introEligibilityStatusIneligible ||
      eligibility ==
          rc.IntroEligibilityStatus.introEligibilityStatusNoIntroOfferExists) {
    return 0;
  }
  return switch (intro.periodUnit) {
    rc.PeriodUnit.day => intro.periodNumberOfUnits * intro.cycles,
    rc.PeriodUnit.week => intro.periodNumberOfUnits * intro.cycles * 7,
    _ => 0,
  };
}
