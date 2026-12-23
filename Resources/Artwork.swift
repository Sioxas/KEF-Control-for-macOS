import AppKit

// Draw the speaker and icon at build time. Coordinates in this illustration run top to bottom.
func color(_ rgb: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(rgb >> 16)/255, green: CGFloat(rgb >> 8 & 255)/255, blue: CGFloat(rgb & 255)/255, alpha: alpha)
}
let space = CGColorSpace(name: CGColorSpace.sRGB)!
func render(_ icon: Bool, _ path: String) throws {
    let w = icon ? 1024 : 1200, h = icon ? 1024 : 900
    let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.translateBy(x: 0, y: CGFloat(h))
    c.scaleBy(x: CGFloat(w) / (icon ? 100 : 150), y: -CGFloat(w) / (icon ? 100 : 150))
    func gradient(_ shape: CGPath, _ colors: [Int], _ a: CGPoint, _ b: CGPoint) {
        c.saveGState()
        c.addPath(shape); c.clip()
        c.drawLinearGradient(CGGradient(colorsSpace: space, colors: colors.map { color($0) } as CFArray, locations: nil)!,
                             start: a, end: b, options: [.drawsBeforeStartLocation,.drawsAfterEndLocation])
        c.restoreGState()
    }
    func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ rad: CGFloat) -> CGPath {
        CGPath(roundedRect: CGRect(x:x,y:y,width:width,height:height), cornerWidth: rad, cornerHeight: rad, transform: nil)
    }
    func fill(_ path: CGPath, _ shade: CGColor) {
        c.setFillColor(shade); c.addPath(path); c.fillPath()
    }
    func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x:x,y:y) }
    func driver(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) {
        c.saveGState()
        c.translateBy(x:x, y:y); c.scaleBy(x:radius/30,y:radius/30)
        func disk(_ r: CGFloat) -> CGPath { CGPath(ellipseIn:CGRect(x:-r,y:-r,width:2*r,height:2*r), transform:nil) }
        gradient(disk(30), [0x08090a,0x626267],point(0,-26),point(0,30))
        fill(disk(29),color(0x08090b))
        gradient(disk(27), [0x343539,0x171619,0x484546],point(-14,-22),point(20,20))
        fill(disk(24.7),color(0x0b090b))
        gradient(disk(23.8),[0xffc599,0xb36742,0x583023,0xf1a877],point(-13,-21),point(14,21))
        gradient(disk(22.4),[0x64301e,0x9c4d2e,0xe89056,0xffd09a],point(-7,-22),point(11,18))
        for _ in 0..<24 {
            c.rotate(by: .pi/12)
            let p = CGMutablePath()
            p.move(to:point(0,6)); p.addLine(to:point(-0.9,21.7)); p.addLine(to:point(0.4,16)); p.closeSubpath()
            fill(p,color(0x391608,0.32))
            c.setStrokeColor(color(0xffdfb2,0.42)); c.setLineWidth(0.21)
            c.move(to:point(0,7)); c.addLine(to:point(-1,21.4)); c.strokePath()
        }
        gradient(disk(9.3),[0xffdcb4,0x69301f],point(-3,-8),point(4,7))
        fill(disk(8.1),color(0x251716))
        gradient(disk(6.5),[0xd09a73,0x4a2b1c],point(-3,-5),point(4,4))
        for _ in 0..<12 {
            c.rotate(by: .pi/6)
            c.setStrokeColor(color(0x231716)); c.setLineWidth(0.83)
            c.move(to:point(0,1.6)); c.addLine(to:point(0,6.6)); c.strokePath()
        }
        fill(disk(2.2),color(0xffd1a1))
        c.restoreGState()
    }
    func speaker(_ x: CGFloat, _ y: CGFloat, _ scale: CGFloat) {
        c.saveGState()
        c.translateBy(x:x,y:y); c.scaleBy(x:scale,y:scale)
        let side = box(0,0,74,98,11)
        c.saveGState()
        c.setShadow(offset: CGSize(width:0,height:-14),blur:33,color:color(0,0.8))
        fill(side,color(0x161618))
        c.restoreGState()
        gradient(side,[0x66686b,0x303034,0x0a0a0c],point(61,0),point(76,1))
        c.saveGState(); c.addPath(side); c.clip()
        for i in 0..<118 {
            for j in 0..<13 {
                let r = CGRect(x:62+Double(j)+Double(i%2)*0.5,y:Double(i)*0.85,width:0.45,height:0.5)
                c.setFillColor(color(0xc8c8ca,0.38)); c.fillEllipse(in:r)
            }
        }
        c.restoreGState()
        let front = box(0,0,63,98,10.5)
        gradient(front,[0x8b8b8f,0x303134,0x07080a],point(8,0),point(50,90))
        gradient(box(0.9,1,61.4,96,10),[0x515256,0x303135,0x17181b,0x202124],point(9,0),point(43,95))
        driver(31.5,47,28)
        fill(box(29.6,86,3.8,1.1,0.5),color(0xf2f1ed))
        c.restoreGState()
    }
    if icon {
        let shell = box(9,9,82,82,18.5)
        c.saveGState()
        c.setShadow(offset: CGSize(width:0,height:-23),blur:36,color:color(0,0.34))
        fill(shell,color(0x151619)); c.restoreGState()
        gradient(shell,[0x97979a,0x363537,0x18181b],point(35,10),point(50,91))
        gradient(box(10,10,80,80,17.7),[0x45474a,0x17181a,0x303034],point(25,9),point(71,92))
        driver(50,48,33)
        fill(box(46.5,84,7,1.3,0.6),color(0xffcfa9))
    } else {
        speaker(80,9,0.84)
        speaker(7,6,1)
    }
    let rep = NSBitmapImageRep(cgImage: c.makeImage()!)
    try rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:path))
}
try render(false,CommandLine.arguments[1])
try render(true,CommandLine.arguments[2])
