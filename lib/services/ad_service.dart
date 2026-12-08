import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Service for handling Google Mobile Ads setup and logic.
class AdService {
  /// Initializes Google Mobile Ads SDK with child-directed settings (COPPA & G content rating).
  Future<void> initialize() async {
    final RequestConfiguration requestConfiguration = RequestConfiguration(
        // tagForChildDirectedTreatment: TagForChildDirectedTreatment.yes,
        // tagForUnderAgeOfConsent: TagForUnderAgeOfConsent.yes,
        // maxAdContentRating: MaxAdContentRating.g,
        testDeviceIds: [
          '46C0DB15A9FA6A4F25279356D6DAB1BC',
          '1C06E5A48937F0CFF56867998657D82D'
        ]);

    await MobileAds.instance.updateRequestConfiguration(requestConfiguration);
    await MobileAds.instance.initialize();
  }

  /// The test ad unit ID for Android banner ads.
  final String _androidBannerAdUnitId =
      'ca-app-pub-6085838191865376/4268119199';

  /// The test ad unit ID for iOS banner ads.
  final String _iosBannerAdUnitId = 'ca-app-pub-6085838191865376/4268119199';

  /// The test ad unit ID for Android interstitial ads.
  final String _androidInterstitialAdUnitId =
      'ca-app-pub-6085838191865376/6822878775';

  /// The test ad unit ID for iOS interstitial ads.
  final String _iosInterstitialAdUnitId =
      'ca-app-pub-6085838191865376/6822878775';

  InterstitialAd? _interstitialAd;

  String get bannerAdUnitId {
    if (kDebugMode) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/6300978111'
          : 'ca-app-pub-3940256099942544/2934735716';
    }
    return Platform.isAndroid ? _androidBannerAdUnitId : _iosBannerAdUnitId;
  }

  String get interstitialAdUnitId {
    if (kDebugMode) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/1033173712'
          : 'ca-app-pub-3940256099942544/4411468910';
    }
    return Platform.isAndroid
        ? _androidInterstitialAdUnitId
        : _iosInterstitialAdUnitId;
  }

  /// Creates and loads a banner ad.
  BannerAd createBannerAd({
    required VoidCallback onAdLoaded,
    required Function(LoadAdError) onAdFailedToLoad,
  }) {
    return BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => onAdLoaded(),
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          onAdFailedToLoad(error);
        },
      ),
    )..load();
  }

  /// Loads an interstitial ad.
  void loadInterstitialAd() {
    if (_interstitialAd != null) return;
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _interstitialAd!.fullScreenContentCallback =
              FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              loadInterstitialAd();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              loadInterstitialAd();
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('InterstitialAd failed to load: $error');
        },
      ),
    );
  }

  /// Shows the loaded interstitial ad.
  void showInterstitialAd() {
    if (_interstitialAd != null) {
      _interstitialAd!.show();
      _interstitialAd = null;
    } else {
      debugPrint('Warning: attempt to show interstitial before loaded.');
    }
  }
}
