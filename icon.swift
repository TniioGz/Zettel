// SPDX-License-Identifier: LicenseRef-Zettel-NonCommercial-1.0
import AppKit
func drawHelmet(_ color:NSColor) {
    color.setFill()
    let cap = NSBezierPath()
    cap.move(to:.init(x:24,y:46))
    cap.curve(to:.init(x:76,y:46),controlPoint1:.init(x:24,y:85),controlPoint2:.init(x:76,y:85))
    cap.close()
    cap.fill()
    for flip in [false,true] {
        NSGraphicsContext.saveGraphicsState()
        if flip {
            let ctx = NSGraphicsContext.current!.cgContext
            ctx.translateBy(x:100,y:0)
            ctx.scaleBy(x:-1,y:1)
        }
        let horn = NSBezierPath()
        horn.move(to:.init(x:12,y:79))
        horn.curve(to:.init(x:21,y:51),controlPoint1:.init(x:11,y:68),controlPoint2:.init(x:14,y:58))
        horn.line(to:.init(x:26,y:65))
        horn.curve(to:.init(x:12,y:79),controlPoint1:.init(x:19,y:67),controlPoint2:.init(x:15,y:73))
        horn.fill()
        NSGraphicsContext.restoreGraphicsState()
    }
    let band = NSBezierPath()
    band.move(to:.init(x:21,y:42))
    for (x,y) in [(79,42),(81,30),(56,30),(55,22),(50,15),(45,22),(44,30),(19,30)] {
        band.line(to:.init(x:x,y:y))
    }
    band.close()
    band.fill()
}
let menu = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:66,pixelsHigh:66,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:menu)
NSGraphicsContext.current!.cgContext.scaleBy(x:0.66,y:0.66)
drawHelmet(.black)
NSGraphicsContext.current = nil
try menu.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/Zettel.app/Contents/Resources/Helmet.png"))
for side in [16,32,128,256,512] {
    for scale in 1...2 {
        let n = side * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:n,pixelsHigh:n,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.scaleBy(x:CGFloat(n)/100,y:CGFloat(n)/100)
        NSColor(calibratedWhite:0.035,alpha:1).setFill()
        NSBezierPath(roundedRect:NSRect(x:6,y:6,width:88,height:88),xRadius:20,yRadius:20).fill()
        drawHelmet(.white)
        NSGraphicsContext.current = nil
        let suffix = scale == 1 ? "" : "@2x"
        try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"build/Zettel.iconset/icon_\(side)x\(side)\(suffix).png"))
    }
}
func chunk(_ tag:String,_ bytes:Data) -> Data {
    var size = UInt32(bytes.count + 8).bigEndian
    return Data(tag.utf8) + Data(bytes:&size,count:4) + bytes
}
var body = Data()
for (tag,n) in [("icp4",16),("icp5",32),("icp6",64),("ic07",128),("ic08",256),("ic09",512),("ic10",1024)] {
    let retina = n == 64 || n == 1024
    let side = retina ? n/2 : n
    let name = "icon_\(side)x\(side)" + (retina ? "@2x" : "") + ".png"
    body += chunk(tag,try Data(contentsOf:URL(fileURLWithPath:"build/Zettel.iconset/"+name)))
}
try chunk("icns",body).write(to:URL(fileURLWithPath:"build/Zettel.app/Contents/Resources/Zettel.icns"))

