// SPDX-License-Identifier: LicenseRef-Zettel-NonCommercial-1.0
import SwiftUI
import Carbon

import UniformTypeIdentifiers
import ImageIO

let defaults = UserDefaults.standard
func thumbnail(_ url:URL) -> Data? {
    guard let source = CGImageSourceCreateWithURL(url as CFURL,nil),
          let cg = CGImageSourceCreateThumbnailAtIndex(source,0,[
            kCGImageSourceCreateThumbnailFromImageAlways:true,
            kCGImageSourceCreateThumbnailWithTransform:true,
            kCGImageSourceThumbnailMaxPixelSize:480
          ] as CFDictionary) else { return nil }
    return NSBitmapImageRep(cgImage:cg).representation(using:.png,properties:[:])
}
let positions = ["Abajo a la derecha","Abajo a la izquierda","Arriba a la derecha","Arriba a la izquierda","Centro"]
func saveIdea(_ idea:String, in folder:URL) throws -> URL {
    let date = DateFormatter()
    date.locale = Locale(identifier:"en_US_POSIX")
    date.dateFormat = "yyyy-MM-dd HH.mm.ss"
    let url = folder.appendingPathComponent("Idea " + date.string(from:Date()) + " " + UUID().uuidString.prefix(6) + ".md")
    try Data((idea + "\n").utf8).write(to:url,options:.withoutOverwriting)
    return url
}
class Panel:NSPanel {
    override var canBecomeKey:Bool { true }
}
class Controller:NSObject, NSApplicationDelegate, ObservableObject {
    @Published var portrait = defaults.data(forKey:"portrait").flatMap { NSImage(data:$0) }
    @Published var closed = defaults.data(forKey:"closed").flatMap { NSImage(data:$0) }
    func removePortrait() {
        portrait = nil
        closed = nil
        defaults.removeObject(forKey:"portrait")
        defaults.removeObject(forKey:"closed")
    }
    func choosePortrait(blink:Bool = false) {
        stop()
        let picker = NSOpenPanel()
        picker.allowedContentTypes = [.png,.jpeg,.heic,.webP]
        picker.title = blink ? "Elige el mismo retrato con los ojos cerrados" : "Elige tu personaje"
        picker.prompt = "Usar imagen"
        guard picker.runModal() == .OK, let url = picker.url else { return }
        guard let data = thumbnail(url), let image = NSImage(data:data) else {
            let alert = NSAlert()
            alert.messageText = "No se pudo abrir la imagen. Prueba con otra."
            alert.runModal()
            return
        }
        if blink {
            closed = image
            defaults.set(data,forKey:"closed")
        } else {
            removePortrait()
            portrait = image
            defaults.set(data,forKey:"portrait")
        }
    }
    @Published var saved = false
    var closing:DispatchWorkItem?
    @Published var draft = "" {
        didSet {
            let previous = extra
            extra = measuredHeight()
            if panel.isVisible && !saved && extra != previous { resizeDialogue() }
        }
    }
    @Published var percent = min(150,max(70,defaults.object(forKey:"percent") as? Int ?? 100)) {
        didSet { defaults.set(percent,forKey:"percent") }
    }
    var scale:CGFloat {
        let requested = CGFloat(percent)/100
        guard !screenArea.isEmpty else { return requested }
        return max(0.1,min(requested,(screenArea.width-36)/654,(screenArea.height-36)/(218+extra)))
    }
    var screenArea = NSRect.zero
    var extra:CGFloat = 0
    func measuredHeight() -> CGFloat {
        let bounds = ((draft + " ") as NSString).boundingRect(with:NSSize(width:326,height:260),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:[.font:dialogueFont])
        return min(156,max(0,ceil((bounds.height-55)/26)*26))
    }
    @Published var folder = defaults.string(forKey:"folder") ?? ""
    @Published var shortcut = defaults.string(forKey:"shortcut") ?? "⇧⌘."
    @Published var recording = false
    @Published var error = ""
    @Published var hotError = ""
    @Published var position = defaults.integer(forKey:"position") {
        didSet { defaults.set(position,forKey:"position") }
    }
    var key:EventHotKeyRef?
    var monitor:Any?
    var item:NSStatusItem!
    let panel = Panel(contentRect:.zero,styleMask:[.borderless],backing:.buffered,defer:false)
    let prefs = Panel(contentRect:.zero,styleMask:[.borderless],backing:.buffered,defer:false)
    let capture = NSMenuItem(title:"Anotar idea",action:#selector(show),keyEquivalent:"")
    func applicationDidFinishLaunching(_ notification:Notification) {
        prefs.setContentSize(NSSize(width:584,height:557))
        prefs.appearance = NSAppearance(named:.darkAqua)
        prefs.isReleasedWhenClosed = false
        prefs.title = "Ajustes de Zettel"
        prefs.backgroundColor = .clear
        prefs.isOpaque = false
        prefs.isMovableByWindowBackground = true
        prefs.hasShadow = true
        prefs.center()
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.level = .floating
        panel.hidesOnDeactivate = true
        panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary]
        item = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        item.button?.image = helmet
        item.button?.toolTip = "Zettel"
        let menu = NSMenu()
        capture.target = self
        menu.addItem(capture)
        menu.addItem(withTitle:"Ajustes…",action:#selector(settings),keyEquivalent:",").target = self
        menu.addItem(withTitle:"Abrir carpeta",action:#selector(openFolder),keyEquivalent:"").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle:"Salir de Zettel",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        item.menu = menu
        var spec = EventTypeSpec(eventClass:OSType(kEventClassKeyboard),eventKind:UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(),{ _,_,_ in
            DispatchQueue.main.async { if !controller.recording { controller.show() } }
            return noErr
        },1,&spec,nil,nil)
        register(defaults.object(forKey:"code") as? Int ?? 47,defaults.object(forKey:"mods") as? Int ?? (cmdKey | shiftKey),shortcut)
        if key == nil {
            register(6,cmdKey | optionKey,"⌥⌘Z")
            if key != nil { hotError = "El atajo anterior está ocupado. Se activó ⌥⌘Z." }
        }
        settings()
    }
    func register(_ code:Int,_ flags:Int,_ name:String) {
        var next:EventHotKeyRef?
        let id = EventHotKeyID(signature:0x58454E4F,id:UInt32(code + flags*256))
        guard RegisterEventHotKey(UInt32(code),UInt32(flags),id,GetApplicationEventTarget(),0,&next) == noErr else {
            hotError = "Atajo no disponible. Prueba con otro."
            return
        }
        if let old = key { UnregisterEventHotKey(old) }
        key = next
        shortcut = name
        capture.title = "Anotar idea     " + name
        hotError = ""
        defaults.set(code,forKey:"code")
        defaults.set(flags,forKey:"mods")
        defaults.set(name,forKey:"shortcut")
    }
    func stop() {
        if let m = monitor { NSEvent.removeMonitor(m) }
        monitor = nil
        recording = false
    }
    func record() {
        if recording { stop(); return }
        recording = true
        hotError = ""
        monitor = NSEvent.addLocalMonitorForEvents(matching:.keyDown) { [self] e in
            if e.keyCode == 53 { stop(); return nil }
            let f = e.modifierFlags
            var mods = 0, label = ""
            if f.contains(.control) { mods |= controlKey; label += "⌃" }
            if f.contains(.option) { mods |= optionKey; label += "⌥" }
            if f.contains(.shift) { mods |= shiftKey; label += "⇧" }
            if f.contains(.command) { mods |= cmdKey; label += "⌘" }
            guard mods & (cmdKey | controlKey | optionKey) != 0,
                  let s = e.characters(byApplyingModifiers:[]), s.count == 1,
                  s.rangeOfCharacter(from:.controlCharacters) == nil else {
                hotError = "Usa ⌘, ⌥ o ⌃ junto con una letra, número o signo."
                return nil
            }
            stop()
            register(Int(e.keyCode),mods,label + (s == " " ? "Espacio" : s.uppercased()))
            return nil
        }
    }
    @objc func settings() {
        closing?.cancel()
        saved = false
        stop()
        panel.orderOut(nil)
        panel.contentView = nil
        NSApp.activate(ignoringOtherApps:true)
        if prefs.contentView as? NSHostingView<SettingsView> == nil {
            prefs.contentView = NSHostingView(rootView:SettingsView(c:self))
        }
        prefs.makeKeyAndOrderFront(nil)
    }
    @objc func openFolder() {
        if folder.isEmpty || !NSWorkspace.shared.open(URL(fileURLWithPath:folder)) { settings() }
    }
    func choose() {
        stop()
        let picker = NSOpenPanel()
        picker.canChooseDirectories = true
        picker.canChooseFiles = false
        picker.canCreateDirectories = true
        picker.prompt = "Elegir carpeta"
        if picker.runModal() == .OK, let url = picker.url {
            folder = url.path
            defaults.set(folder,forKey:"folder")
            error = ""
        }
    }
    @objc func show() {
        closing?.cancel()
        saved = false
        stop()
        if folder.isEmpty { settings(); return }
        prefs.orderOut(nil)
        prefs.contentView = nil
        let r = (NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main!) .visibleFrame
        screenArea = r
        let host = NSHostingView(rootView:Editor(c:self))
        host.sizingOptions = []
        panel.contentView = host
        resizeDialogue()
        NSApp.activate(ignoringOtherApps:true)
        panel.makeKeyAndOrderFront(nil)
    }
    func resizeDialogue() {
        let r = screenArea
        panel.setContentSize(NSSize(width:ceil(654*scale),height:ceil((218+extra)*scale)))
        let size = panel.frame.size
        let x = position == 4 ? r.midX-size.width/2 : position%2 == 0 ? r.maxX-size.width-18 : r.minX+18
        let y = position == 4 ? r.midY-size.height/2 : position < 2 ? r.minY+18 : r.maxY-size.height-18
        panel.setFrameOrigin(NSPoint(x:x,y:y))
    }
    func dismiss() {
        closing?.cancel()
        saved = false
        panel.orderOut(nil)
        panel.contentView = nil
        NSApp.hide(nil)
    }
    func send() {
        guard !draft.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else { return }
        do {
            _ = try saveIdea(draft,in:URL(fileURLWithPath:folder))
            saved = true
            draft = ""
            error = ""
            let task = DispatchWorkItem { [weak self] in
                guard let self, self.saved else { return }
                self.dismiss()
            }
            closing = task
            DispatchQueue.main.asyncAfter(deadline:.now()+0.68,execute:task)
        } catch { self.error = "No se guardó. Revisa la carpeta en Ajustes." }
    }
}
extension Controller:NSWindowDelegate {
    func windowDidResignKey(_ notification:Notification) { stop() }
    func windowWillClose(_ notification:Notification) {
        stop()
        prefs.contentView = nil
    }
    func applicationDidResignActive(_ notification:Notification) {
        if panel.contentView != nil {
            closing?.cancel()
            panel.orderOut(nil)
            panel.contentView = nil
        }
    }
}
let face:CTFont = {
    let url = Bundle.main.url(forResource:"SpaceGrotesk",withExtension:"ttf") ?? URL(fileURLWithPath:"SpaceGrotesk.ttf")
    let provider = CGDataProvider(url:url as CFURL)!
    let base = CTFontCreateWithGraphicsFont(CGFont(provider)!,16,nil,nil)
    let d = CTFontDescriptorCreateWithAttributes([kCTFontVariationAttribute:[0x77676874:300]] as CFDictionary)
    return CTFontCreateCopyWithAttributes(base,16,nil,d)
}()
func light(_ size:CGFloat) -> Font { Font(CTFontCreateCopyWithAttributes(face,size,nil,nil)) }

final class Motion:ObservableObject {
    @Published var over = false
    @Published var opened = false
}
struct PrintButton:ButtonStyle {
    func makeBody(configuration:Configuration) -> some View {
        configuration.label.font(.system(size:14,weight:.black)).italic()
            .padding(.horizontal,14).frame(height:31).foregroundStyle(.black)
            .background(configuration.isPressed ? Color.yellow : .white)
            .rotationEffect(.degrees(-2))
    }
}
let helmet:NSImage = {
    let url = Bundle.main.url(forResource:"Helmet",withExtension:"png") ?? URL(fileURLWithPath:"build/Zettel.app/Contents/Resources/Helmet.png")
    let image = NSImage(contentsOf:url)!
    image.size = NSSize(width:22,height:22)
    image.isTemplate = true
    image.accessibilityDescription = "Zettel"
    return image
}()
let dialogueFont = NSFont(name:"Georgia-Bold",size:19) ?? NSFont.boldSystemFont(ofSize:19)
struct Cut:Shape {
    let points:[CGFloat]
    init(_ p:[CGFloat]) { points = p }
    func path(in r:CGRect) -> Path {
        var p = Path()
        p.move(to:CGPoint(x:points[0],y:points[1]))
        for i in stride(from:2,to:points.count,by:2) {
            p.addLine(to:CGPoint(x:points[i],y:points[i+1]))
        }
        p.closeSubpath()
        return p
    }
}
final class Eyes:ObservableObject {
    @Published var blink = false
}
struct Portrait:View {
    let saved:Bool
    @StateObject var motion = Eyes()
    @Environment(\.accessibilityReduceMotion) var reduce
    let image:NSImage?
    let closed:NSImage?
    var body:some View {
        ZStack(alignment:.topLeading) {
            Cut([0,0,179,19,166,155,9,140]).fill(.black)
            Cut([7,8,171,23,161,146,16,134]).fill(.white)
            ZStack {
                Color.black
                if let photo = motion.blink ? (closed ?? image) : image {
                    Image(nsImage:photo).resizable().scaledToFill()
                        .frame(width:154,height:130).clipped()
                } else {
                    Image(systemName:"plus.circle")
                        .font(.system(size:38,weight:.light)).foregroundStyle(.white)
                        .rotationEffect(.degrees(5))
                }
            }.frame(width:154,height:130).offset(x:11,y:12)
                .frame(width:170,height:145,alignment:.topLeading)
                .clipShape(Cut([13,14,164,28,155,140,21,129]))
        }.frame(width:180,height:156,alignment:.topLeading)
        .task(id:saved) {
            motion.blink = false
            guard !reduce, closed != nil else { return }
            do {
                if saved {
                    motion.blink = true
                    try await Task.sleep(for:.milliseconds(320))
                    motion.blink = false
                } else {
                    while !Task.isCancelled {
                        try await Task.sleep(for:.milliseconds(Int.random(in:2800...6300)))
                        motion.blink = true
                        try await Task.sleep(for:.milliseconds(145))
                        motion.blink = false
                    }
                }
            } catch { return }
        }

    }
}
struct Editor:View {
    @ObservedObject var c:Controller
    @FocusState var focus:Bool
    @Environment(\.accessibilityReduceMotion) var reduce
    @StateObject var motion = Motion()
    var mark:String {
        if c.saved { return "✓" }
        let last = c.draft.trimmingCharacters(in:.whitespacesAndNewlines).last
        return c.draft.isEmpty || last == "?" ? "?" : "!"
    }
    var body:some View {
        let h = c.extra
        ZStack(alignment:.topLeading) {
            Portrait(saved:c.saved,image:c.portrait,closed:c.closed)
                .contentShape(Rectangle()).onTapGesture { c.settings() }
                .help("Configurar personaje").offset(x:469,y:29+h/2)
            Cut([3,37,454,28,433,93+h/2,477,62+h/2,474,78+h/2,521,61+h/2,444,130+h/2,448,113+h/2,418,135+h/2,406,175+h,26,194+h]).fill(.black)
            Cut([10,41,447,33,425,102+h/2,472,70+h/2,469,86+h/2,510,68+h/2,451,120+h/2,455,103+h/2,413,132+h/2,401,169+h,31,186+h]).fill(.white)
            Cut([20,48,435,39,413,116+h/2,466,80+h/2,462,95+h/2,494,79+h/2,458,110+h/2,461,95+h/2,407,128+h/2,395,163+h,37,177+h]).fill(.black)
            ZStack(alignment:.topLeading) {
                if c.draft.isEmpty {
                    Text(c.saved ? "¡Idea guardada!" : "Escribe tu idea aquí…").padding(.leading,5)
                }
                TextEditor(text:$c.draft).scrollContentBackground(.hidden).focused($focus).disabled(c.saved)
            }.font(Font(dialogueFont)).foregroundStyle(.white).tint(.white)
                .frame(width:344,height:58+h,alignment:.topLeading).offset(x:47,y:78)
            Text(mark).font(.system(size:46,weight:.black)).foregroundStyle(.black)
                .shadow(color:.white,radius:0,x:4,y:0).shadow(color:.white,radius:0,x:-4,y:0)
                .shadow(color:.white,radius:0,x:0,y:4).shadow(color:.white,radius:0,x:0,y:-4)
                .rotationEffect(.degrees(10)).scaleEffect(c.saved ? 1.18 : 1)
                .offset(x:40,y:140+h).allowsHitTesting(false)
            Button(action:c.dismiss) { EmptyView() }
                .keyboardShortcut(.cancelAction).frame(width:0,height:0).opacity(0)
            if !c.error.isEmpty {
                Text(c.error).font(.system(size:11,weight:.bold)).foregroundStyle(.white)
                    .padding(4).background(.black).offset(x:96,y:138+h)
            }
            Button(action:c.send) {
                Text(c.saved ? "¡LISTO!" : "ENVIAR  ⌘↩")
                    .font(.system(size:15,weight:.black)).italic().foregroundStyle(.black)
                    .padding(.horizontal,14).padding(.vertical,5).background(motion.over ? Color.yellow : .white)
                    .border(.black,width:3)
            }.keyboardShortcut(.return,modifiers:.command).buttonStyle(.plain)
                .rotationEffect(.degrees(motion.over ? 2 : -5)).scaleEffect(motion.over ? 1.06 : 1)
                .onHover { motion.over = $0 }.offset(x:283,y:164+h)
                .disabled(c.saved || c.draft.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
        }
        .frame(width:654,height:218+h,alignment:.topLeading)
        .animation(reduce ? nil : .easeOut(duration:0.14),value:motion.over)
        .animation(reduce ? nil : .easeOut(duration:0.16),value:mark)
        .scaleEffect(motion.opened ? 1 : 0.84,anchor:.trailing).opacity(motion.opened ? 1 : 0)
        .scaleEffect(c.scale)
        .frame(width:ceil(654*c.scale),height:ceil((218+h)*c.scale))
        .environment(\.colorScheme,.dark)
        .onAppear {
            focus = true
            withAnimation(reduce ? nil : .easeOut(duration:0.19)) { motion.opened = true }
        }
    }
}
struct SettingsView:View {
    @ObservedObject var c:Controller
    func heading(_ number:String,_ title:String) -> some View {
        HStack(spacing:10) {
            Text(number).font(.system(size:13,weight:.black)).italic()
                .padding(4).foregroundStyle(.black).background(.white).rotationEffect(.degrees(-6))
            Text(title).font(Font(dialogueFont))
        }
    }
    var body:some View {
        ZStack(alignment:.topLeading) {
            Cut([3,41,581,19,557,529,31,552]).fill(.black)
            Cut([10,46,574,25,550,522,37,544]).fill(.white)
            Cut([18,52,565,33,544,515,44,536]).fill(.black)
            Text("ZETTEL").font(.system(size:32,weight:.black)).italic().tracking(-1)
                .padding(.horizontal,18).padding(.vertical,4).background(.black).border(.white,width:3)
                .rotationEffect(.degrees(-5)).offset(x:34,y:11)
            Button(action:{ c.prefs.close() }) {
                Image(systemName:"xmark").font(.system(size:17,weight:.black)).frame(width:32,height:30)
                    .background(.black).border(.white,width:2)
            }.buttonStyle(.plain).keyboardShortcut(.cancelAction).help("Cerrar").rotationEffect(.degrees(7)).offset(x:517,y:43)
            VStack(alignment:.leading,spacing:15) {
                HStack {
                    heading("01","Carpeta de ideas")
                    Spacer()
                    Button("Elegir carpeta…",action:c.choose)
                }
                Text(c.folder.isEmpty ? "Elige dónde guardar tus archivos Markdown." : c.folder)
                    .lineLimit(1).truncationMode(.middle).help(c.folder)
                Rectangle().frame(height:1).opacity(0.55)
                HStack {
                    heading("02","Atajo global")
                    Spacer()
                    Text(c.shortcut).font(.system(size:17,weight:.bold))
                    Button(c.recording ? "Cancelar" : "Cambiar…",action:c.record)
                }
                Text(!c.hotError.isEmpty ? c.hotError : c.recording ? "Pulsa el nuevo atajo. Esc para cancelar." : "Usa el atajo desde cualquier aplicación.")
                    .font(light(14)).lineLimit(2)
                Rectangle().frame(height:1).opacity(0.55)
                HStack {
                    heading("03","Posición")
                    Spacer()
                    ForEach([3,2,4,1,0],id:\.self) { i in
                        Button { c.position = i } label: {
                            ZStack {
                                Rectangle().fill(i == c.position ? Color.white : .black)
                                Rectangle().strokeBorder(.white,lineWidth:1.5)
                                Rectangle().fill(i == c.position ? Color.black : .white)
                                    .frame(width:11,height:8)
                                    .offset(x:i == 4 ? 0 : i%2 == 0 ? 9 : -9,
                                            y:i == 4 ? 0 : i < 2 ? 6 : -6)
                            }.frame(width:38,height:28)
                        }.buttonStyle(.plain).help(positions[i]).accessibilityLabel(positions[i])
                    }
                }
                Text(positions[c.position]).font(light(14)).frame(maxWidth:.infinity,alignment:.trailing)
                Rectangle().frame(height:1).opacity(0.55)
                HStack {
                    heading("04","Tamaño del diálogo")
                    Spacer()
                    Button("−") { c.percent = max(70,c.percent-5) }
                        .disabled(c.percent <= 70).accessibilityLabel("Reducir tamaño")
                    Button { c.percent = 100 } label: {
                        Text("\(c.percent) %").font(.system(size:16,weight:.bold)).frame(width:69)
                    }.buttonStyle(.plain).help("Restablecer al 100 %")
                    Button("+") { c.percent = min(150,c.percent+5) }
                        .disabled(c.percent >= 150).accessibilityLabel("Aumentar tamaño")
                }
                Rectangle().frame(height:1).opacity(0.55)
                HStack {
                    heading("05","Personaje")
                    Spacer()
                    if let image = c.portrait {
                        Image(nsImage:image).resizable().scaledToFill().frame(width:32,height:32).clipped()
                        Button("Cambiar") { c.choosePortrait() }
                        Button(c.closed == nil ? "+ Parpadeo" : "Parpadeo") { c.choosePortrait(blink:true) }
                            .help("Añadir otra imagen con los ojos cerrados")
                        Button(action:c.removePortrait) { Image(systemName:"trash") }
                            .buttonStyle(.plain).help("Quitar personaje")
                    } else {
                        Button("Elegir imagen…") { c.choosePortrait() }
                    }
                }
                Spacer(minLength:2)
                HStack {
                    Image(nsImage:helmet).renderingMode(.template)
                    Text("Ajustes").font(light(15))
                    Spacer()
                    Button("ANOTAR IDEA  ↗",action:c.show).disabled(c.folder.isEmpty || c.recording)
                        .opacity(c.folder.isEmpty ? 0.45 : 1)
                }
            }.frame(width:445,height:420).offset(x:67,y:76)
        }.frame(width:584,height:557).font(light(15)).foregroundStyle(.white)
            .buttonStyle(PrintButton()).environment(\.colorScheme,.dark)
    }
}
if CommandLine.arguments.contains("--test") {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
    let note = "# Idea\n\n¡Hola! ⚡️"
    let a = try saveIdea(note,in:dir)
    let b = try saveIdea(note,in:dir)
    let value = try String(contentsOf:a,encoding:.utf8)
    precondition(a != b && value == note+"\n")
    precondition(CTFontCopyPostScriptName(face) as String == "SpaceGrotesk-Light")
    let testImage = thumbnail(Bundle.main.url(forResource:"Helmet",withExtension:"png")!)
    precondition(testImage.flatMap { NSImage(data:$0) } != nil)
    precondition(thumbnail(a) == nil)
    try FileManager.default.removeItem(at:dir)
    print("Markdown, fuente e importación de imagen OK")
    exit(0)
}
let app = NSApplication.shared
let controller = Controller()
controller.prefs.delegate = controller
app.delegate = controller
app.setActivationPolicy(.accessory)
app.run()
