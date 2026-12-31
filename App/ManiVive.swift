import SwiftUI
import StoreKit

@main struct ManiViveApp: App {
    var body: some Scene { WindowGroup { MainView() } }
}
@MainActor struct MainView: View {
    @StateObject private var purchases=Purchases()
    @StateObject private var ads=Ads()
    @AppStorage("saved_designs") private var data=Data()
    @AppStorage("ad_age_permission") private var adult=false
    @AppStorage("ad_age_answered") private var ageAnswered=false
    @State private var showAge=false
    @AppStorage("bonus_palette") private var bonus=false
    @State private var draft=StudioCatalog.daily()
    @State private var selected=0
    @State private var tab=0
    @State private var prompt=""
    @State private var generating=false
    @State private var source=""
    @State private var showingRemoveAds=false
    @State private var shareImage:Image?
    @State private var savedMessage=""
    private var saved:[NailSet] { (try? JSONDecoder().decode([NailSet].self,from:data)) ?? [] }
    private var palettes:[Palette] { StudioCatalog.palettes + ((purchases.adFree || bonus) ? StudioCatalog.extras : []) }
    var body: some View {
        TabView(selection:$tab) {
            NavigationStack { home }.tabItem{Label("Inspiration",systemImage:"sparkles")}.tag(0)
            NavigationStack { editor }.tabItem{Label("Studio",systemImage:"paintbrush.pointed")}.tag(1)
            NavigationStack { collection }.tabItem{Label("My designs",systemImage:"heart")}.tag(2)
            NavigationStack { settings }.tabItem{Label("Settings",systemImage:"gearshape")}.tag(3)
        }.tint(Brand.rose).preferredColorScheme(.light)
        .task(id:"\(adult)-\(purchases.allowsAds)") { await ads.configure(adult:adult,purchases:purchases) }
        .sheet(isPresented:$showingRemoveAds) { NavigationStack { removeAdsSheet } }
        .task { if !ageAnswered { showAge=true } }
        .alert("Advertising preference",isPresented:$showAge) {
            Button("I am 18+ and enable ads"){adult=true;ageAnswered=true}
            Button("Continue without ads",role:.cancel){adult=false;ageAnswered=true}
        } message:{Text("The studio works with or without advertising. Only adults can opt in to limited, non-personalized ads. Your choice is optional.")}
    }
    private func title(_ text:String,_ detail:String) -> some View {
        VStack(alignment:.leading,spacing:4) {
            Text(text).font(.system(size:36,weight:.semibold,design:.serif)).foregroundStyle(Brand.ink)
            Text(detail).font(.subheadline).foregroundStyle(Brand.muted)
        }.frame(maxWidth:.infinity,alignment:.leading)
    }
    private func open(_ set:NailSet) { draft=set;draft.id=UUID();selected=0;source="";shareImage=nil;savedMessage="";tab=1 }
    private func primary(_ text:String,_ action:@escaping()->Void)->some View {
        Button(action:action){Text(text).font(.headline).frame(maxWidth:.infinity).padding(14).foregroundStyle(.white).background(Brand.ink,in:RoundedRectangle(cornerRadius:16))}.buttonStyle(.plain)
    }
    private func card<Content:View>(@ViewBuilder _ content:()->Content)->some View { VStack(alignment:.leading,spacing:14,content:content).padding(18).frame(maxWidth:.infinity,alignment:.leading).background(.white,in:RoundedRectangle(cornerRadius:24)) }
    private var home:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:20) {
                HStack { Text("M A N I V I V E").tracking(2).font(.caption.bold()).foregroundStyle(Brand.rose);Spacer();Button {showingRemoveAds=true} label:{Label(purchases.adFree ? "Ad-free" : "Remove Ads",systemImage:purchases.adFree ? "checkmark.seal.fill" : "sparkles").font(.caption.bold())}.accessibilityIdentifier("removeAdsEntry") }
                title("Make it yours.","A little inspiration. A look all your own.")
                let today=StudioCatalog.daily()
                card {
                    Label("THE DAILY EDIT",systemImage:"sparkle").font(.caption.bold()).tracking(1).foregroundStyle(Brand.rose)
                    Text(today.name).font(.system(size:28,weight:.semibold,design:.serif))
                    NailRow(set:today,height:115).padding(.vertical,6)
                    Text("Today's challenge: swap one accent and invent your own combination.").foregroundStyle(Brand.muted).font(.subheadline)
                    primary("Remix today's look"){open(today)}
                }
                card {
                    Text("Describe your dream set").font(.title3.bold())
                    Text(DesignAssistant.available ? "Apple Intelligence • on-device design suggestions" : "Creative palette matching • no AI model required").font(.caption).foregroundStyle(Brand.muted)
                    TextField("e.g. cherry French tips, almond",text:$prompt).textFieldStyle(.roundedBorder)
                    primary(generating ? "Creating…" : "Create a design") {
                        guard !generating else{return};generating=true
                        Task { let (set,ai)=await DesignAssistant.suggest(prompt);open(set);source=ai ? "On-device AI suggestion" : "Handcrafted palette match";generating=false }
                    }.disabled(generating)
                }
                Text("Palettes to try").font(.title2.bold())
                ForEach(palettes) { p in Button {open(StudioCatalog.make(p))} label:{ HStack { VStack(alignment:.leading){Text(p.name).font(.headline);HStack(spacing:4){ForEach(p.colors,id:\.self){c in Circle().fill(Color(hex:c)).frame(width:22,height:22)}}};Spacer();Image(systemName:"arrow.up.right") }.padding(14).background(.white,in:RoundedRectangle(cornerRadius:18)) }.buttonStyle(.plain) }
                if ads.ready && adult && purchases.allowsAds { Banner().frame(width:320,height:50).frame(maxWidth:.infinity).accessibilityLabel("Advertisement") }
            }.padding(18)
        }.background(Brand.paper).foregroundStyle(Brand.ink).toolbar(.hidden,for:.navigationBar)
    }
    private var editor:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:18) {
                title("Your studio","Tap a nail to customize every detail.")
                if !source.isEmpty { Text(source).font(.caption.bold()).foregroundStyle(Brand.rose) }
                card {
                    TextField("Name this look",text:$draft.name).font(.title2.bold()).onChange(of:draft.name){_,_ in shareImage=nil}
                    NailRow(set:draft,height:140,selected:selected){selected=$0}
                    HStack { Text("Editing nail \(selected+1) of 5").font(.caption.bold());Spacer();Button("Apply to all"){let n=draft.nails[selected];draft.nails=Array(repeating:n,count:5);shareImage=nil} .font(.caption) }
                }
                card {
                    Text("Shape & finish").font(.headline)
                    Picker("Shape",selection:$draft.nails[selected].shape){ForEach(NailShape.allCases){Text($0.rawValue.capitalized).tag($0)}}.pickerStyle(.segmented)
                    Picker("Finish",selection:$draft.nails[selected].finish){ForEach(NailFinish.allCases){Text($0.rawValue.capitalized).tag($0)}}.pickerStyle(.segmented)
                }
                card {
                    Text("Art pattern").font(.headline)
                    LazyVGrid(columns:[GridItem(.adaptive(minimum:65))],spacing:9) {
                        ForEach(NailPattern.allCases){p in Button{draft.nails[selected].pattern=p}label:{VStack(spacing:4){NailArt(nail:Nail(base:"D8A0B1",accent:"703653",pattern:p)).frame(width:29,height:45);Text(p.rawValue.capitalized).font(.caption2)}.padding(5).frame(maxWidth:.infinity).background(draft.nails[selected].pattern==p ? Brand.rose.opacity(0.13) : Color.clear,in:RoundedRectangle(cornerRadius:8))}.buttonStyle(.plain).accessibilityAddTraits(draft.nails[selected].pattern==p ? .isSelected : []) }
                    }
                }
                card {
                    Text("Color wardrobe").font(.headline)
                    ForEach(palettes){p in HStack {Text(p.name).font(.caption);Spacer();ForEach(p.colors,id:\.self){c in Menu { Button("Base color"){draft.nails[selected].base=c};Button("Accent color"){draft.nails[selected].accent=c} } label:{Circle().fill(Color(hex:c)).overlay(Circle().stroke(Brand.ink.opacity(0.18),lineWidth:1)).frame(width:28,height:28)}.accessibilityLabel("\(p.name), color \(c)")}}}
                    if !purchases.adFree && !bonus {
                        if adult && purchases.allowsAds && ads.rewardReady {
                            Button("Watch an ad to unlock bonus palettes"){ads.reward{bonus=true}}.font(.footnote)
                        } else {
                            Text("Bonus palettes are available with ad-free access, or an optional reward when an ad is available.").font(.footnote).foregroundStyle(Brand.muted)
                        }
                        Button("Explore ad-free access"){showingRemoveAds=true}.font(.footnote)
                    }
                }
                card { Text("Salon notes").font(.headline);TextField("Optional details for your nail artist",text:$draft.notes,axis:.vertical).textFieldStyle(.roundedBorder) }
                primary("Save design"){
                    guard draft.isValid else {savedMessage="Add a design name.";return}
                    var all=saved;let fresh = !all.contains{$0.id==draft.id};all.removeAll{$0.id==draft.id};all.insert(draft,at:0)
                    if let encoded=try? JSONEncoder().encode(all){data=encoded;savedMessage="Saved to My Designs";tab=2;if fresh{Task { try? await Task.sleep(for:.milliseconds(350));if tab==2,adult,purchases.allowsAds,!showingRemoveAds{ads.completedDesign()} }}}
                }
                Button("Prepare salon card"){
                    let renderer=ImageRenderer(content:SalonCard(set:draft));renderer.scale=3
                    if let image=renderer.uiImage {shareImage=Image(uiImage:image)}
                }.buttonStyle(.bordered).frame(maxWidth:.infinity)
                if let shareImage { ShareLink(item:shareImage,preview:SharePreview(draft.name,image:shareImage)){Label("Share salon card",systemImage:"square.and.arrow.up").frame(maxWidth:.infinity)}.buttonStyle(.borderedProminent) }
                if !savedMessage.isEmpty{Text(savedMessage).font(.caption)}
            }.padding(18)
        }.background(Brand.paper).foregroundStyle(Brand.ink).toolbar(.hidden,for:.navigationBar)
        .onChange(of:draft){_,_ in shareImage=nil}
    }
    private var collection:some View {
        ScrollView { VStack(alignment:.leading,spacing:18) {
            title("My designs","Your next manicure, already planned.")
            if saved.isEmpty {card{Text("A blank canvas awaits.").font(.title3.bold());primary("Create a design"){tab=1}}}
            ForEach(saved){set in card {
                Text(set.name).font(.title3.bold());NailRow(set:set,height:100)
                HStack {Button("Edit"){draft=set;selected=0;shareImage=nil;source="";tab=1};Spacer();Button(role:.destructive){ if let encoded=try? JSONEncoder().encode(saved.filter{$0.id != set.id}){data=encoded} }label:{Label("Delete",systemImage:"trash")} }
            }}
            if ads.ready && adult && purchases.allowsAds { Banner().frame(width:320,height:50).frame(maxWidth:.infinity) }
        }.padding(18)}.background(Brand.paper).foregroundStyle(Brand.ink).toolbar(.hidden,for:.navigationBar)
    }
    private var settings:some View {
        Form {
            Section("Ad-free access") {
                Button(purchases.adFree ? "Ad-free details" : "Remove Ads"){showingRemoveAds=true}
                Button("Restore purchases"){Task{await purchases.restore()}}.disabled(purchases.isBusy)
                if purchases.adFree { Label("Ad-free active",systemImage:"checkmark.seal.fill").foregroundStyle(Brand.rose) }
                if !purchases.status.isEmpty { Text(purchases.status) }
            }
            Section("Advertising"){Toggle("I am 18 or older and enable ads",isOn:$adult).disabled(purchases.adFree).onChange(of:adult){_,_ in ageAnswered=true};Text("Optional. If off, no ads are requested. Ads are limited and non-personalized when available under your privacy choices. Your core studio remains available.").font(.footnote);if ads.privacyRequired{Button("Advertising privacy options"){Task{await ads.privacy()}}}}
            Section("Privacy"){
                Link("Privacy policy",destination:URL(string:"https://symbol1995.github.io/manivive/privacy/")!)
                Link("Support",destination:URL(string:"https://symbol1995.github.io/manivive/support/")!)
                Text("Designs are saved on this device. No account, camera access, or photo upload is required. AI suggestions are on-device when supported. Ads may process data as described by Google consent notices.").font(.footnote)}
        }.navigationTitle("Settings")
    }
    private var removeAdsSheet:some View {
        ScrollView {
            VStack(alignment:.leading,spacing:22) {
                title("Make it yours.","Ad-free ManiVive")
                card {
                    Label("A quieter creative space",systemImage:"sparkles")
                        .font(.title2.bold()).foregroundStyle(Brand.rose)
                    Text("One purchase. No subscription.").font(.headline)
                    Label("No banner or full-screen ads",systemImage:"checkmark.circle.fill")
                    Label("All bonus palettes unlocked, without watching ads",systemImage:"checkmark.circle.fill")
                    Label("Core studio features remain free",systemImage:"checkmark.circle.fill")
                }
                if purchases.adFree {
                    card { Label("Ad-free active",systemImage:"checkmark.seal.fill").font(.headline).foregroundStyle(Brand.rose).accessibilityIdentifier("adFreeActive") }
                } else if let product=purchases.product {
                    Button { Task { await purchases.buy() } } label: {
                        VStack(spacing:4) {
                            Text("Remove Ads").font(.headline)
                            Text(product.displayPrice).font(.title3.bold())
                        }.frame(maxWidth:.infinity).padding(16).foregroundStyle(.white)
                            .background(Brand.ink,in:RoundedRectangle(cornerRadius:16))
                    }.buttonStyle(.plain)
                        .accessibilityIdentifier("removeAdsPurchase")
                        .accessibilityLabel("Remove Ads, \(product.displayPrice), one-time purchase")
                        .disabled(!purchases.entitlementChecked || purchases.isBusy)
                } else if purchases.isLoading {
                    ProgressView("Loading price…")
                } else {
                    Text("Purchase temporarily unavailable. The studio is still free to use.").foregroundStyle(Brand.muted)
                    Button("Check price again"){Task{await purchases.load()}}
                }
                if purchases.isBusy { ProgressView() }
                Button("Restore purchases"){Task{await purchases.restore()}}
                    .disabled(purchases.isBusy)
                    .accessibilityIdentifier("restoreAdFree")
                Text("Purchases are linked to your Apple Account. Restore at any time on another device using that account.").font(.footnote).foregroundStyle(Brand.muted)
                if !purchases.status.isEmpty { Text(purchases.status).font(.footnote).foregroundStyle(Brand.ink) }
                Link("Privacy policy",destination:URL(string:"https://symbol1995.github.io/manivive/privacy/")!)
                Link("Apple Terms of Use",destination:URL(string:"https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
            }.padding(26)
        }.background(Brand.paper).foregroundStyle(Brand.ink)
            .navigationTitle("Remove Ads").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement:.confirmationAction) {Button("Done"){showingRemoveAds=false}} }
            .task { if purchases.product == nil {await purchases.load()} }
    }
}
