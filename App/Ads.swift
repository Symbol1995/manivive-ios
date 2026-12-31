import SwiftUI
import StoreKit
import GoogleMobileAds
import UserMessagingPlatform

@MainActor final class Ads: NSObject, ObservableObject, FullScreenContentDelegate {
    private static let sampleAppID = "ca-app-pub-3940256099942544~1458002511"
    private static let releaseAppID = "ca-app-pub-7744346422044001~4317068114"
    private static var configuredAppID: String { Bundle.main.object(forInfoDictionaryKey:"GADApplicationIdentifier") as? String ?? "" }
    static var bannerID: String {
        #if DEBUG
        return "ca-app-pub-3940256099942544/2435281174"
        #else
        return "ca-app-pub-7744346422044001/3831505462"
        #endif
    }
    private static var interstitialID: String {
        #if DEBUG
        return "ca-app-pub-3940256099942544/4411468910"
        #else
        return "ca-app-pub-7744346422044001/3480151671"
        #endif
    }
    private static var rewardedID: String {
        #if DEBUG
        return "ca-app-pub-3940256099942544/1712485313"
        #else
        return "ca-app-pub-7744346422044001/5302846727"
        #endif
    }
    private static func adBuildAllowed() async -> Bool {
        #if DEBUG
        return configuredAppID == sampleAppID
        #elseif targetEnvironment(simulator)
        return false
        #else
        guard configuredAppID == releaseAppID,
              (Bundle.main.object(forInfoDictionaryKey:"ManiViveProductionAdsEnabled") as? String) == "YES" else { return false }
        do {
            if case .verified(let transaction) = try await AppTransaction.shared,
               transaction.environment == .production,
               transaction.bundleID == Bundle.main.bundleIdentifier {
                return true
            }
        } catch { }
        return false
        #endif
    }
    @Published private(set) var ready=false
    @Published private(set) var rewardReady=false
    @Published private(set) var privacyRequired=false
    private var interstitial:InterstitialAd?
    private var rewarded:RewardedAd?
    private var pacing=AdPacing()
    private var started=false
    private var adult=false
    private weak var purchases: Purchases?
    private var adsAllowed: Bool { purchases?.allowsAds == true }
    private var generation = UUID()
    private var verifiedAdBuild = false
    private var freshConsent = false
    private func clearAds() {
        ready=false; rewardReady=false; interstitial=nil; rewarded=nil
    }
    func configure(adult:Bool, purchases:Purchases) async {
        self.adult=adult;self.purchases=purchases
        generation=UUID()
        let attempt=generation
        freshConsent=false
        clearAds()
        guard adult,adsAllowed else {return}
        verifiedAdBuild=false
        guard await Self.adBuildAllowed(),generation==attempt,self.adult,self.adsAllowed,!Task.isCancelled else {return}
        verifiedAdBuild=true
        UserDefaults.standard.set(0, forKey: "gad_has_consent_for_cookies")
        let params=RequestParameters()
        params.isTaggedForUnderAgeOfConsent=false
        do {
            try await ConsentInformation.shared.requestConsentInfoUpdate(with:params)
            guard generation==attempt,self.adult,self.adsAllowed,!Task.isCancelled else {return}
            privacyRequired=ConsentInformation.shared.privacyOptionsRequirementStatus == .required
            try await ConsentForm.loadAndPresentIfRequired(from:nil)
        } catch { return }
        guard generation==attempt,self.adult,self.adsAllowed,!Task.isCancelled else {return}
        freshConsent=true
        privacyRequired=ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        guard ConsentInformation.shared.canRequestAds else {return}
        enableSDKIfNeeded()
        ready=true
        await preload()
    }
    private func enableSDKIfNeeded() {
        UserDefaults.standard.set(0, forKey: "gad_has_consent_for_cookies")
        if !started {
            // Limited ads disable identifier-dependent features. UMP still determines lawful delivery.
            let configuration = MobileAds.shared.requestConfiguration
            configuration.setPublisherFirstPartyIDEnabled(false)
            configuration.maxAdContentRating = GADMaxAdContentRating.general
            configuration.publisherPrivacyPersonalizationState = .disabled
            configuration.coarseLocationCollectionEnabled = false
            MobileAds.shared.start(completionHandler:nil)
            started=true
        }
    }
    func privacy() async {
        guard verifiedAdBuild,privacyRequired else {return}
        let attempt = generation
        clearAds()
        do { try await ConsentForm.presentPrivacyOptionsForm(from:nil) } catch {return}
        guard generation==attempt,freshConsent,adult,adsAllowed,ConsentInformation.shared.canRequestAds else {return}
        enableSDKIfNeeded()
        ready=true
        await preload()
    }
    static func request() -> Request {
        let r=Request(), extra=Extras()
        extra.additionalParameters=["npa":"1"]
        r.register(extra)
        return r
    }
    func preload() async {
        guard ready,verifiedAdBuild,freshConsent,adult,adsAllowed,ConsentInformation.shared.canRequestAds else { return }
        let attempt=generation
        if interstitial==nil {
            let loaded=try? await InterstitialAd.load(with:Self.interstitialID,request:Self.request())
            guard generation==attempt,ready,freshConsent,adult,adsAllowed,ConsentInformation.shared.canRequestAds,!Task.isCancelled else {return}
            interstitial=loaded
            interstitial?.fullScreenContentDelegate=self
        }
        if rewarded==nil {
            let loaded=try? await RewardedAd.load(with:Self.rewardedID,request:Self.request())
            guard generation==attempt,ready,freshConsent,adult,adsAllowed,ConsentInformation.shared.canRequestAds,!Task.isCancelled else {return}
            rewarded=loaded
            rewarded?.fullScreenContentDelegate=self
        }
        rewardReady=rewarded != nil && ready
    }
    func completedDesign() {
        guard ready,verifiedAdBuild,freshConsent,adult,adsAllowed,ConsentInformation.shared.canRequestAds,pacing.recordCompletion(),let ad=interstitial else { return }
        pacing.didPresent();interstitial=nil;ad.present(from:nil)
    }
    func reward(_ earned:@escaping()->Void) {
        guard ready,verifiedAdBuild,freshConsent,adult,adsAllowed,ConsentInformation.shared.canRequestAds,let ad=rewarded else { return }
        rewarded=nil;rewardReady=false
        ad.present(from:nil,userDidEarnRewardHandler:earned)
    }
    func adDidDismissFullScreenContent(_ ad:FullScreenPresentingAd) { Task { await preload() } }
    func ad(_ ad:FullScreenPresentingAd,didFailToPresentFullScreenContentWithError error:Error) { Task { await preload() } }
}
struct Banner: UIViewRepresentable {
    func makeUIView(context:Context)->BannerView {
        let banner=BannerView(adSize:AdSizeBanner)
        banner.adUnitID=Ads.bannerID
        banner.rootViewController=UIApplication.shared.connectedScenes.compactMap{$0 as? UIWindowScene}.flatMap{$0.windows}.first(where:{$0.isKeyWindow})?.rootViewController
        banner.load(Ads.request())
        return banner
    }
    func updateUIView(_ uiView:BannerView,context:Context) {}
}
