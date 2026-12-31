import SwiftUI

extension Color {
    init(hex: String) {
        let n = UInt64(hex,radix:16) ?? 0xC9A6AE
        self.init(red:Double((n>>16)&255)/255,green:Double((n>>8)&255)/255,blue:Double(n&255)/255)
    }
}
enum Brand {
    static let ink = Color(hex:"33243C")
    static let paper = Color(hex:"FFF9F6")
    static let rose = Color(hex:"A34266")
    static let muted = Color(hex:"886D7D")
}
struct NailSilhouette: Shape {
    var nailShape: NailShape
    func path(in r: CGRect) -> Path {
        let w = r.width,h = r.height,x = r.minX,y = r.minY
        func p(_ a: CGFloat,_ b: CGFloat)->CGPoint { CGPoint(x:x+w*a,y:y+h*b) }
        var path = Path()
        path.move(to:p(0.1,0.82))
        path.addQuadCurve(to:p(0.9,0.82),control:p(0.5,1.12))
        switch nailShape {
        case .almond:
            path.addQuadCurve(to:p(0.5,0.02),control:p(1.03,0.34))
            path.addQuadCurve(to:p(0.1,0.82),control:p(-0.03,0.32))
        case .oval:
            path.addCurve(to:p(0.5,0.01),control1:p(1.04,0.35),control2:p(0.93,0.01))
            path.addCurve(to:p(0.1,0.82),control1:p(0.07,0.01),control2:p(-0.04,0.35))
        case .square:
            path.addLine(to:p(0.95,0.12)); path.addQuadCurve(to:p(0.84,0.03),control:p(0.95,0.03))
            path.addLine(to:p(0.16,0.03)); path.addQuadCurve(to:p(0.05,0.12),control:p(0.05,0.03)); path.addLine(to:p(0.1,0.82))
        case .coffin:
            path.addLine(to:p(0.73,0.04)); path.addLine(to:p(0.27,0.04)); path.addLine(to:p(0.1,0.82))
        }
        path.closeSubpath(); return path
    }
}
struct NailArt: View {
    var nail: Nail
    var body: some View {
        let shape = NailSilhouette(nailShape:nail.shape)
        shape.fill(Color(hex:nail.base)).overlay {
            Canvas { c,s in
                let w=s.width,h=s.height,a=Color(hex:nail.accent)
                switch nail.pattern {
                case .solid: break
                case .french:
                    var p=Path();p.addRect(CGRect(x:0,y:0,width:w,height:h*0.23))
                    p.move(to:CGPoint(x:0,y:h*0.17));p.addQuadCurve(to:CGPoint(x:w,y:h*0.17),control:CGPoint(x:w*0.5,y:h*0.46));p.addLine(to:CGPoint(x:w,y:0));p.addLine(to:.zero);p.closeSubpath();c.fill(p,with:.color(a))
                case .dots:
                    for i in 0..<4 { for j in 0..<6 { c.fill(Path(ellipseIn:CGRect(x:CGFloat(i)*w/3-w*0.035,y:CGFloat(j)*h/6,width:w*0.12,height:w*0.12)),with:.color(a)) } }
                case .diagonal:
                    for i in -3..<5 { var p=Path();p.move(to:CGPoint(x:CGFloat(i)*w*0.35,y:0));p.addLine(to:CGPoint(x:CGFloat(i)*w*0.35+w,y:h));c.stroke(p,with:.color(a),lineWidth:w*0.13) }
                case .plaid:
                    for x in [0.25,0.72] { c.fill(Path(CGRect(x:w*x,y:0,width:w*0.12,height:h)),with:.color(a.opacity(0.8))) }
                    for y in [0.25,0.55,0.83] { c.fill(Path(CGRect(x:0,y:h*y,width:w,height:h*0.07)),with:.color(a.opacity(0.75))) }
                    for y in [0.35,0.65] { c.fill(Path(CGRect(x:0,y:h*y,width:w,height:h*0.018)),with:.color(.white.opacity(0.7))) }
                case .ombre:
                    c.fill(Path(CGRect(origin:.zero,size:s)),with:.linearGradient(Gradient(colors:[a,a.opacity(0)]),startPoint:.zero,endPoint:CGPoint(x:w*0.5,y:h)))
                case .waves:
                    for i in 0..<3 { var p=Path(); let b=h*(0.2+CGFloat(i)*0.27);p.move(to:CGPoint(x:-w*0.2,y:b));p.addCurve(to:CGPoint(x:w*1.2,y:b),control1:CGPoint(x:w*0.2,y:b-h*0.35),control2:CGPoint(x:w*0.8,y:b+h*0.35));c.stroke(p,with:.color(a),lineWidth:w*0.065) }
                case .stars:
                    for (x,y) in [(0.34,0.2),(0.7,0.45),(0.3,0.72)] { let cx=w*x,cy=h*y,d=w*0.14;var p=Path();p.move(to:CGPoint(x:cx,y:cy-d));p.addQuadCurve(to:CGPoint(x:cx+d,y:cy),control:CGPoint(x:cx+d*0.2,y:cy-d*0.2));p.addQuadCurve(to:CGPoint(x:cx,y:cy+d),control:CGPoint(x:cx+d*0.2,y:cy+d*0.2));p.addQuadCurve(to:CGPoint(x:cx-d,y:cy),control:CGPoint(x:cx-d*0.2,y:cy+d*0.2));p.addQuadCurve(to:CGPoint(x:cx,y:cy-d),control:CGPoint(x:cx-d*0.2,y:cy-d*0.2));c.fill(p,with:.color(a)) }
                }
                if nail.finish == .shimmer { for i in 0..<40 { let x=CGFloat((i*37)%97)/97*w, y=CGFloat((i*53)%101)/101*h;c.fill(Path(ellipseIn:CGRect(x:x,y:y,width:1.6,height:1.6)),with:.color(.white.opacity(0.58))) } }
            }
        }.overlay {
            if nail.finish != .matte {
                LinearGradient(colors:[.white.opacity(0.32),.clear,.white.opacity(0.06),.black.opacity(0.12)],startPoint:.leading,endPoint:.trailing)
            }
        }.clipShape(shape).overlay(shape.strokeBorderCompat()).shadow(color:Brand.ink.opacity(0.12),radius:3,x:0,y:3)
    }
}
private extension NailSilhouette { func strokeBorderCompat() -> some View { self.stroke(.white.opacity(0.24),lineWidth:1) } }
struct NailRow: View {
    var set: NailSet
    var height: CGFloat = 110
    var selected: Int? = nil
    var select: ((Int)->Void)? = nil
    var body: some View {
        HStack(spacing:8) {
            ForEach(Array(set.nails.enumerated()),id:\.offset) { i,n in
                let art = VStack(spacing:4) {
                    NailArt(nail:n).frame(maxWidth:64).frame(height:height * (i==4 ? 0.79 : i==0 ? 0.88 : 1))
                    Circle().fill(selected==i ? Brand.rose : .clear).frame(width:5,height:5)
                }.frame(maxWidth:.infinity)
                if let select { Button { select(i) } label: { art }.buttonStyle(.plain).accessibilityLabel("Nail \(i+1), \(n.pattern.rawValue)").accessibilityAddTraits(selected==i ? .isSelected : []) }
                else { art }
            }
        }
    }
}
struct SalonCard: View {
    var set: NailSet
    var body: some View {
        VStack(alignment:.leading,spacing:22) {
            HStack { Text("M A N I V I V E").font(.caption.bold()).tracking(3);Spacer();Image(systemName:"sparkle") }.foregroundStyle(Brand.rose)
            Text(set.name).font(.system(size:36,weight:.semibold,design:.serif)).foregroundStyle(Brand.ink)
            NailRow(set:set,height:180)
            Text("DESIGN NOTES").font(.caption.bold()).tracking(2)
            ForEach(Array(set.nails.enumerated()),id:\.offset) { i,nail in HStack { Circle().fill(Color(hex:nail.base)).frame(width:18,height:18);Text("\(i+1) · \(nail.shape.rawValue.capitalized) · \(nail.pattern.rawValue.capitalized) · \(nail.finish.rawValue.capitalized)");Spacer() } .font(.subheadline) }
            if !set.notes.isEmpty { Text(set.notes).font(.subheadline) }
            Text("Illustrative nail art concept • created with ManiVive").font(.caption2).foregroundStyle(Brand.muted)
        }.padding(30).frame(width:390).background(Brand.paper).foregroundStyle(Brand.ink)
    }
}
