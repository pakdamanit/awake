import SwiftUI

enum Theme {
    static let accent = Color(red:0.38, green:0.32, blue:0.89)
    static let gap: CGFloat = 12
    static let radius: CGFloat = 14
    static let ink = Color.primary.opacity(0.055)
    static let title = Font.system(size:13, weight:.semibold, design:.rounded)
    static let caption = Font.system(size:11,weight:.medium)
}

struct Tile: ButtonStyle {
    var selected = false
    func makeBody(configuration: Configuration) -> some View {
        Surface(content:configuration.label, selected:selected, pressed:configuration.isPressed)
    }
    struct Surface<Content:View>: View {
        let content: Content
        let selected, pressed: Bool
        @State var hover = false
        var body: some View {
            content.font(Theme.title).frame(maxWidth:.infinity).frame(height:34)
                .foregroundStyle(selected ? Color.white : .primary)
                .background(selected ? Theme.accent : Color.primary.opacity(hover ? 0.11 : 0.055),in:RoundedRectangle(cornerRadius:10))
                .contentShape(Rectangle()).scaleEffect(pressed ? 0.96 : 1)
                .onHover { hover = $0 }.animation(.easeOut(duration:0.12),value:hover)
        }
    }
}

struct Landscape: View, Animatable {
    var rise: CGFloat
    var animatableData: CGFloat {
        get { rise }
        set { rise = newValue }
    }
    var body: some View {
        let t = Double(rise)
        let mid = Color(red:0.59-0.32*t,green:0.30-0.04*t,blue:0.45+0.29*t)
        let edge = Color(red:1-0.63*t,green:0.64-0.22*t,blue:0.32+0.57*t)
        Canvas { ctx, size in
            let w = size.width, h = size.height
            for i in 1...58 {
                let x = CGFloat(i*197 % 353)/353*w, y = CGFloat(i*i*79 % 139)/139*h*0.68
                let r: CGFloat = i%6 == 0 ? 2 : 1
                ctx.fill(Path(ellipseIn:CGRect(x:x,y:y,width:r,height:r)),with:.color(.white.opacity(0.75*t)))
            }
            for night in [false,true] {
                let progress = night ? rise : 1-rise
                let center = CGPoint(x:w-55+(night ? 1 : -1)*(1-progress)*38,
                                     y:h+10-progress*89)
                let light = night ? Color(red:0.95,green:0.96,blue:1) : Color(red:1,green:0.92,blue:0.61)
                var layer = ctx
                layer.opacity = min(1,Double(progress)*2)
                layer.translateBy(x:center.x,y:center.y)
                for r: CGFloat in [46,34,22] {
                    let disk = Path(ellipseIn:CGRect(x:-r,y:-r,width:r*2,height:r*2))
                    layer.fill(disk,with:.color(r == 22 ? light : light.opacity(0.11)))
                }
                if night {
                    for (x,y,r) in [(-12.0,2.0,5.0),(-5,10,3),(7,-11,4),(-10,-8,2)] {
                        layer.fill(Path(ellipseIn:CGRect(x:x-r,y:y-r,width:r*2,height:r*2)),with:.color(.indigo.opacity(0.1)))
                    }
                } else {
                    for _ in 0..<12 {
                        var ray = Path()
                        ray.move(to:CGPoint(x:0,y:-26))
                        ray.addLine(to:CGPoint(x:0,y:-30))
                        layer.stroke(ray,with:.color(light.opacity(0.8)),style:StrokeStyle(lineWidth:2,lineCap:.round))
                        layer.rotate(by:.degrees(30))
                    }
                }
            }
            for i in 0...2 {
                var p = Path()
                p.move(to:CGPoint(x:0,y:h))
                for step in 0...Int(w/2+1) {
                    let x = CGFloat(step*2)
                    let base = h - 20 + CGFloat(i)*9
                    let wave = CGFloat(sin(Double(x)/36 + Double(i)*2)*8 + cos(Double(x)/14)*2)
                    let y = base + wave - max(CGFloat(0),x-w*0.62)*0.23
                    p.addLine(to:CGPoint(x:x,y:y))
                }
                p.addLine(to:CGPoint(x:w,y:h)); p.closeSubpath()
                ctx.fill(p,with:.color([Color.indigo.opacity(0.65),Color(red:0.22,green:0.18,blue:0.44),Color(red:0.10,green:0.09,blue:0.26)][i]))
            }
        }
        .background(LinearGradient(colors:[Color(red:0.09,green:0.08,blue:0.26),mid,edge],startPoint:.leading,endPoint:UnitPoint(x:1,y:0.85)))
        .drawingGroup()
    }
}

struct SwitchRow: View {
    let icon, name, hint: String
    let color: Color
    @Binding var value: Bool
    init(_ icon:String,_ name:String,_ hint:String,_ color:Color,_ binding:Binding<Bool>) {
        self.icon = icon; self.name = name; self.hint = hint; self.color = color; _value = binding
    }
    var body: some View {
        HStack(spacing:10) {
            Image(systemName:icon).font(.system(size:15,weight:.medium)).foregroundStyle(color)
                .frame(width:30,height:30).background(color.opacity(0.13),in:RoundedRectangle(cornerRadius:9))
            VStack(alignment:.leading,spacing:2) {
                Text(name).font(Theme.title)
                Text(hint).font(Theme.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Toggle(name,isOn:$value).labelsHidden().toggleStyle(.switch).controlSize(.small)
        }.frame(height:42)
    }
}
