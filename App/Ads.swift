import SwiftUI
import GoogleMobileAds
import UserMessagingPlatform

@MainActor final class Ads: NSObject, ObservableObject, FullScreenContentDelegate {
    static let bannerID="ca-app-pub-3940256099942544/2435281174"
    static let interstitialID="ca-app-pub-3940256099942544/4411468910"
    static let rewardedID="ca-app-pub-3940256099942544/1712485313"
    @Published private(set) var ready=false
    @Published private(set) var rewardReady=false
    @Published private(set) var privacyRequired=false
    private var interstitial:InterstitialAd?
    private var rewarded:RewardedAd?
    private var pacing=AdPacing()
    private var started=false
    private var consentInProgress=false
    private var adult=false
    private var pro=false
    func configure(adult:Bool,pro:Bool) async {
        self.adult=adult;self.pro=pro
        guard adult,!pro else { ready=false;rewardReady=false;interstitial=nil;rewarded=nil;return }
        if consentInProgress {return}
        if started,ConsentInformation.shared.canRequestAds { ready=true;await preload();return }
        consentInProgress=true
        defer { consentInProgress=false }
        let params=RequestParameters()
        params.isTaggedForUnderAgeOfConsent=false
        do {
            try await ConsentInformation.shared.requestConsentInfoUpdate(with:params)
            try await ConsentForm.loadAndPresentIfRequired(from:nil)
        } catch { }
        privacyRequired=ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        guard adult,!pro,self.adult,!self.pro,ConsentInformation.shared.canRequestAds else { return }
        if !started { MobileAds.shared.start(completionHandler:nil);started=true }
        ready=true
        await preload()
    }
    func privacy() async {
        do { try await ConsentForm.presentPrivacyOptionsForm(from:nil) } catch {}
        ready=adult && !pro && ConsentInformation.shared.canRequestAds
        if !ready { rewardReady=false;interstitial=nil;rewarded=nil }
        else { await preload() }
    }
    static func request() -> Request {
        let r=Request(), extra=Extras()
        extra.additionalParameters=["npa":"1"]
        r.register(extra)
        return r
    }
    func preload() async {
        guard ready,adult,!pro else { return }
        if interstitial==nil { interstitial=try? await InterstitialAd.load(with:Self.interstitialID,request:Self.request());interstitial?.fullScreenContentDelegate=self }
        if rewarded==nil { rewarded=try? await RewardedAd.load(with:Self.rewardedID,request:Self.request());rewarded?.fullScreenContentDelegate=self }
        rewardReady=rewarded != nil && ready
    }
    func completedDesign() {
        guard ready,adult,!pro,pacing.recordCompletion(),let ad=interstitial else { return }
        pacing.didPresent();interstitial=nil;ad.present(from:nil)
    }
    func reward(_ earned:@escaping()->Void) {
        guard ready,adult,!pro,let ad=rewarded else { return }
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
