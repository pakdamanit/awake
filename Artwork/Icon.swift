import AppKit

func color(_ n: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(n >> 16)/255, green: CGFloat(n >> 8 & 255)/255,
            blue: CGFloat(n & 255)/255, alpha: 1)
}
let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:1024,pixelsHigh:1024,
    bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,
    bytesPerRow:0,bitsPerPixel:0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)
let ctx = NSGraphicsContext.current!.cgContext
let box = NSRect(x:100,y:100,width:824,height:824)
let tile = NSBezierPath(roundedRect:box,xRadius:188,yRadius:188)
ctx.saveGState()
ctx.setShadow(offset:CGSize(width:0,height:-10),blur:20,color:NSColor.black.withAlphaComponent(0.35).cgColor)
color(0x231958).setFill()
tile.fill()
ctx.restoreGState()
tile.addClip()
NSGradient(colors:[0xffaf65,0xee7078,0x7652ca,0x231852].map(color))!.draw(in:box,angle:90)
let sun = NSBezierPath(ovalIn:NSRect(x:309,y:287,width:406,height:406))
ctx.saveGState()
ctx.setShadow(offset:.zero,blur:95,color:color(0xffcb70).cgColor)
color(0xffedac).setFill()
sun.fill()
ctx.restoreGState()
NSGradient(colors:[0xffb94d,0xfff9d6].map(color))!.draw(in:sun,angle:90)
for (x,y,r): (CGFloat,CGFloat,CGFloat) in [(290,689,34),(706,759,21),(790,613,12),(412,801,11)] {
    let star = NSBezierPath()
    star.move(to:NSPoint(x:x,y:y+r))
    for (a,b) in [(1.0,0.0),(0,-1),(-1,0),(0,1)] {
        star.curve(to:NSPoint(x:x+a*r,y:y+b*r),controlPoint1:NSPoint(x:x-b*r*0.2,y:y+a*r*0.2),controlPoint2:NSPoint(x:x+a*r*0.2,y:y+b*r*0.2))
    }
    NSColor.white.setFill()
    star.fill()
}
func hill(_ y:CGFloat,_ a:CGFloat,_ b:CGFloat,_ end:CGFloat,_ colors:[Int]) {
    let path = NSBezierPath()
    path.move(to:.init(x:90,y:y))
    path.curve(to:.init(x:934,y:end),controlPoint1:.init(x:408,y:a),controlPoint2:.init(x:611,y:b))
    path.line(to:.init(x:934,y:80))
    path.line(to:.init(x:90,y:80))
    path.close()
    NSGradient(colors:colors.map(color))!.draw(in:path,angle:10)
}
hill(370,250,610,493,[0x693eb3,0xb268cf])
hill(491,550,237,325,[0x5438a6,0x302267])
hill(209,120,420,399,[0x130f3b,0x382487])
NSColor.white.withAlphaComponent(0.22).setStroke()
tile.lineWidth = 6
tile.stroke()
try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"Artwork/Awake.png"))
