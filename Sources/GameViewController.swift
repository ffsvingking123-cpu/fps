import UIKit
import SceneKit
import AVFoundation
import QuartzCore

// MARK: - Core Types & Config

enum WeaponId: String, CaseIterable { case ak47, m4a1s, awp, deagle, knife }

struct WeaponSpec {
    let id: WeaponId, name: String, shortName: String, slotLabel: String
    let isMelee: Bool, hasScope: Bool, suppressed: Bool, automatic: Bool
    let damage: Float, headshotMult: Float, fireRate: Float
    let magSize: Int, reserveAmmo: Int, reloadTime: Float
    let baseSpread: Float, moveSpread: Float, recoilPitch: Float, recoilYaw: Float
    let range: Float, moveSpeedMult: Float, price: Int
    let zoomFov: CGFloat, zoomFov2: CGFloat
    let hipPos: SCNVector3, adsPos: SCNVector3
}

let kWeaponOrder: [WeaponId] = [.ak47, .m4a1s, .awp, .deagle, .knife]
let kWeapons: [WeaponId: WeaponSpec] = [
    .ak47: WeaponSpec(id: .ak47, name: "AK-47", shortName: "AK-47", slotLabel: "1", isMelee: false, hasScope: false, suppressed: false, automatic: true, damage: 36, headshotMult: 4.0, fireRate: 10.0, magSize: 30, reserveAmmo: 90, reloadTime: 2.2, baseSpread: 0.004, moveSpread: 0.048, recoilPitch: 0.022, recoilYaw: 0.011, range: 120, moveSpeedMult: 0.94, price: 2700, zoomFov: 56, zoomFov2: 56, hipPos: SCNVector3(0.22, -0.21, -0.44), adsPos: SCNVector3(0, -0.142, -0.32)),
    .m4a1s: WeaponSpec(id: .m4a1s, name: "M4A1-S", shortName: "M4A1-S", slotLabel: "2", isMelee: false, hasScope: false, suppressed: true, automatic: true, damage: 33, headshotMult: 3.1, fireRate: 10.5, magSize: 25, reserveAmmo: 75, reloadTime: 2.0, baseSpread: 0.0025, moveSpread: 0.036, recoilPitch: 0.014, recoilYaw: 0.007, range: 120, moveSpeedMult: 0.96, price: 2900, zoomFov: 52, zoomFov2: 52, hipPos: SCNVector3(0.21, -0.21, -0.43), adsPos: SCNVector3(0, -0.155, -0.31)),
    .awp: WeaponSpec(id: .awp, name: "AWP", shortName: "AWP", slotLabel: "3", isMelee: false, hasScope: true, suppressed: false, automatic: false, damage: 115, headshotMult: 4.0, fireRate: 0.72, magSize: 5, reserveAmmo: 25, reloadTime: 2.8, baseSpread: 0.0005, moveSpread: 0.09, recoilPitch: 0.072, recoilYaw: 0.015, range: 180, moveSpeedMult: 0.84, price: 4750, zoomFov: 34, zoomFov2: 14, hipPos: SCNVector3(0.23, -0.22, -0.46), adsPos: SCNVector3(0, -0.16, -0.24)),
    .deagle: WeaponSpec(id: .deagle, name: "Desert Eagle", shortName: "DEAGLE", slotLabel: "4", isMelee: false, hasScope: false, suppressed: false, automatic: false, damage: 54, headshotMult: 3.8, fireRate: 3.5, magSize: 7, reserveAmmo: 35, reloadTime: 1.75, baseSpread: 0.005, moveSpread: 0.04, recoilPitch: 0.045, recoilYaw: 0.016, range: 95, moveSpeedMult: 1.0, price: 700, zoomFov: 60, zoomFov2: 60, hipPos: SCNVector3(0.20, -0.19, -0.38), adsPos: SCNVector3(0, -0.118, -0.30)),
    .knife: WeaponSpec(id: .knife, name: "Karambit", shortName: "KNIFE", slotLabel: "5", isMelee: true, hasScope: false, suppressed: false, automatic: false, damage: 65, headshotMult: 1.8, fireRate: 1.8, magSize: 0, reserveAmmo: 0, reloadTime: 0, baseSpread: 0, moveSpread: 0, recoilPitch: 0, recoilYaw: 0, range: 3.2, moveSpeedMult: 1.12, price: 0, zoomFov: 78, zoomFov2: 78, hipPos: SCNVector3(0.22, -0.22, -0.34), adsPos: SCNVector3(0.16, -0.20, -0.32)),
]

enum GameMode: String, CaseIterable {
    case rounds, deathmatch, practice
    var label: String { self == .rounds ? "Round Match" : (self == .deathmatch ? "Deathmatch" : "Aim Range") }
}
enum GamePhase { case menu, playing, paused, roundEnd, victory, defeat }

enum HudElementId: String, CaseIterable, Codable {
    case joystick, fire, scope, reload, jump, crouch, radar, scoreboard, vitals, weapons
    var label: String {
        switch self {
        case .joystick: return "Move Stick"; case .fire: return "Fire Button"; case .scope: return "Aim / Scope"
        case .reload: return "Reload"; case .jump: return "Jump"; case .crouch: return "Crouch"
        case .radar: return "Radar Map"; case .scoreboard: return "Scoreboard"; case .vitals: return "HP & Armor"; case .weapons: return "Weapons Bar"
        }
    }
}

struct HudElementLayout: Codable { var x, y, scale, opacity: CGFloat; var visible: Bool }
struct CrosshairConfig: Codable { var color: String; var size, gap, thickness: CGFloat; var dot, dynamic: Bool }
enum GraphicsPreset: String, Codable, CaseIterable { case low, medium, high, ultra, custom }
enum ShadowQuality: String, Codable, CaseIterable {
    case off, low, high, ultra
    var mapSize: CGFloat { self == .off ? 0 : (self == .low ? 1024 : (self == .high ? 2048 : 4096)) }
}
enum TimeOfDay: String, Codable, CaseIterable {
    case midday, afternoon, golden
    var label: String { self == .midday ? "Noon" : (self == .afternoon ? "Afternoon" : "Golden") }
}
struct GraphicsConfig: Codable {
    var preset: GraphicsPreset; var resolutionScale: CGFloat; var shadows: ShadowQuality
    var fov, exposure, fogDensity, envIntensity: CGFloat; var effects: Bool; var timeOfDay: TimeOfDay
}

let kGraphicsPresets: [GraphicsPreset: GraphicsConfig] = [
    .low: GraphicsConfig(preset: .low, resolutionScale: 0.75, shadows: .off, fov: 75, exposure: 0.95, fogDensity: 0.85, envIntensity: 0.65, effects: false, timeOfDay: .midday),
    .medium: GraphicsConfig(preset: .medium, resolutionScale: 1.0, shadows: .low, fov: 78, exposure: 1.0, fogDensity: 0.60, envIntensity: 0.95, effects: true, timeOfDay: .afternoon),
    .high: GraphicsConfig(preset: .high, resolutionScale: 1.15, shadows: .high, fov: 80, exposure: 1.02, fogDensity: 0.48, envIntensity: 1.15, effects: true, timeOfDay: .afternoon),
    .ultra: GraphicsConfig(preset: .ultra, resolutionScale: 1.35, shadows: .ultra, fov: 82, exposure: 1.05, fogDensity: 0.38, envIntensity: 1.35, effects: true, timeOfDay: .golden),
]
let kCrosshairColors = ["#5eead4", "#4ade80", "#facc15", "#f87171", "#f8fafc", "#c084fc"]

struct HudConfig: Codable {
    var layout: [String: HudElementLayout]
    var crosshair: CrosshairConfig
    var sensitivity: CGFloat
    var autoFire: Bool
    var graphics: GraphicsConfig
    static let storageKey = "sandstrike_ios_hud_v2"
    static func makeDefault() -> HudConfig {
        HudConfig(
            layout: [
                HudElementId.joystick.rawValue: HudElementLayout(x: 14, y: 74, scale: 1.0, opacity: 0.90, visible: true),
                HudElementId.fire.rawValue: HudElementLayout(x: 87, y: 78, scale: 1.05, opacity: 0.95, visible: true),
                HudElementId.scope.rawValue: HudElementLayout(x: 73, y: 80, scale: 1.0, opacity: 0.92, visible: true),
                HudElementId.reload.rawValue: HudElementLayout(x: 82, y: 58, scale: 0.95, opacity: 0.90, visible: true),
                HudElementId.jump.rawValue: HudElementLayout(x: 92, y: 58, scale: 0.95, opacity: 0.90, visible: true),
                HudElementId.crouch.rawValue: HudElementLayout(x: 72, y: 60, scale: 0.95, opacity: 0.90, visible: true),
                HudElementId.radar.rawValue: HudElementLayout(x: 10, y: 15, scale: 0.95, opacity: 0.95, visible: true),
                HudElementId.scoreboard.rawValue: HudElementLayout(x: 50, y: 7, scale: 0.95, opacity: 0.95, visible: true),
                HudElementId.vitals.rawValue: HudElementLayout(x: 14, y: 92, scale: 0.95, opacity: 0.95, visible: true),
                HudElementId.weapons.rawValue: HudElementLayout(x: 50, y: 90, scale: 0.95, opacity: 0.95, visible: true),
            ],
            crosshair: CrosshairConfig(color: "#5eead4", size: 8, gap: 5, thickness: 2, dot: true, dynamic: true),
            sensitivity: 1.0, autoFire: false, graphics: kGraphicsPresets[.high]!
        )
    }
    static func load() -> HudConfig {
        guard let d = UserDefaults.standard.data(forKey: storageKey),
              var cfg = try? JSONDecoder().decode(HudConfig.self, from: d) else { return makeDefault() }
        let def = makeDefault()
        for id in HudElementId.allCases where cfg.layout[id.rawValue] == nil { cfg.layout[id.rawValue] = def.layout[id.rawValue] }
        return cfg
    }
    func save() { if let d = try? JSONEncoder().encode(self) { UserDefaults.standard.set(d, forKey: HudConfig.storageKey) } }
    func el(_ id: HudElementId) -> HudElementLayout { layout[id.rawValue] ?? HudConfig.makeDefault().layout[id.rawValue]! }
    mutating func setEl(_ id: HudElementId, _ v: HudElementLayout) { layout[id.rawValue] = v }
}

struct ColliderAABB { let minX, maxX, minY, maxY, minZ, maxZ: Float; let radar, isCrate: Bool }
struct RampSurface { let minX, maxX, minZ, maxZ, startY, endY: Float }
struct KillFeedEntry { let id: Int; let killer, victim: String; let weapon: WeaponId; let headshot, isPlayerKill: Bool; let timestamp: TimeInterval }
enum EnemyArchetype: CaseIterable { case eliteCrew, phoenix, guerrilla }

final class EnemyEntity {
    let id: Int; let name: String; let archetype: EnemyArchetype
    let root, bodyPivot, torsoNode, leftHip, leftKnee, rightHip, rightKnee, muzzleFlash, hpBg, hpFill: SCNNode
    var pos: SCNVector3; var yaw: Float = 0; var hp: Float = 100; let maxHp: Float = 100
    var alive = true; var deathTimer: Float = 0; var waypointIdx = 0; var walkCycle: Float = 0
    var fireCooldown: Float = 1.2; var flashTimer: Float = 0; var hitFlashTimer: Float = 0; var firingRadarTimer: Float = 0
    init(id: Int, name: String, archetype: EnemyArchetype, root: SCNNode, bodyPivot: SCNNode, torsoNode: SCNNode,
         leftHip: SCNNode, leftKnee: SCNNode, rightHip: SCNNode, rightKnee: SCNNode, muzzleFlash: SCNNode,
         hpBg: SCNNode, hpFill: SCNNode, pos: SCNVector3) {
        self.id = id; self.name = name; self.archetype = archetype; self.root = root; self.bodyPivot = bodyPivot
        self.torsoNode = torsoNode; self.leftHip = leftHip; self.leftKnee = leftKnee; self.rightHip = rightHip
        self.rightKnee = rightKnee; self.muzzleFlash = muzzleFlash; self.hpBg = hpBg; self.hpFill = hpFill; self.pos = pos
    }
}

final class TracerFX { let node: SCNNode; var life: Float; let maxLife: Float; init(_ n: SCNNode, _ l: Float) { node = n; life = l; maxLife = l } }
final class ParticleFX { let node: SCNNode; var vel: SCNVector3; var life: Float; let maxLife: Float; let g: Float; init(_ n: SCNNode, _ v: SCNVector3, _ l: Float, _ g: Float) { node = n; vel = v; life = l; maxLife = l; self.g = g } }

// MARK: - Math & Scene Helpers

extension UIColor {
    convenience init(hex: String, alpha: CGFloat = 1) {
        var n: UInt64 = 0; Scanner(string: hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)).scanHexInt64(&n)
        self.init(red: CGFloat((n >> 16) & 0xFF) / 255, green: CGFloat((n >> 8) & 0xFF) / 255, blue: CGFloat(n & 0xFF) / 255, alpha: alpha)
    }
    convenience init(rgb: Int, alpha: CGFloat = 1) {
        self.init(red: CGFloat((rgb >> 16) & 0xFF) / 255, green: CGFloat((rgb >> 8) & 0xFF) / 255, blue: CGFloat(rgb & 0xFF) / 255, alpha: alpha)
    }
}

func clampF(_ v: Float, _ lo: Float, _ hi: Float) -> Float { min(hi, max(lo, v)) }
func clampCG(_ v: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat { min(hi, max(lo, v)) }
func lerpF(_ a: Float, _ b: Float, _ t: Float) -> Float { a + (b - a) * t }
func vLen(_ v: SCNVector3) -> Float { sqrtf(v.x * v.x + v.y * v.y + v.z * v.z) }
func vSub(_ a: SCNVector3, _ b: SCNVector3) -> SCNVector3 { SCNVector3(a.x - b.x, a.y - b.y, a.z - b.z) }
func vAdd(_ a: SCNVector3, _ b: SCNVector3) -> SCNVector3 { SCNVector3(a.x + b.x, a.y + b.y, a.z + b.z) }
func vMul(_ a: SCNVector3, _ s: Float) -> SCNVector3 { SCNVector3(a.x * s, a.y * s, a.z * s) }
func vDot(_ a: SCNVector3, _ b: SCNVector3) -> Float { a.x * b.x + a.y * b.y + a.z * b.z }
func vNorm(_ v: SCNVector3) -> SCNVector3 { let l = vLen(v); return l > 0.0001 ? SCNVector3(v.x / l, v.y / l, v.z / l) : SCNVector3(0, 0, -1) }

func makeMat(_ color: UIColor, rough: CGFloat = 0.72, metal: CGFloat = 0.05) -> SCNMaterial {
    let m = SCNMaterial(); m.lightingModel = .physicallyBased
    m.diffuse.contents = color; m.roughness.contents = rough; m.metalness.contents = metal; return m
}
func makeBasic(_ color: UIColor, dbl: Bool = false) -> SCNMaterial {
    let m = SCNMaterial(); m.lightingModel = .constant; m.diffuse.contents = color; m.isDoubleSided = dbl; return m
}
func makePBR(_ diff: UIImage, norm: UIImage? = nil, rough: UIImage? = nil, rVal: CGFloat = 0.85, metal: CGFloat = 0.02, rx: Float = 1, ry: Float = 1) -> SCNMaterial {
    let m = SCNMaterial(); m.lightingModel = .physicallyBased
    let t = SCNMatrix4MakeScale(rx, ry, 1)
    m.diffuse.contents = diff; m.diffuse.wrapS = .repeat; m.diffuse.wrapT = .repeat; m.diffuse.contentsTransform = t
    if let n = norm { m.normal.contents = n; m.normal.wrapS = .repeat; m.normal.wrapT = .repeat; m.normal.contentsTransform = t; m.normal.intensity = 0.9 }
    if let r = rough { m.roughness.contents = r; m.roughness.wrapS = .repeat; m.roughness.wrapT = .repeat; m.roughness.contentsTransform = t }
    else { m.roughness.contents = rVal }
    m.metalness.contents = metal; return m
}
func boxN(_ w: CGFloat, _ h: CGFloat, _ d: CGFloat, _ m: SCNMaterial, ch: CGFloat = 0) -> SCNNode { let g = SCNBox(width: w, height: h, length: d, chamferRadius: ch); g.materials = [m]; return SCNNode(geometry: g) }
func cylN(_ r: CGFloat, _ h: CGFloat, _ m: SCNMaterial, segs: Int = 14) -> SCNNode { let g = SCNCylinder(radius: r, height: h); g.radialSegmentCount = segs; g.materials = [m]; return SCNNode(geometry: g) }
func coneN(_ tr: CGFloat, _ br: CGFloat, _ h: CGFloat, _ m: SCNMaterial) -> SCNNode { let g = SCNCone(topRadius: tr, bottomRadius: br, height: h); g.radialSegmentCount = 10; g.materials = [m]; return SCNNode(geometry: g) }
func capN(_ r: CGFloat, _ h: CGFloat, _ m: SCNMaterial) -> SCNNode { let g = SCNCapsule(capRadius: r, height: h); g.materials = [m]; return SCNNode(geometry: g) }
func sphN(_ r: CGFloat, _ m: SCNMaterial, segs: Int = 16) -> SCNNode { let g = SCNSphere(radius: r); g.segmentCount = segs; g.materials = [m]; return SCNNode(geometry: g) }
func torN(_ rr: CGFloat, _ pr: CGFloat, _ m: SCNMaterial, segs: Int = 16) -> SCNNode { let g = SCNTorus(ringRadius: rr, pipeRadius: pr); g.ringSegmentCount = segs; g.pipeSegmentCount = 8; g.materials = [m]; return SCNNode(geometry: g) }
func plnN(_ w: CGFloat, _ h: CGFloat, _ m: SCNMaterial) -> SCNNode { let g = SCNPlane(width: w, height: h); g.materials = [m]; return SCNNode(geometry: g) }

// MARK: - Procedural Audio

final class ProceduralAudio {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let fmt = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
    var muted = false
    init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        engine.attach(player); engine.connect(player, to: engine.mainMixerNode, format: fmt); try? engine.start()
    }
    private func play(_ dur: Float, _ gen: (Float, Float) -> Float) {
        if muted { return }
        if !engine.isRunning { try? engine.start() }
        let n = AVAudioFrameCount(max(64, Int(44100 * dur)))
        guard let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: n), let ch = buf.floatChannelData?[0] else { return }
        buf.frameLength = n
        for i in 0..<Int(n) { ch[i] = clampF(gen(Float(i) / 44100, Float(i) / Float(n)), -0.95, 0.95) }
        player.scheduleBuffer(buf, completionHandler: nil)
        if !player.isPlaying { player.play() }
    }
    func playShot(_ w: WeaponId) {
        switch w {
        case .ak47: play(0.16) { t, p in (Float.random(in: -1...1) * 0.65 + sinf(2 * Float.pi * lerpF(180, 58, p) * t) * 0.55) * expf(-p * 11) * 0.62 }
        case .m4a1s: play(0.11) { t, p in (Float.random(in: -1...1) * 0.35 + sinf(2 * Float.pi * lerpF(310, 120, p) * t) * 0.3) * expf(-p * 14) * 0.45 }
        case .awp: play(0.36) { t, p in (Float.random(in: -1...1) * 0.85 * expf(-p * 12) + sinf(2 * Float.pi * lerpF(140, 36, p) * t) * 0.78) * expf(-p * 6.5) * 0.85 }
        case .deagle: play(0.20) { t, p in (Float.random(in: -1...1) * 0.72 + sinf(2 * Float.pi * lerpF(240, 72, p) * t) * 0.58) * expf(-p * 9.5) * 0.68 }
        case .knife: play(0.12) { _, p in Float.random(in: -1...1) * sinf(p * Float.pi) * 0.28 }
        }
    }
    func playHit(hs: Bool) {
        if hs { play(0.14) { t, p in (sinf(2 * Float.pi * 1650 * t) * 0.45 + sinf(2 * Float.pi * 2480 * t) * 0.3) * expf(-p * 10) } }
        else { play(0.06) { t, p in sinf(2 * Float.pi * 760 * t) * expf(-p * 18) * 0.26 } }
    }
    func playReload() {
        play(0.14) { t, p in ((p < 0.2 ? sinf(2 * Float.pi * 520 * t) * expf(-p * 30) : 0) + ((p > 0.6 && p < 0.85) ? sinf(2 * Float.pi * 880 * t) * expf(-(p - 0.6) * 26) : 0)) * 0.32 }
    }
    func playStep() { play(0.06) { _, p in Float.random(in: -1...1) * expf(-p * 24) * 0.14 } }
}

// MARK: - Procedural PBR Textures

struct ProceduralTextures {
    let sandD, sandN, sandR, wallD, wallN, wallR, crateD, crateN, crateR, doorD, doorR: UIImage
    let walnut, muzzleFlash, siteA, siteB, aoBox, aoRad, facePlain, faceMask: UIImage

    private static func canvas(_ sz: Int, _ draw: (CGContext, CGFloat) -> Void) -> UIImage {
        let f = UIGraphicsImageRendererFormat(); f.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: sz, height: sz), format: f).image { draw($0.cgContext, CGFloat(sz)) }
    }
    private static func normRough(from img: UIImage, str: Float, loR: Float, hiR: Float) -> (UIImage, UIImage) {
        let sz = 128, tot = sz * sz, cs = CGColorSpaceCreateDeviceRGB()
        var gray = [Float](repeating: 0.5, count: tot), rgba = [UInt8](repeating: 0, count: tot * 4)
        if let cg = img.cgImage, let ctx = CGContext(data: &rgba, width: sz, height: sz, bitsPerComponent: 8, bytesPerRow: sz * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) {
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: sz, height: sz))
            for i in 0..<tot { gray[i] = (0.299 * Float(rgba[i*4]) + 0.587 * Float(rgba[i*4+1]) + 0.114 * Float(rgba[i*4+2])) / 255 }
        }
        var nb = [UInt8](repeating: 255, count: tot * 4), rb = [UInt8](repeating: 255, count: tot * 4)
        for y in 0..<sz {
            let ym = (y - 1 + sz) % sz, yp = (y + 1) % sz
            for x in 0..<sz {
                let xm = (x - 1 + sz) % sz, xp = (x + 1) % sz
                let nx = -(gray[y*sz+xp] - gray[y*sz+xm]) * str, ny = -(gray[yp*sz+x] - gray[ym*sz+x]) * str
                let inv = 1 / sqrtf(nx*nx + ny*ny + 1), idx = (y*sz+x) * 4
                nb[idx] = UInt8(clampF((nx*inv*0.5+0.5)*255, 0, 255)); nb[idx+1] = UInt8(clampF((ny*inv*0.5+0.5)*255, 0, 255)); nb[idx+2] = UInt8(clampF((inv*0.5+0.5)*255, 0, 255))
                let rv = UInt8(clampF(lerpF(hiR, loR, gray[y*sz+x])*255, 0, 255))
                rb[idx] = rv; rb[idx+1] = rv; rb[idx+2] = rv
            }
        }
        func mk(_ b: [UInt8]) -> UIImage {
            var c = b
            guard let ctx = CGContext(data: &c, width: sz, height: sz, bitsPerComponent: 8, bytesPerRow: sz * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
                  let cg = ctx.makeImage() else { return img }
            return UIImage(cgImage: cg)
        }
        return (mk(nb), mk(rb))
    }
    static func sky(for tod: TimeOfDay) -> UIImage {
        let w = 512, h = 256, f = UIGraphicsImageRendererFormat(); f.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: w, height: h), format: f).image { rc in
            let ctx = rc.cgContext
            let cols: [CGColor] = tod == .midday
                ? [UIColor(rgb: 0x1e5ca6).cgColor, UIColor(rgb: 0x5ea3dc).cgColor, UIColor(rgb: 0xcfe2ef).cgColor, UIColor(rgb: 0xcbb086).cgColor, UIColor(rgb: 0x8f7149).cgColor]
                : (tod == .afternoon
                   ? [UIColor(rgb: 0x1e4d88).cgColor, UIColor(rgb: 0x5b94cc).cgColor, UIColor(rgb: 0xead8be).cgColor, UIColor(rgb: 0xcda876).cgColor, UIColor(rgb: 0x82623c).cgColor]
                   : [UIColor(rgb: 0x1d3560).cgColor, UIColor(rgb: 0x6f739a).cgColor, UIColor(rgb: 0xf4b678).cgColor, UIColor(rgb: 0xc68852).cgColor, UIColor(rgb: 0x6d4a2a).cgColor])
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cols as CFArray, locations: [0, 0.28, 0.5, 0.62, 1]) {
                ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: h), options: [])
            }
            let sp = CGPoint(x: tod == .golden ? 350 : (tod == .afternoon ? 330 : 280), y: tod == .golden ? 112 : (tod == .afternoon ? 82 : 44))
            let sc = [UIColor(white: 1, alpha: 0.95).cgColor, UIColor(rgb: 0xffe4ad, alpha: 0.45).cgColor, UIColor(rgb: 0xffe4ad, alpha: 0).cgColor] as CFArray
            if let sg = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: sc, locations: [0, 0.25, 1]) {
                ctx.drawRadialGradient(sg, startCenter: sp, startRadius: 2, endCenter: sp, endRadius: 56, options: [])
            }
        }
    }
    static func generate() -> ProceduralTextures {
        let sandD = canvas(256) { c, s in
            c.setFillColor(UIColor(rgb: 0xd0b082).cgColor); c.fill(CGRect(x: 0, y: 0, width: s, height: s))
            for _ in 0..<2000 { c.setFillColor(UIColor(rgb: Bool.random() ? 0x8f6b3e : 0xf4e1be, alpha: CGFloat.random(in: 0.04...0.15)).cgColor); c.fill(CGRect(x: CGFloat.random(in: 0..<s), y: CGFloat.random(in: 0..<s), width: 2, height: 2)) }
            c.setStrokeColor(UIColor(rgb: 0x8d6c43, alpha: 0.22).cgColor); c.setLineWidth(1.5)
            for r in 0..<8 { let y = CGFloat(r) * 32; c.stroke(CGRect(x: 0, y: y, width: s, height: 32)); let off: CGFloat = r % 2 == 0 ? 0 : 16; for col in 0..<8 { c.move(to: CGPoint(x: CGFloat(col)*32+off, y: y)); c.addLine(to: CGPoint(x: CGFloat(col)*32+off, y: y+32)) }; c.strokePath() }
        }
        let (sandN, sandR) = normRough(from: sandD, str: 2.2, loR: 0.78, hiR: 0.98)
        let wallD = canvas(256) { c, s in
            c.setFillColor(UIColor(rgb: 0xd8bf97).cgColor); c.fill(CGRect(x: 0, y: 0, width: s, height: s))
            c.setFillColor(UIColor(rgb: 0xb06c48, alpha: 0.42).cgColor); c.fill(CGRect(x: 0, y: 28, width: s, height: 14)); c.fill(CGRect(x: 0, y: s-46, width: s, height: 46))
            c.setStrokeColor(UIColor(rgb: 0x7e5f3d, alpha: 0.35).cgColor); c.setLineWidth(2)
            for r in 0..<8 { let y = CGFloat(r) * 32; c.move(to: CGPoint(x: 0, y: y)); c.addLine(to: CGPoint(x: s, y: y)); let off: CGFloat = r % 2 == 0 ? 0 : 32; for col in 0..<4 { let x = (CGFloat(col)*64+off).truncatingRemainder(dividingBy: s); c.move(to: CGPoint(x: x, y: y)); c.addLine(to: CGPoint(x: x, y: y+32)) } }; c.strokePath()
            for _ in 0..<1400 { c.setFillColor(UIColor(rgb: 0x6f5134, alpha: CGFloat.random(in: 0.03...0.11)).cgColor); c.fill(CGRect(x: CGFloat.random(in: 0..<s), y: CGFloat.random(in: 0..<s), width: 2, height: 2)) }
        }
        let (wallN, wallR) = normRough(from: wallD, str: 3.0, loR: 0.72, hiR: 0.96)
        let crateD = canvas(256) { c, s in
            c.setFillColor(UIColor(rgb: 0x9b7245).cgColor); c.fill(CGRect(x: 0, y: 0, width: s, height: s))
            for i in 0..<8 { c.setFillColor(UIColor(rgb: i%2==0 ? 0x8d653b : 0xa57b4e, alpha: 0.5).cgColor); c.fill(CGRect(x: 0, y: CGFloat(i)*32, width: s, height: 30)) }
            c.setStrokeColor(UIColor(rgb: 0x734e2a).cgColor); c.setLineWidth(24); c.move(to: CGPoint(x: 20, y: 20)); c.addLine(to: CGPoint(x: s-20, y: s-20)); c.strokePath()
            c.setStrokeColor(UIColor(rgb: 0x5c3c20).cgColor); c.setLineWidth(28); c.stroke(CGRect(x: 14, y: 14, width: s-28, height: s-28))
            let a: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 18), .foregroundColor: UIColor(rgb: 0x3b2613, alpha: 0.72)]
            ("▲ UP" as NSString).draw(at: CGPoint(x: 34, y: 32), withAttributes: a); ("D-02" as NSString).draw(at: CGPoint(x: s-82, y: s-56), withAttributes: a)
        }
        let (crateN, crateR) = normRough(from: crateD, str: 3.4, loR: 0.65, hiR: 0.94)
        let doorD = canvas(256) { c, s in
            c.setFillColor(UIColor(rgb: 0x4b5358).cgColor); c.fill(CGRect(x: 0, y: 0, width: s, height: s))
            c.setStrokeColor(UIColor(rgb: 0x2e3438).cgColor); c.setLineWidth(14); c.stroke(CGRect(x: 7, y: 7, width: s-14, height: s-14))
            c.setFillColor(UIColor(rgb: 0x3c4347).cgColor); c.fill(CGRect(x: 24, y: 24, width: s-48, height: 90)); c.fill(CGRect(x: 24, y: 136, width: s-48, height: 96))
            c.setFillColor(UIColor(rgb: 0x737d82).cgColor); for i in 0..<6 { let y = CGFloat(i)*42+22; c.fillEllipse(in: CGRect(x: 12, y: y, width: 7, height: 7)); c.fillEllipse(in: CGRect(x: s-19, y: y, width: 7, height: 7)) }
        }
        let (_, doorR) = normRough(from: doorD, str: 2.0, loR: 0.35, hiR: 0.72)
        let walnut = canvas(128) { c, s in
            c.setFillColor(UIColor(rgb: 0x6b3e1f).cgColor); c.fill(CGRect(x: 0, y: 0, width: s, height: s))
            for i in 0..<24 { c.setFillColor(UIColor(rgb: i%2==0 ? 0x522d14 : 0x824f2a, alpha: 0.35).cgColor); c.fill(CGRect(x: 0, y: CGFloat(i)*(s/24), width: s, height: 3)) }
        }
        let muzzleFlash = canvas(128) { c, s in
            let ctr = CGPoint(x: s/2, y: s/2)
            let cols = [UIColor.white.cgColor, UIColor(rgb: 0xffd26a, alpha: 0.9).cgColor, UIColor(rgb: 0xff7b20, alpha: 0).cgColor] as CFArray
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cols, locations: [0, 0.35, 1]) { c.drawRadialGradient(g, startCenter: ctr, startRadius: 2, endCenter: ctr, endRadius: s*0.45, options: []) }
            c.translateBy(x: ctr.x, y: ctr.y); c.setFillColor(UIColor(rgb: 0xfff3c4, alpha: 0.95).cgColor)
            for i in 0..<6 { c.saveGState(); c.rotate(by: CGFloat(i) * (CGFloat.pi / 3)); let p = UIBezierPath(); p.move(to: CGPoint(x: 0, y: -s*0.48)); p.addLine(to: CGPoint(x: 8, y: 0)); p.addLine(to: CGPoint(x: -8, y: 0)); p.close(); c.addPath(p.cgPath); c.fillPath(); c.restoreGState() }
        }
        func decal(_ ch: String) -> UIImage {
            canvas(256) { c, s in
                c.setStrokeColor(UIColor(rgb: 0xd93a2b, alpha: 0.85).cgColor); c.setLineWidth(18); c.stroke(CGRect(x: 22, y: 22, width: s-44, height: s-44))
                let a: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 144, weight: .black), .foregroundColor: UIColor(rgb: 0xd93a2b, alpha: 0.88)]
                let ns = ch as NSString, sz = ns.size(withAttributes: a); ns.draw(at: CGPoint(x: (s-sz.width)/2, y: (s-sz.height)/2), withAttributes: a)
            }
        }
        let aoBox = canvas(128) { c, s in c.setFillColor(UIColor(white: 0, alpha: 0.65).cgColor); c.fill(CGRect(x: 20, y: 20, width: s-40, height: s-40)); c.setStrokeColor(UIColor(white: 0, alpha: 0.25).cgColor); c.setLineWidth(16); c.stroke(CGRect(x: 20, y: 20, width: s-40, height: s-40)) }
        let aoRad = canvas(128) { c, s in let ctr = CGPoint(x: s/2, y: s/2); let cols = [UIColor(white: 0, alpha: 0.72).cgColor, UIColor(white: 0, alpha: 0.35).cgColor, UIColor(white: 0, alpha: 0).cgColor] as CFArray; if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cols, locations: [0, 0.55, 1]) { c.drawRadialGradient(g, startCenter: ctr, startRadius: 4, endCenter: ctr, endRadius: s*0.48, options: []) } }
        let facePlain = canvas(128) { c, s in
            c.setFillColor(UIColor(rgb: 0xc89570).cgColor); c.fill(CGRect(x: 0, y: 0, width: s, height: s))
            c.setFillColor(UIColor(rgb: 0x2b1d14).cgColor); c.fill(CGRect(x: 34, y: 40, width: 22, height: 6)); c.fill(CGRect(x: 72, y: 40, width: 22, height: 6))
            c.setFillColor(UIColor.white.cgColor); c.fillEllipse(in: CGRect(x: 37, y: 50, width: 16, height: 10)); c.fillEllipse(in: CGRect(x: 75, y: 50, width: 16, height: 10))
            c.setFillColor(UIColor(rgb: 0x1d1612).cgColor); c.fillEllipse(in: CGRect(x: 42, y: 51, width: 7, height: 8)); c.fillEllipse(in: CGRect(x: 80, y: 51, width: 7, height: 8))
            c.setFillColor(UIColor(rgb: 0x6b3a2e).cgColor); c.fill(CGRect(x: 48, y: 88, width: 32, height: 6))
        }
        let faceMask = canvas(128) { c, s in
            c.setFillColor(UIColor(rgb: 0x26282a).cgColor); c.fill(CGRect(x: 0, y: 0, width: s, height: s))
            c.setFillColor(UIColor(rgb: 0xc89570).cgColor); c.fillEllipse(in: CGRect(x: 24, y: 40, width: 80, height: 28))
            c.setFillColor(UIColor.white.cgColor); c.fillEllipse(in: CGRect(x: 36, y: 49, width: 16, height: 10)); c.fillEllipse(in: CGRect(x: 76, y: 49, width: 16, height: 10))
            c.setFillColor(UIColor(rgb: 0x1b1512).cgColor); c.fillEllipse(in: CGRect(x: 41, y: 50, width: 7, height: 8)); c.fillEllipse(in: CGRect(x: 81, y: 50, width: 7, height: 8))
        }
        return ProceduralTextures(sandD: sandD, sandN: sandN, sandR: sandR, wallD: wallD, wallN: wallN, wallR: wallR, crateD: crateD, crateN: crateN, crateR: crateR, doorD: doorD, doorR: doorR, walnut: walnut, muzzleFlash: muzzleFlash, siteA: decal("A"), siteB: decal("B"), aoBox: aoBox, aoRad: aoRad, facePlain: facePlain, faceMask: faceMask)
    }
}

// MARK: - HUD Overlay Views

final class CrosshairView: UIView {
    var config = CrosshairConfig(color: "#5eead4", size: 8, gap: 5, thickness: 2, dot: true, dynamic: true)
    var spreadVisual: CGFloat = 0; var hitMarkerAlpha: CGFloat = 0; var hitMarkerHeadshot = false
    override init(frame: CGRect) { super.init(frame: frame); backgroundColor = .clear; isUserInteractionEnabled = false }
    required init?(coder: NSCoder) { fatalError() }
    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let cx = rect.midX, cy = rect.midY, gap = config.gap + (config.dynamic ? spreadVisual * 14 : 0), len = config.size, th = config.thickness, col = UIColor(hex: config.color)
        func bar(_ r: CGRect) { ctx.setFillColor(UIColor(white: 0, alpha: 0.55).cgColor); ctx.fill(r.insetBy(dx: -0.7, dy: -0.7)); ctx.setFillColor(col.cgColor); ctx.fill(r) }
        bar(CGRect(x: cx - th/2, y: cy - gap - len, width: th, height: len)); bar(CGRect(x: cx - th/2, y: cy + gap, width: th, height: len))
        bar(CGRect(x: cx - gap - len, y: cy - th/2, width: len, height: th)); bar(CGRect(x: cx + gap, y: cy - th/2, width: len, height: th))
        if config.dot { let ds = max(2, th); bar(CGRect(x: cx - ds/2, y: cy - ds/2, width: ds, height: ds)) }
        if hitMarkerAlpha > 0.02 {
            ctx.setStrokeColor((hitMarkerHeadshot ? UIColor(rgb: 0xff3b30, alpha: hitMarkerAlpha) : UIColor(white: 1, alpha: hitMarkerAlpha)).cgColor)
            ctx.setLineWidth(hitMarkerHeadshot ? 2.6 : 2.0); let d1: CGFloat = 5, d2: CGFloat = hitMarkerHeadshot ? 14 : 11
            for sx in [-1, 1] as [CGFloat] { for sy in [-1, 1] as [CGFloat] { ctx.move(to: CGPoint(x: cx+sx*d1, y: cy+sy*d1)); ctx.addLine(to: CGPoint(x: cx+sx*d2, y: cy+sy*d2)) } }
            ctx.strokePath()
        }
    }
}

final class DamageArcView: UIView {
    var flash: CGFloat = 0; var angle: CGFloat = 0
    override init(frame: CGRect) { super.init(frame: frame); backgroundColor = .clear; isUserInteractionEnabled = false }
    required init?(coder: NSCoder) { fatalError() }
    override func draw(_ rect: CGRect) {
        guard flash > 0.02, let ctx = UIGraphicsGetCurrentContext() else { return }
        ctx.setFillColor(UIColor(rgb: 0xef4444, alpha: flash * 0.25).cgColor); ctx.fill(rect)
        let a = -CGFloat.pi / 2 + angle
        ctx.setStrokeColor(UIColor(rgb: 0xff3b30, alpha: min(1, flash * 1.4)).cgColor); ctx.setLineWidth(5); ctx.setLineCap(.round)
        ctx.addArc(center: CGPoint(x: rect.midX, y: rect.midY), radius: min(rect.width, rect.height) * 0.30, startAngle: a - 0.38, endAngle: a + 0.38, clockwise: false); ctx.strokePath()
    }
}

final class ScopeOverlayView: UIView {
    var zoomStage = 0
    override init(frame: CGRect) { super.init(frame: frame); backgroundColor = .clear; isUserInteractionEnabled = false; isHidden = true }
    required init?(coder: NSCoder) { fatalError() }
    override func draw(_ rect: CGRect) {
        guard zoomStage > 0, let ctx = UIGraphicsGetCurrentContext() else { return }
        let cx = rect.midX, cy = rect.midY, r = min(rect.width, rect.height) * (zoomStage == 2 ? 0.44 : 0.46)
        ctx.setFillColor(UIColor.black.cgColor)
        let p = UIBezierPath(rect: rect); p.append(UIBezierPath(arcCenter: CGPoint(x: cx, y: cy), radius: r, startAngle: 0, endAngle: CGFloat.pi * 2, clockwise: true)); p.usesEvenOddFillRule = true
        ctx.addPath(p.cgPath); ctx.fillPath(using: .evenOdd)
        ctx.setStrokeColor(UIColor(white: 0, alpha: 0.92).cgColor); ctx.setLineWidth(1.4)
        ctx.move(to: CGPoint(x: cx - r, y: cy)); ctx.addLine(to: CGPoint(x: cx + r, y: cy))
        ctx.move(to: CGPoint(x: cx, y: cy - r)); ctx.addLine(to: CGPoint(x: cx, y: cy + r))
        for i in 1...4 { let off = CGFloat(i)*(r/5.5), tw: CGFloat = i == 2 ? 8 : 5; ctx.move(to: CGPoint(x: cx-off, y: cy-tw)); ctx.addLine(to: CGPoint(x: cx-off, y: cy+tw)); ctx.move(to: CGPoint(x: cx+off, y: cy-tw)); ctx.addLine(to: CGPoint(x: cx+off, y: cy+tw)); ctx.move(to: CGPoint(x: cx-tw, y: cy+off)); ctx.addLine(to: CGPoint(x: cx+tw, y: cy+off)) }
        ctx.strokePath(); ctx.setFillColor(UIColor(rgb: 0xff3b30).cgColor); ctx.fillEllipse(in: CGRect(x: cx-2.5, y: cy-2.5, width: 5, height: 5))
    }
}

final class RadarView: UIView {
    var playerX: Float = 0; var playerZ: Float = 27; var playerYaw: Float = 0
    var colliders: [ColliderAABB] = []; var blips: [(Float, Float, Bool, Bool)] = []
    override init(frame: CGRect) {
        super.init(frame: frame); backgroundColor = UIColor(rgb: 0x0f172a, alpha: 0.82)
        layer.cornerRadius = 10; layer.borderWidth = 1.5; layer.borderColor = UIColor(rgb: 0x94a3b8, alpha: 0.4).cgColor
        clipsToBounds = true; isUserInteractionEnabled = false
    }
    required init?(coder: NSCoder) { fatalError() }
    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let s = min(rect.width, rect.height), cx = rect.midX, cy = rect.midY, sc = s / 74
        ctx.saveGState(); ctx.translateBy(x: cx, y: cy); ctx.rotate(by: CGFloat(playerYaw))
        ctx.setFillColor(UIColor(rgb: 0xcbd5e1, alpha: 0.45).cgColor)
        for c in colliders where c.radar { ctx.fill(CGRect(x: CGFloat(c.minX-playerX)*sc, y: CGFloat(c.minZ-playerZ)*sc, width: CGFloat(c.maxX-c.minX)*sc, height: CGFloat(c.maxZ-c.minZ)*sc)) }
        for (ex, ez, act, fir) in blips where act { let r: CGFloat = fir ? 4.2 : 3; ctx.setFillColor((fir ? UIColor(rgb: 0xff3b30) : UIColor(rgb: 0xf97316)).cgColor); ctx.fillEllipse(in: CGRect(x: CGFloat(ex-playerX)*sc-r, y: CGFloat(ez-playerZ)*sc-r, width: r*2, height: r*2)) }
        ctx.restoreGState()
        ctx.setFillColor(UIColor(rgb: 0x38bdf8, alpha: 0.16).cgColor); ctx.move(to: CGPoint(x: cx, y: cy))
        ctx.addArc(center: CGPoint(x: cx, y: cy), radius: s*0.45, startAngle: -CGFloat.pi*0.72, endAngle: -CGFloat.pi*0.28, clockwise: false); ctx.closePath(); ctx.fillPath()
        ctx.setFillColor(UIColor(rgb: 0x38bdf8).cgColor); ctx.fillEllipse(in: CGRect(x: cx-3.5, y: cy-3.5, width: 7, height: 7))
        ctx.setStrokeColor(UIColor.white.cgColor); ctx.setLineWidth(1.2); ctx.strokeEllipse(in: CGRect(x: cx-3.5, y: cy-3.5, width: 7, height: 7))
    }
}

final class JoystickView: UIView {
    private let knob = UIView(); var vector: CGPoint = .zero; var onChange: ((CGPoint) -> Void)?
    override init(frame: CGRect) {
        super.init(frame: frame); backgroundColor = UIColor(white: 1, alpha: 0.08); layer.cornerRadius = 56
        layer.borderWidth = 1.8; layer.borderColor = UIColor(white: 1, alpha: 0.24).cgColor
        knob.frame = CGRect(x: 34, y: 34, width: 44, height: 44); knob.layer.cornerRadius = 22
        knob.backgroundColor = UIColor(white: 1, alpha: 0.34); knob.layer.borderWidth = 1.5; knob.layer.borderColor = UIColor(white: 1, alpha: 0.6).cgColor
        addSubview(knob)
    }
    required init?(coder: NSCoder) { fatalError() }
    func updateWithTouchPoint(_ p: CGPoint) {
        let c = CGPoint(x: bounds.midX, y: bounds.midY), dx = p.x - c.x, dy = p.y - c.y, maxR: CGFloat = 38, d = hypot(dx, dy)
        let k = d > maxR ? maxR / d : 1; knob.center = CGPoint(x: c.x + dx*k, y: c.y + dy*k); vector = CGPoint(x: dx*k/maxR, y: dy*k/maxR); onChange?(vector)
    }
    func reset() { knob.center = CGPoint(x: bounds.midX, y: bounds.midY); vector = .zero; onChange?(.zero) }
}

// MARK: - Main GameViewController

final class GameViewController: UIViewController {
    private var scnView: SCNView!; private var scene: SCNScene!
    private var mapRoot = SCNNode(), fxRoot = SCNNode(), enemyRoot = SCNNode(), cameraPivot = SCNNode(), cameraNode = SCNNode()
    private var vmRoot = SCNNode(), vmSwayNode = SCNNode(), vmModels: [WeaponId: SCNNode] = [:], vmMuzzles: [WeaponId: SCNNode] = [:]
    private var vmKeyLight = SCNLight(), vmKeyNode = SCNNode(), sunLight = SCNLight(), sunNode = SCNNode(), ambientLight = SCNLight(), ambientNode = SCNNode()
    private var skyTexCache: [TimeOfDay: UIImage] = [:]; private var tex: ProceduralTextures!; private let audio = ProceduralAudio()

    private var colliders: [ColliderAABB] = [], ramps: [RampSurface] = []
    private let playerSpawn = SCNVector3(0, 0, 27)
    private let enemySpawns = [SCNVector3(0, 0, -25), SCNVector3(-22, 0, -26), SCNVector3(24, 1.35, -23), SCNVector3(-27, 0, -6), SCNVector3(26, 0, 8), SCNVector3(-12, 0, -14), SCNVector3(11, 0, -17), SCNVector3(28, 0, 28)]
    private let patrolWPs = [SCNVector3(0, 0, -18), SCNVector3(-8, 0, -8), SCNVector3(8, 0, -8), SCNVector3(0, 0, 5), SCNVector3(-20, 0, -10), SCNVector3(-25, 0, -22), SCNVector3(21, 0, 3), SCNVector3(22, 1.35, -16), SCNVector3(12, 0, 15), SCNVector3(-12, 0, 16)]

    private var hudConfig = HudConfig.load(); private var phase: GamePhase = .menu; private var mode: GameMode = .rounds
    private var playerPos = SCNVector3(0, 0, 27), playerVelY: Float = 0, playerYaw: Float = 0, playerPitch: Float = 0, recoilPitch: Float = 0, recoilYaw: Float = 0
    private var isGrounded = true, isCrouching = false, eyeHeight: Float = 1.62, bobPhase: Float = 0, stepAccum: Float = 0, camRoll: Float = 0
    private var hp: Float = 100, armor: Float = 100, cash = 4200, weaponId: WeaponId = .ak47
    private var ammoMap: [WeaponId: Int] = [:], reserveMap: [WeaponId: Int] = [:]
    private var isReloading = false, reloadTimer: Float = 0, fireCooldown: Float = 0, zoomStage = 0
    private var vmKick: Float = 0, vmKickPitch: Float = 0, vmEquip: Float = 1, vmSlash: Float = 0
    private var kills = 0, deaths = 0, headshots = 0, roundNum = 1, ctScore = 0, tScore = 0
    private let maxRounds = 5, targetKills = 15
    private var timerSec: Float = 105, roundEndTimer: Float = 0, roundResultText = ""
    private var bestScore = UserDefaults.standard.integer(forKey: "sandstrike_best_score")
    private var hitAlpha: Float = 0, hitHS = false, dmgFlash: Float = 0, dmgAngle: Float = 0, hsBanner: Float = 0, muzzleTimer: Float = 0, spreadVis: Float = 0
    private var killFeed: [KillFeedEntry] = [], nextFeedId = 1
    private var enemies: [EnemyEntity] = [], tracers: [TracerFX] = [], particles: [ParticleFX] = []

    private var displayLink: CADisplayLink?; private var lastTime: CFTimeInterval = 0, lastHudTick: CFTimeInterval = 0
    private var moveVec: CGPoint = .zero, fireHeld = false
    private var joyTouch: UITouch?, lookTouch: UITouch?, lastLook: CGPoint = .zero
    private var hudEditing = false, selHud: HudElementId = .fire, dragHud: HudElementId?, editorTab = 0, prevPhase: GamePhase = .menu

    // HUD & Overlays
    private var hudContainer = UIView(), crosshairView = CrosshairView(), damageArcView = DamageArcView(), scopeView = ScopeOverlayView()
    private var joystickView = JoystickView(frame: CGRect(x: 0, y: 0, width: 112, height: 112))
    private var radarWrap = UIView(), radarView = RadarView(), zoneLbl = UILabel(), cashLbl = UILabel()
    private var scoreboardWrap = UIView(), ctScoreLbl = UILabel(), tScoreLbl = UILabel(), timerLbl = UILabel(), roundLbl = UILabel()
    private var vitalsWrap = UIView(), hpLbl = UILabel(), armorLbl = UILabel()
    private var weaponsWrap = UIView(), ammoLbl = UILabel(), reserveLbl = UILabel(), reloadBg = UIView(), reloadFill = UIView(), weaponBtns: [WeaponId: UIButton] = [:]
    private var fireBtn = UIButton(type: .custom), scopeBtn = UIButton(type: .system), reloadBtn = UIButton(type: .system), jumpBtn = UIButton(type: .system), crouchBtn = UIButton(type: .system)
    private var topRightBar = UIStackView(), muteBtn = UIButton(type: .system), killFeedStack = UIStackView(), hsBannerLbl = UILabel()
    private var menuOverlay = UIView(), modeBtns: [GameMode: UIButton] = [:], menuBestLbl = UILabel()
    private var pauseOverlay = UIView(), roundEndOverlay = UIView(), roundEndLbl = UILabel()
    private var endOverlay = UIView(), endTitleLbl = UILabel(), endSubLbl = UILabel(), endKillsLbl = UILabel(), endHsLbl = UILabel(), endScoreLbl = UILabel()
    private var editorOverlay = UIView(), editorPanel = UIView(), editorTabBtns: [UIButton] = []
    private var edLayoutP = UIView(), edChP = UIView(), edGfxP = UIView()
    private var edSelLbl = UILabel(), edVisBtn = UIButton(type: .system), edScaleLbl = UILabel(), edScaleS = UISlider(), edOpLbl = UILabel(), edOpS = UISlider()
    private var edColorBtns: [UIButton] = [], edDotBtn = UIButton(type: .system), edAutoBtn = UIButton(type: .system)
    private var edChSzLbl = UILabel(), edChSzS = UISlider(), edChGapLbl = UILabel(), edChGapS = UISlider(), edChThLbl = UILabel(), edChThS = UISlider(), edSensLbl = UILabel(), edSensS = UISlider()
    private var edPresetBtns: [UIButton] = [], edFxBtn = UIButton(type: .system), edShadowBtns: [UIButton] = [], edTodBtns: [UIButton] = []
    private var edResLbl = UILabel(), edResS = UISlider(), edFovLbl = UILabel(), edFovS = UISlider(), edExpLbl = UILabel(), edExpS = UISlider(), edFogLbl = UILabel(), edFogS = UISlider(), edEnvLbl = UILabel(), edEnvS = UISlider()
    private var hudMap: [HudElementId: UIView] = [:]

    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }

    override func viewDidLoad() {
        super.viewDidLoad(); view.backgroundColor = .black; view.isMultipleTouchEnabled = true
        tex = ProceduralTextures.generate(); resetAmmo()
        setupScene(); setupLighting(); buildMap(); buildWeapons()
        applyGraphics(hudConfig.graphics); buildUI(); buildEditorPanel(); applyHudLayout()
        spawnEnemies(5); setPhase(.menu)
        displayLink = CADisplayLink(target: self, selector: #selector(onFrame(_:)))
        displayLink?.preferredFramesPerSecond = 60
        displayLink?.add(to: .main, forMode: .common)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        scnView.frame = view.bounds; damageArcView.frame = view.bounds; scopeView.frame = view.bounds; crosshairView.frame = view.bounds; hudContainer.frame = view.bounds
        applyHudLayout()
    }
    deinit { displayLink?.invalidate() }

    private func setupScene() {
        scnView = SCNView(frame: view.bounds); scnView.antialiasingMode = .multisampling4X; scnView.preferredFramesPerSecond = 60
        scnView.isUserInteractionEnabled = false; view.addSubview(scnView)
        scene = SCNScene(); scnView.scene = scene
        scene.rootNode.addChildNode(mapRoot); scene.rootNode.addChildNode(enemyRoot); scene.rootNode.addChildNode(fxRoot)
        cameraPivot.position = SCNVector3(playerPos.x, playerPos.y + eyeHeight, playerPos.z)
        let cam = SCNCamera(); cam.zNear = 0.05; cam.zFar = 280; cam.fieldOfView = hudConfig.graphics.fov; cam.wantsHDR = true; cam.minimumExposure = -1; cam.maximumExposure = 1
        cameraNode.camera = cam; cameraPivot.addChildNode(cameraNode); scene.rootNode.addChildNode(cameraPivot); scnView.pointOfView = cameraNode
        vmRoot.scale = SCNVector3(0.38, 0.38, 0.38); vmRoot.addChildNode(vmSwayNode); cameraNode.addChildNode(vmRoot)
    }

    private func setupLighting() {
        sunLight.type = .directional; sunLight.castsShadow = true; sunLight.shadowColor = UIColor(rgb: 0x2c3448, alpha: 0.62)
        sunLight.shadowMode = .forward; sunLight.shadowSampleCount = 4; sunLight.shadowRadius = 2.8; sunLight.shadowBias = 0.004
        sunLight.orthographicScale = 44; sunLight.zNear = 1; sunLight.zFar = 140; sunLight.automaticallyAdjustsShadowProjection = false
        sunNode.light = sunLight; scene.rootNode.addChildNode(sunNode)
        ambientLight.type = .ambient; ambientNode.light = ambientLight; scene.rootNode.addChildNode(ambientNode)
        vmKeyLight.type = .omni; vmKeyLight.color = UIColor(rgb: 0xfff3d8); vmKeyLight.intensity = 520; vmKeyLight.attenuationEndDistance = 12
        vmKeyNode.light = vmKeyLight; vmKeyNode.position = SCNVector3(1.5, 2.0, 0.5); cameraNode.addChildNode(vmKeyNode)
    }

    private func applyGraphics(_ g: GraphicsConfig) {
        scnView.contentScaleFactor = UIScreen.main.scale * clampCG(g.resolutionScale, 0.5, 1.35)
        if zoomStage == 0 { cameraNode.camera?.fieldOfView = clampCG(g.fov, 65, 100) }
        cameraNode.camera?.exposureOffset = (g.exposure - 1.0) * 1.4
        if skyTexCache[g.timeOfDay] == nil { skyTexCache[g.timeOfDay] = ProceduralTextures.sky(for: g.timeOfDay) }
        let sky = skyTexCache[g.timeOfDay]!
        scene.background.contents = sky; scene.lightingEnvironment.contents = sky; scene.lightingEnvironment.intensity = clampCG(g.envIntensity, 0.4, 1.6)
        switch g.timeOfDay {
        case .midday: sunLight.color = UIColor(rgb: 0xfff7e8); sunLight.intensity = 2350; sunNode.position = SCNVector3(18, 62, 14); ambientLight.color = UIColor(rgb: 0xdbe8f7); ambientLight.intensity = 480; scene.fogColor = UIColor(rgb: 0xdfd3be)
        case .afternoon: sunLight.color = UIColor(rgb: 0xffebd0); sunLight.intensity = 2250; sunNode.position = SCNVector3(38, 44, 24); ambientLight.color = UIColor(rgb: 0xcbdcf0); ambientLight.intensity = 410; scene.fogColor = UIColor(rgb: 0xe3cca6)
        case .golden: sunLight.color = UIColor(rgb: 0xffc078); sunLight.intensity = 2100; sunNode.position = SCNVector3(48, 21, 18); ambientLight.color = UIColor(rgb: 0xb9b0cf); ambientLight.intensity = 350; scene.fogColor = UIColor(rgb: 0xe4ad7c)
        }
        sunNode.look(at: SCNVector3(0, 0, 0))
        if g.shadows == .off { sunLight.castsShadow = false } else { sunLight.castsShadow = true; let s = g.shadows.mapSize; sunLight.shadowMapSize = CGSize(width: s, height: s) }
        let fm = Float(min(1.5, max(0, g.fogDensity)) / 1.5)
        scene.fogStartDistance = g.fogDensity < 0.05 ? 400 : CGFloat(lerpF(80, 28, fm))
        scene.fogEndDistance = g.fogDensity < 0.05 ? 800 : CGFloat(lerpF(260, 105, fm))
        scene.fogDensityExponent = 1.35
    }

    // MARK: - Dust II Map

    private func buildArch(_ w: CGFloat, _ h: CGFloat, _ d: CGFloat, _ aw: CGFloat, _ ay: CGFloat, _ m: SCNMaterial, _ tm: SCNMaterial) -> SCNNode {
        let g = SCNNode(), hw = w/2, ahw = aw/2, p = UIBezierPath()
        p.move(to: CGPoint(x: -hw, y: 0)); p.addLine(to: CGPoint(x: -ahw, y: 0)); p.addLine(to: CGPoint(x: -ahw, y: ay))
        p.addArc(withCenter: CGPoint(x: 0, y: ay), radius: ahw, startAngle: CGFloat.pi, endAngle: 0, clockwise: false)
        p.addLine(to: CGPoint(x: ahw, y: 0)); p.addLine(to: CGPoint(x: hw, y: 0)); p.addLine(to: CGPoint(x: hw, y: h)); p.addLine(to: CGPoint(x: -hw, y: h)); p.close(); p.flatness = 0.05
        let sh = SCNShape(path: p, extrusionDepth: d); sh.materials = [m]; let n = SCNNode(geometry: sh); n.castsShadow = true; g.addChildNode(n)
        for i in 0..<10 {
            let a = Float.pi * (Float(i) + 0.5) / 10
            let st = boxN(ahw * 0.34, 0.28, d + 0.22, tm, ch: 0.04)
            st.position = SCNVector3(cosf(a)*Float(ahw+0.12), Float(ay)+sinf(a)*Float(ahw+0.12), 0); st.eulerAngles = SCNVector3(0, 0, a - Float.pi/2); g.addChildNode(st)
        }
        return g
    }

    private func buildAwning(_ w: Float, _ d: Float, _ m: SCNMaterial) -> SCNNode {
        let sx = 10, sz = 6; var vs: [SCNVector3] = [], idx: [Int32] = []
        for iz in 0...sz { let v = Float(iz)/Float(sz)-0.5; for ix in 0...sx { let u = Float(ix)/Float(sx)-0.5; vs.append(SCNVector3(u*w, -0.35*cosf(u*Float.pi)*cosf(v*Float.pi), v*d)) } }
        for iz in 0..<sz { for ix in 0..<sx { let a = Int32(iz*(sx+1)+ix), c = a+Int32(sx+1); idx.append(contentsOf: [a, c, a+1, a+1, c, c+1]) } }
        let geo = SCNGeometry(sources: [SCNGeometrySource(vertices: vs)], elements: [SCNGeometryElement(indices: idx, primitiveType: .triangles)])
        m.isDoubleSided = true; geo.materials = [m]; let n = SCNNode(geometry: geo); n.castsShadow = true; return n
    }

    private func buildSandbags() -> SCNNode {
        let g = SCNNode(), m = makeMat(UIColor(rgb: 0xb99d73), rough: 0.95, metal: 0)
        for r in 0..<3 {
            let cnt = r == 2 ? 3 : 4, sx = -Float(cnt - 1) * 0.42
            for i in 0..<cnt {
                let b = capN(0.18, 0.78, m); b.eulerAngles = SCNVector3(0, Float.random(in: -0.1...0.1), Float.pi/2); b.scale = SCNVector3(1, 1, 1.25)
                b.position = SCNVector3(sx + Float(i)*0.84, 0.18 + Float(r)*0.28, r%2==0 ? 0.05 : -0.05); g.addChildNode(b)
            }
        }
        return g
    }

    private func buildBarrel(_ hex: Int) -> SCNNode {
        let g = SCNNode(), m = makeMat(UIColor(rgb: hex), rough: 0.48, metal: 0.42), rm = makeMat(UIColor(rgb: 0x222629), rough: 0.45, metal: 0.6)
        let b = cylN(0.42, 1.22, m, segs: 16); b.position = SCNVector3(0, 0.61, 0); g.addChildNode(b)
        for y in [0.12, 0.42, 0.80, 1.12] as [Float] { let r = torN(0.42, 0.028, rm, segs: 16); r.position = SCNVector3(0, y, 0); g.addChildNode(r) }
        return g
    }

    private func buildPalm() -> SCNNode {
        let g = SCNNode(), tm = makeMat(UIColor(rgb: 0x7b5b3e), rough: 0.92, metal: 0), fm = makeMat(UIColor(rgb: 0x4d7337), rough: 0.85, metal: 0); fm.isDoubleSided = true
        var px: Float = 0, py: Float = 0
        for i in 0..<8 { let r = CGFloat(lerpF(0.32, 0.16, Float(i)/7)); let s = coneN(r*0.92, r, 0.85, tm); px += Float(i)*0.025; s.position = SCNVector3(px, py+0.4, 0); s.eulerAngles = SCNVector3(0, 0, -0.05 - Float(i)*0.015); g.addChildNode(s); py += 0.72 }
        let cr = SCNNode(); cr.position = SCNVector3(px+0.1, py, 0)
        for i in 0..<9 { let f = SCNNode(); f.eulerAngles = SCNVector3(0, Float(i)*(2*Float.pi/9), 0); let lf = boxN(0.68, 0.05, 2.8, fm); lf.position = SCNVector3(0, -0.15, 1.35); lf.eulerAngles = SCNVector3(0.28 + Float(i%2)*0.16, 0, 0); f.addChildNode(lf); cr.addChildNode(f) }
        g.addChildNode(cr); return g
    }

    private func buildMap() {
        let gM = makePBR(tex.sandD, norm: tex.sandN, rough: tex.sandR, metal: 0.02, rx: 10, ry: 10)
        let wM = makePBR(tex.wallD, norm: tex.wallN, rough: tex.wallR, metal: 0.02, rx: 3, ry: 1.5)
        let tM = makePBR(tex.wallD, norm: tex.wallN, rVal: 0.82, metal: 0.04, rx: 2, ry: 1); tM.multiply.contents = UIColor(rgb: 0xd0a97c)
        let cM = makePBR(tex.crateD, norm: tex.crateN, rough: tex.crateR, metal: 0.04)
        let dM = makePBR(tex.doorD, rough: tex.doorR, metal: 0.42)
        let dnM = makeMat(UIColor(rgb: 0xc9a36f), rough: 0.96, metal: 0), dmM = makeMat(UIColor(rgb: 0xdfcaa3), rough: 0.85, metal: 0.02)
        let awB = makeMat(UIColor(rgb: 0x3b6380), rough: 0.92, metal: 0.02), awR = makeMat(UIColor(rgb: 0x9b4534), rough: 0.92, metal: 0.02)
        let aoBM = makeBasic(.white, dbl: true); aoBM.diffuse.contents = tex.aoBox; aoBM.transparency = 0.72; aoBM.writesToDepthBuffer = false
        let aoRM = makeBasic(.white, dbl: true); aoRM.diffuse.contents = tex.aoRad; aoRM.transparency = 0.78; aoRM.writesToDepthBuffer = false
        func aoBox(_ x: Float, _ y: Float, _ z: Float, _ w: Float, _ d: Float, _ pad: Float = 1.05) { let n = plnN(CGFloat(w+pad), CGFloat(d+pad), aoBM); n.eulerAngles = SCNVector3(-Float.pi/2, 0, 0); n.position = SCNVector3(x, y+0.015, z); mapRoot.addChildNode(n) }
        func aoRad(_ x: Float, _ y: Float, _ z: Float, _ r: Float) { let n = plnN(CGFloat(r*2), CGFloat(r*2), aoRM); n.eulerAngles = SCNVector3(-Float.pi/2, 0, 0); n.position = SCNVector3(x, y+0.018, z); mapRoot.addChildNode(n) }
        func addBox(_ x: Float, _ y: Float, _ z: Float, _ w: Float, _ h: Float, _ d: Float, _ m: SCNMaterial, rad: Bool = true, crate: Bool = false) -> SCNNode {
            let n = boxN(CGFloat(w), CGFloat(h), CGFloat(d), m); n.position = SCNVector3(x, y+h/2, z); n.castsShadow = true; mapRoot.addChildNode(n)
            if y == 0 || crate { aoBox(x, y, z, w, d, crate ? 0.85 : 1.55) }
            colliders.append(ColliderAABB(minX: x-w/2, maxX: x+w/2, minY: y, maxY: y+h, minZ: z-d/2, maxZ: z+d/2, radar: rad, isCrate: crate)); return n
        }
        func addCrate(_ x: Float, _ y: Float, _ z: Float, _ w: Float, _ h: Float, _ d: Float) {
            let m = addBox(x, y, z, w, h, d, cM, rad: false, crate: true); let cap = boxN(CGFloat(w+0.06), 0.1, CGFloat(d+0.06), tM); cap.position = SCNVector3(0, h/2-0.05, 0); m.addChildNode(cap)
        }
        let outer = plnN(280, 280, dnM); outer.eulerAngles = SCNVector3(-Float.pi/2, 0, 0); outer.position = SCNVector3(0, -0.05, 0); mapRoot.addChildNode(outer)
        let fl = plnN(76, 76, gM); fl.eulerAngles = SCNVector3(-Float.pi/2, 0, 0); mapRoot.addChildNode(fl)
        for (px, pz, pw, pd) in [(0,-36,74,2.2),(0,36,74,2.2),(-36,0,2.2,74),(36,0,2.2,74)] as [(Float,Float,Float,Float)] {
            _ = addBox(px, 0, pz, pw, 6.2, pd, wM); let cap = boxN(CGFloat(pw+0.35), 0.45, CGFloat(pd+0.35), tM); cap.position = SCNVector3(px, 6.42, pz); mapRoot.addChildNode(cap)
        }
        for (mx, mz, mr, mh) in [(-68,-64,34,16),(0,-82,46,20),(72,-62,38,18),(-80,10,36,15),(82,8,40,16),(-64,70,38,17),(16,84,44,19),(70,68,36,15)] as [(Float,Float,Float,Float)] {
            let d = sphN(CGFloat(mr), dnM, segs: 14); d.scale = SCNVector3(1.3, mh/mr, 0.95); d.position = SCNVector3(mx, -0.5, mz); mapRoot.addChildNode(d)
        }
        for (bx, bz, bw, bh, bd, dm) in [(-46,-24,12,10.5,14,true),(-48,18,14,9.5,16,false),(47,-22,13,11.5,15,true),(46,20,12,9.2,14,false),(-20,-47,15,10,12,true),(22,-46,14,11,12,true)] as [(Float,Float,Float,Float,Float,Bool)] {
            let b = boxN(CGFloat(bw), CGFloat(bh), CGFloat(bd), wM); b.position = SCNVector3(bx, bh/2, bz); mapRoot.addChildNode(b)
            if dm { let s = sphN(CGFloat(min(bw,bd)*0.36), dmM, segs: 14); s.position = SCNVector3(bx, bh, bz); mapRoot.addChildNode(s) }
        }
        // Mid Arch & Double Doors
        let ma = buildArch(14, 6.2, 2.0, 9.2, 3.0, wM, tM); ma.position = SCNVector3(0, 0, -2); mapRoot.addChildNode(ma)
        _ = addBox(-11.5, 0, -2, 11, 5.4, 1.8, wM); _ = addBox(11.5, 0, -2, 11, 5.4, 1.8, wM)
        addBox(-3.6, 0, -1.6, 3.5, 3.9, 0.45, dM).eulerAngles = SCNVector3(0, 0.2, 0)
        addBox(3.4, 0, -2.3, 3.5, 3.9, 0.45, dM).eulerAngles = SCNVector3(0, -0.22, 0)
        addCrate(-5.2, 0, 8.5, 2.4, 1.65, 2.4); addCrate(4.8, 0, 12, 2.1, 1.5, 2.1); addCrate(0, 0, -12.5, 2.3, 1.6, 2.3)
        let mb = buildSandbags(); mb.position = SCNVector3(-2.2, 0, 14.5); mb.eulerAngles = SCNVector3(0, 0.25, 0); mapRoot.addChildNode(mb)
        aoBox(-2.2, 0, 14.5, 3.2, 1.3, 0.7); colliders.append(ColliderAABB(minX: -3.7, maxX: -0.7, minY: 0, maxY: 0.9, minZ: 14, maxZ: 15, radar: false, isCrate: true))
        // Bombsite A
        _ = addBox(22.5, 0, -16.5, 16, 1.35, 16, tM, rad: false)
        ramps.append(RampSurface(minX: 16.5, maxX: 22.5, minZ: -8.5, maxZ: -3.5, startY: 0, endY: 1.35))
        let rA = boxN(6, 1.35, 5.2, tM); rA.position = SCNVector3(19.5, 0.2, -6); rA.eulerAngles = SCNVector3(atan2f(1.35, 5), 0, 0); mapRoot.addChildNode(rA)
        let mA = makeBasic(.white, dbl: true); mA.diffuse.contents = tex.siteA
        let dA = plnN(5.6, 5.6, mA); dA.eulerAngles = SCNVector3(-Float.pi/2, 0, 0); dA.position = SCNVector3(22.5, 1.37, -16.5); mapRoot.addChildNode(dA)
        addCrate(26, 1.35, -18, 2.2, 2.0, 2.2); addCrate(26, 3.35, -18, 2.0, 1.85, 2.0); addCrate(23.5, 1.35, -19.2, 2.2, 1.9, 2.2); addCrate(18.5, 1.35, -14.5, 2.1, 1.5, 2.1)
        let sbA = buildSandbags(); sbA.position = SCNVector3(16.5, 1.35, -18); sbA.eulerAngles = SCNVector3(0, Float.pi/2, 0); mapRoot.addChildNode(sbA)
        _ = addBox(17.5, 0, 12, 2.0, 5.2, 16, wM); _ = addBox(25, 0, 21, 9, 4.8, 2.0, wM)
        // Bombsite B & Tunnel
        let mB = makeBasic(.white, dbl: true); mB.diffuse.contents = tex.siteB
        let dB = plnN(5.6, 5.6, mB); dB.eulerAngles = SCNVector3(-Float.pi/2, 0, 0); dB.position = SCNVector3(-22, 0.03, -17); mapRoot.addChildNode(dB)
        addCrate(-24, 0, -18, 2.4, 2.1, 2.4); addCrate(-24, 2.1, -18, 2.0, 1.9, 2.0); addCrate(-19.5, 0, -13.5, 2.2, 1.75, 2.2); addCrate(-28.5, 0, -10.5, 2.2, 2.1, 2.2)
        let pil = cylN(1.35, 5.4, wM, segs: 18); pil.position = SCNVector3(-15.5, 2.7, -24.5); pil.castsShadow = true; mapRoot.addChildNode(pil); aoRad(-15.5, 0, -24.5, 2.25)
        colliders.append(ColliderAABB(minX: -16.9, maxX: -14.1, minY: 0, maxY: 5.4, minZ: -25.9, maxZ: -23.1, radar: true, isCrate: false))
        let ba = buildArch(12, 5.8, 2.0, 6.2, 2.6, wM, tM); ba.position = SCNVector3(-26.5, 0, 4.5); mapRoot.addChildNode(ba)
        _ = addBox(-17.5, 0, 13, 2.0, 5.2, 17, wM); _ = addBox(-26, 0, 4.5, 8.5, 4.8, 2.0, wM)
        let bR = boxN(17.5, 1.2, 14, wM); bR.position = SCNVector3(-26.5, 5.0, 14.5); bR.castsShadow = true; mapRoot.addChildNode(bR)
        let shM = makeBasic(UIColor(rgb: 0x161210, alpha: 0.36), dbl: true); shM.writesToDepthBuffer = false
        let bS = plnN(17, 14, shM); bS.eulerAngles = SCNVector3(-Float.pi/2, 0, 0); bS.position = SCNVector3(-26.5, 0.012, 14.5); mapRoot.addChildNode(bS)
        // CT Arch, Awnings, Barrels, Palms
        let ca = buildArch(16, 5.2, 2.0, 10.5, 2.5, wM, tM); ca.position = SCNVector3(0, 0, 22.8); mapRoot.addChildNode(ca)
        _ = addBox(-8, 0, 25, 2.2, 4.6, 6.5, wM); _ = addBox(8, 0, 25, 2.2, 4.6, 6.5, wM)
        let a1 = buildAwning(9.5, 4.8, awB); a1.position = SCNVector3(-6, 4.8, 17.5); a1.eulerAngles = SCNVector3(0, 0, 0.08); mapRoot.addChildNode(a1)
        let a2 = buildAwning(8.5, 5.0, awR); a2.position = SCNVector3(22, 4.9, 6); a2.eulerAngles = SCNVector3(0, 0, -0.06); mapRoot.addChildNode(a2)
        let a3 = buildAwning(7.5, 4.2, awB); a3.position = SCNVector3(-23, 4.6, -6); mapRoot.addChildNode(a3)
        for (bx, bz, col) in [(-11,20.5,0x3b6682),(-10,19.6,0x9b4534),(13.5,1.2,0x9b4534),(29,-11,0x3b6682),(-31,-22,0x9b4534),(6.5,-24,0x3b6682)] as [(Float,Float,Int)] {
            let b = buildBarrel(col); b.position = SCNVector3(bx, 0, bz); mapRoot.addChildNode(b); aoRad(bx, 0, bz, 0.85)
            colliders.append(ColliderAABB(minX: bx-0.52, maxX: bx+0.52, minY: 0, maxY: 1.25, minZ: bz-0.52, maxZ: bz+0.52, radar: false, isCrate: true))
        }
        for (px, pz, rot) in [(-32,31,0.2),(32,30,1.6),(32,-31,2.4),(-32,-30,0.9),(12,-30,3.8)] as [(Float,Float,Float)] {
            let p = buildPalm(); p.position = SCNVector3(px, 0, pz); p.eulerAngles = SCNVector3(0, rot, 0); mapRoot.addChildNode(p); aoRad(px, 0, pz, 1.15)
        }
    }

    // MARK: - Weapons & Enemies

    private func buildWeaponModel(_ id: WeaponId) -> (SCNNode, SCNNode) {
        let r = SCNNode()
        let gm = makeMat(UIColor(rgb: 0x262a2f), rough: 0.36, metal: 0.85), ds = makeMat(UIColor(rgb: 0x181b1f), rough: 0.42, metal: 0.78)
        let ch = makeMat(UIColor(rgb: 0xcbd5e1), rough: 0.18, metal: 0.94), aw = makeMat(UIColor(rgb: 0x455840), rough: 0.62, metal: 0.12)
        let gd = makeMat(UIColor(rgb: 0xd4a448), rough: 0.22, metal: 0.92), wd = makePBR(tex.walnut, rVal: 0.56, metal: 0.04)
        let sk = makeMat(UIColor(rgb: 0xc4926c), rough: 0.78, metal: 0), sl = makeMat(UIColor(rgb: 0x3b4856), rough: 0.88, metal: 0.02), gl = makeMat(UIColor(rgb: 0x222528), rough: 0.82, metal: 0.06)
        // Sculpted tactical arms
        let lSl = cylN(0.036, 0.24, sl); lSl.position = SCNVector3(-0.14, -0.10, -0.04); lSl.eulerAngles = SCNVector3(0.95, 0, -0.58); r.addChildNode(lSl)
        let lAm = cylN(0.028, 0.16, sk); lAm.position = SCNVector3(-0.075, -0.055, -0.155); lAm.eulerAngles = SCNVector3(1.18, 0, -0.55); r.addChildNode(lAm)
        let lHn = boxN(0.056, 0.046, 0.072, gl, ch: 0.01); lHn.position = SCNVector3(-0.012, -0.032, -0.22); r.addChildNode(lHn)
        let rSl = cylN(0.036, 0.22, sl); rSl.position = SCNVector3(0.115, -0.115, 0.12); rSl.eulerAngles = SCNVector3(1.08, 0, 0.35); r.addChildNode(rSl)
        let rHn = boxN(0.054, 0.050, 0.068, gl, ch: 0.01); rHn.position = SCNVector3(0, -0.062, 0.025); r.addChildNode(rHn)
        let fm = makeBasic(.white, dbl: true); fm.diffuse.contents = tex.muzzleFlash; fm.writesToDepthBuffer = false
        let muz = plnN(0.26, 0.26, fm); muz.isHidden = true

        switch id {
        case .ak47:
            r.addChildNode(boxN(0.056, 0.072, 0.28, gm, ch: 0.006))
            let cv = boxN(0.052, 0.024, 0.24, ds, ch: 0.008); cv.position = SCNVector3(0, 0.042, 0.01); r.addChildNode(cv)
            let hg = boxN(0.054, 0.056, 0.20, wd, ch: 0.008); hg.position = SCNVector3(0, -0.002, -0.22); r.addChildNode(hg)
            let st = boxN(0.048, 0.088, 0.24, wd, ch: 0.008); st.position = SCNVector3(0, -0.025, 0.25); st.eulerAngles = SCNVector3(0.14, 0, 0); r.addChildNode(st)
            let br = cylN(0.012, 0.34, ds); br.eulerAngles = SCNVector3(Float.pi/2, 0, 0); br.position = SCNVector3(0, 0.012, -0.44); r.addChildNode(br)
            let gt = cylN(0.011, 0.22, ds); gt.eulerAngles = SCNVector3(Float.pi/2, 0, 0); gt.position = SCNVector3(0, 0.036, -0.29); r.addChildNode(gt)
            let si = boxN(0.012, 0.045, 0.022, ds); si.position = SCNVector3(0, 0.034, -0.56); r.addChildNode(si)
            let m1 = boxN(0.03, 0.11, 0.068, ds, ch: 0.004); m1.position = SCNVector3(0, -0.075, -0.085); m1.eulerAngles = SCNVector3(-0.22, 0, 0); r.addChildNode(m1)
            let m2 = boxN(0.03, 0.10, 0.065, ds, ch: 0.004); m2.position = SCNVector3(0, -0.165, -0.12); m2.eulerAngles = SCNVector3(-0.46, 0, 0); r.addChildNode(m2)
            let gp = boxN(0.036, 0.11, 0.052, wd, ch: 0.006); gp.position = SCNVector3(0, -0.075, 0.08); gp.eulerAngles = SCNVector3(0.28, 0, 0); r.addChildNode(gp)
            muz.position = SCNVector3(0, 0.015, -0.64)
        case .m4a1s:
            r.addChildNode(boxN(0.052, 0.072, 0.26, ds, ch: 0.006))
            let rl = boxN(0.032, 0.016, 0.34, gm); rl.position = SCNVector3(0, 0.042, -0.06); r.addChildNode(rl)
            let gdN = cylN(0.026, 0.24, ds); gdN.eulerAngles = SCNVector3(Float.pi/2, 0, 0); gdN.position = SCNVector3(0, 0.008, -0.25); r.addChildNode(gdN)
            let sp = cylN(0.022, 0.26, gm); sp.eulerAngles = SCNVector3(Float.pi/2, 0, 0); sp.position = SCNVector3(0, 0.010, -0.50); r.addChildNode(sp)
            let st = boxN(0.042, 0.095, 0.22, ds, ch: 0.006); st.position = SCNVector3(0, -0.01, 0.24); r.addChildNode(st)
            let mg = boxN(0.028, 0.15, 0.058, gm, ch: 0.003); mg.position = SCNVector3(0, -0.09, -0.075); mg.eulerAngles = SCNVector3(-0.08, 0, 0); r.addChildNode(mg)
            let rs = boxN(0.026, 0.032, 0.042, gm); rs.position = SCNVector3(0, 0.06, 0.04); r.addChildNode(rs)
            muz.scale = SCNVector3(0.45, 0.45, 0.45); muz.position = SCNVector3(0, 0.01, -0.66)
        case .awp:
            let bd = boxN(0.058, 0.078, 0.44, aw, ch: 0.008); bd.position = SCNVector3(0, -0.005, -0.04); r.addChildNode(bd)
            let st = boxN(0.05, 0.11, 0.28, aw, ch: 0.008); st.position = SCNVector3(0, -0.025, 0.28); r.addChildNode(st)
            let br = cylN(0.015, 0.56, ds); br.eulerAngles = SCNVector3(Float.pi/2, 0, 0); br.position = SCNVector3(0, 0.018, -0.52); r.addChildNode(br)
            let bk = boxN(0.036, 0.032, 0.06, gm); bk.position = SCNVector3(0, 0.018, -0.80); r.addChildNode(bk)
            let sc = cylN(0.028, 0.30, ds, segs: 16); sc.eulerAngles = SCNVector3(Float.pi/2, 0, 0); sc.position = SCNVector3(0, 0.088, -0.06); r.addChildNode(sc)
            let ln = cylN(0.024, 0.01, makeMat(UIColor(rgb: 0x1d4ed8), rough: 0.08, metal: 0.65), segs: 16); ln.eulerAngles = SCNVector3(Float.pi/2, 0, 0); ln.position = SCNVector3(0, 0.088, 0.09); r.addChildNode(ln)
            let mg = boxN(0.036, 0.09, 0.082, ds); mg.position = SCNVector3(0, -0.068, -0.05); r.addChildNode(mg)
            muz.scale = SCNVector3(1.5, 1.5, 1.5); muz.position = SCNVector3(0, 0.018, -0.86)
        case .deagle:
            let sld = boxN(0.044, 0.052, 0.28, ch, ch: 0.005); sld.position = SCNVector3(0, 0.025, -0.10); r.addChildNode(sld)
            let fr = boxN(0.040, 0.032, 0.24, ds, ch: 0.004); fr.position = SCNVector3(0, -0.010, -0.08); r.addChildNode(fr)
            let gp = boxN(0.038, 0.12, 0.058, ds, ch: 0.006); gp.position = SCNVector3(0, -0.072, 0.015); gp.eulerAngles = SCNVector3(0.24, 0, 0); r.addChildNode(gp)
            muz.scale = SCNVector3(0.95, 0.95, 0.95); muz.position = SCNVector3(0, 0.025, -0.28)
        case .knife:
            let hd = cylN(0.019, 0.13, ds); hd.position = SCNVector3(0, -0.02, -0.06); hd.eulerAngles = SCNVector3(1.05, 0, -0.18); r.addChildNode(hd)
            let rg = torN(0.024, 0.006, gm); rg.position = SCNVector3(-0.02, -0.052, 0); rg.eulerAngles = SCNVector3(0, Float.pi/2, 0); r.addChildNode(rg)
            for i in 0..<5 { let t = Float(i)/4; let seg = boxN(0.008, CGFloat(lerpF(0.032, 0.008, t)), 0.048, gd, ch: 0.002); seg.position = SCNVector3(0.015, 0.015+sinf(t*1.4)*0.055, -0.125-t*0.125); seg.eulerAngles = SCNVector3(-0.35-t*0.72, 0, -0.22); r.addChildNode(seg) }
        }
        r.addChildNode(muz); return (r, muz)
    }

    private func buildWeapons() {
        for id in kWeaponOrder { let (m, mz) = buildWeaponModel(id); m.isHidden = id != weaponId; vmSwayNode.addChildNode(m); vmModels[id] = m; vmMuzzles[id] = mz }
        if let s = kWeapons[weaponId] { vmRoot.position = vMul(s.hipPos, 0.38) }
    }

    private func selectWeapon(_ id: WeaponId) {
        if id == weaponId && !isReloading { return }
        weaponId = id; isReloading = false; reloadTimer = 0; zoomStage = 0; vmEquip = 0
        scopeView.zoomStage = 0; scopeView.isHidden = true; cameraNode.camera?.fieldOfView = hudConfig.graphics.fov
        for (w, n) in vmModels { n.isHidden = w != id }; for (_, mz) in vmMuzzles { mz.isHidden = true }
        audio.playReload(); updateHud()
    }

    private func resetAmmo() { for id in kWeaponOrder { if let s = kWeapons[id] { ammoMap[id] = s.magSize; reserveMap[id] = s.reserveAmmo } } }

    private func buildEnemy(_ id: Int, _ arch: EnemyArchetype, _ sp: SCNVector3, _ name: String) -> EnemyEntity {
        let root = SCNNode(); root.position = sp; let bp = SCNNode(); root.addChildNode(bp)
        let sk = makeMat(UIColor(rgb: 0xc4926c), rough: 0.78, metal: 0), dk = makeMat(UIColor(rgb: 0x232629), rough: 0.85, metal: 0.05)
        let bt = makeMat(UIColor(rgb: 0x2b231d), rough: 0.88, metal: 0.04), gn = makeMat(UIColor(rgb: 0x23272c), rough: 0.4, metal: 0.82), wd = makePBR(tex.walnut, rVal: 0.6, metal: 0.02)
        let tc: UIColor = arch == .eliteCrew ? UIColor(rgb: 0x6b6f53) : (arch == .phoenix ? UIColor(rgb: 0x3b4852) : UIColor(rgb: 0x6f5a3e))
        let pc: UIColor = arch == .eliteCrew ? UIColor(rgb: 0x7a6a52) : (arch == .phoenix ? UIColor(rgb: 0x45494e) : UIColor(rgb: 0x5c5346))
        let tM = makeMat(tc, rough: 0.86, metal: 0.02), pM = makeMat(pc, rough: 0.88, metal: 0.02)
        let torso = boxN(0.44, 0.56, 0.25, tM, ch: 0.05); torso.position = SCNVector3(0, 1.15, 0); torso.castsShadow = true; bp.addChildNode(torso)
        let vest = boxN(0.40, 0.38, 0.28, dk, ch: 0.03); vest.position = SCNVector3(0, 1.18, 0); bp.addChildNode(vest)
        let hd = SCNNode(); hd.position = SCNVector3(0, 1.59, 0)
        let fM = makeMat(.white, rough: 0.72, metal: 0); fM.diffuse.contents = arch == .phoenix ? tex.faceMask : tex.facePlain
        let skN = boxN(0.24, 0.26, 0.24, fM, ch: 0.06); skN.castsShadow = true; hd.addChildNode(skN)
        if arch == .eliteCrew {
            let wr = capN(0.14, 0.28, makeMat(UIColor(rgb: 0xdccbb0), rough: 0.92, metal: 0)); wr.position = SCNVector3(0, 0.09, -0.01); hd.addChildNode(wr)
            let ag = torN(0.135, 0.018, dk); ag.position = SCNVector3(0, 0.12, 0); hd.addChildNode(ag)
            let sh = boxN(0.20, 0.055, 0.03, makeMat(UIColor(rgb: 0x111518), rough: 0.12, metal: 0.85)); sh.position = SCNVector3(0, 0.02, -0.12); hd.addChildNode(sh)
        } else if arch == .guerrilla {
            let rd = makeMat(UIColor(rgb: 0x9b2226), rough: 0.85, metal: 0)
            let bd = torN(0.132, 0.022, rd); bd.position = SCNVector3(0, 0.08, 0); hd.addChildNode(bd)
            let kn = boxN(0.05, 0.14, 0.03, rd); kn.position = SCNVector3(0.02, 0.02, 0.14); kn.eulerAngles = SCNVector3(0.3, 0, 0.15); hd.addChildNode(kn)
            let sh = boxN(0.20, 0.055, 0.03, makeMat(UIColor(rgb: 0x111518), rough: 0.12, metal: 0.85)); sh.position = SCNVector3(0, 0.02, -0.12); hd.addChildNode(sh)
        }
        bp.addChildNode(hd)
        let am = arch == .guerrilla ? sk : tM
        let lA = capN(0.065, 0.50, am); lA.position = SCNVector3(-0.27, 1.18, -0.18); lA.eulerAngles = SCNVector3(1.15, 0, -0.25); bp.addChildNode(lA)
        let rA = capN(0.065, 0.48, am); rA.position = SCNVector3(0.27, 1.18, -0.14); rA.eulerAngles = SCNVector3(1.08, 0, 0.15); bp.addChildNode(rA)
        let gun = SCNNode(); gun.position = SCNVector3(0.18, 1.12, -0.34); gun.addChildNode(boxN(0.06, 0.08, 0.42, gn))
        let st = boxN(0.05, 0.09, 0.22, wd); st.position = SCNVector3(0, -0.02, 0.28); gun.addChildNode(st)
        let br = cylN(0.015, 0.34, gn, segs: 8); br.eulerAngles = SCNVector3(Float.pi/2, 0, 0); br.position = SCNVector3(0, 0.015, -0.34); gun.addChildNode(br)
        let mg = boxN(0.035, 0.16, 0.07, gn); mg.position = SCNVector3(0, -0.10, -0.08); mg.eulerAngles = SCNVector3(-0.35, 0, 0); gun.addChildNode(mg)
        let fm = makeBasic(.white, dbl: true); fm.diffuse.contents = tex.muzzleFlash; fm.writesToDepthBuffer = false
        let mF = plnN(0.45, 0.45, fm); mF.position = SCNVector3(0, 0.02, -0.56); mF.isHidden = true; gun.addChildNode(mF); bp.addChildNode(gun)
        func leg(_ ox: Float) -> (SCNNode, SCNNode) {
            let h = SCNNode(); h.position = SCNVector3(ox, 0.86, 0)
            let th = capN(0.09, 0.42, pM); th.position = SCNVector3(0, -0.20, 0); th.castsShadow = true; h.addChildNode(th)
            let k = SCNNode(); k.position = SCNVector3(0, -0.40, 0)
            let sh = capN(0.075, 0.40, pM); sh.position = SCNVector3(0, -0.20, 0); sh.castsShadow = true; k.addChildNode(sh)
            let bo = boxN(0.14, 0.12, 0.25, bt, ch: 0.03); bo.position = SCNVector3(0, -0.40, -0.05); k.addChildNode(bo); h.addChildNode(k); bp.addChildNode(h); return (h, k)
        }
        let (lh, lk) = leg(-0.125), (rh, rk) = leg(0.125)
        let hb = plnN(0.72, 0.08, makeBasic(UIColor(white: 0, alpha: 0.55), dbl: true)); hb.position = SCNVector3(0, 1.98, 0); hb.constraints = [SCNBillboardConstraint()]
        let hf = plnN(0.68, 0.05, makeBasic(UIColor(rgb: 0xef4444), dbl: true)); hf.position = SCNVector3(0, 0, 0.005); hb.addChildNode(hf); root.addChildNode(hb)
        enemyRoot.addChildNode(root)
        return EnemyEntity(id: id, name: name, archetype: arch, root: root, bodyPivot: bp, torsoNode: torso, leftHip: lh, leftKnee: lk, rightHip: rh, rightKnee: rk, muzzleFlash: mF, hpBg: hb, hpFill: hf, pos: sp)
    }

    private func spawnEnemies(_ count: Int) {
        for e in enemies { e.root.removeFromParentNode() }; enemies.removeAll()
        let names = ["Viper", "Scorpion", "Mirage", "Kobra", "Nomad", "Jackal", "Falcon", "Ghost"], archs = EnemyArchetype.allCases
        for i in 0..<count { let e = buildEnemy(i+1, archs[i%archs.count], enemySpawns[i%enemySpawns.count], names[i%names.count]); e.waypointIdx = (i*2)%patrolWPs.count; enemies.append(e) }
    }

    // MARK: - Loop, Physics & Combat

    private func startMatch() { kills = 0; deaths = 0; headshots = 0; roundNum = 1; ctScore = 0; tScore = 0; cash = 4200; startRound() }
    private func startRound() {
        hp = 100; armor = 100; playerPos = playerSpawn; playerVelY = 0; playerYaw = 0; playerPitch = 0; recoilPitch = 0; recoilYaw = 0; isCrouching = false
        zoomStage = 0; scopeView.zoomStage = 0; scopeView.isHidden = true; cameraNode.camera?.fieldOfView = hudConfig.graphics.fov
        timerSec = mode == .rounds ? 105 : 180; resetAmmo(); isReloading = false; reloadTimer = 0
        spawnEnemies(mode == .practice ? 6 : 5); setPhase(.playing); updateHud()
    }
    private func setPhase(_ p: GamePhase) {
        phase = p; menuOverlay.isHidden = p != .menu; pauseOverlay.isHidden = p != .paused; roundEndOverlay.isHidden = p != .roundEnd
        endOverlay.isHidden = !(p == .victory || p == .defeat)
        let inG = p == .playing || p == .roundEnd; hudContainer.isHidden = !inG && !hudEditing; crosshairView.isHidden = !inG || zoomStage > 0; topRightBar.isHidden = p == .menu
        if p != .playing { fireHeld = false; moveVec = .zero; joystickView.reset() }
        if p == .victory || p == .defeat {
            let sc = kills*100 + headshots*50 + ctScore*200; if sc > bestScore { bestScore = sc; UserDefaults.standard.set(bestScore, forKey: "sandstrike_best_score") }
            endTitleLbl.text = p == .victory ? "VICTORY" : "DEFEAT"; endTitleLbl.textColor = p == .victory ? UIColor(rgb: 0x34d399) : UIColor(rgb: 0xf87171)
            endSubLbl.text = "\(mode.label.uppercased()) • \(ctScore) - \(tScore)"; endKillsLbl.text = "\(kills)"; endHsLbl.text = "\(headshots)"; endScoreLbl.text = "\(sc)"
            menuBestLbl.text = "BEST  \(bestScore)"
        }
    }

    private func groundY(_ x: Float, _ z: Float, _ curY: Float) -> Float {
        var h: Float = 0
        for r in ramps where x >= r.minX && x <= r.maxX && z >= r.minZ && z <= r.maxZ {
            let ry = lerpF(r.startY, r.endY, clampF((r.maxZ - z) / max(0.01, r.maxZ - r.minZ), 0, 1)); if ry <= curY + 0.65 { h = max(h, ry) }
        }
        for c in colliders where x > c.minX-0.3 && x < c.maxX+0.3 && z > c.minZ-0.3 && z < c.maxZ+0.3 && c.maxY <= curY + 0.55 { h = max(h, c.maxY) }
        return h
    }
    private func resolveXZ(_ x: Float, _ z: Float, _ y: Float) -> (Float, Float) {
        var nx = clampF(x, -34.2, 34.2), nz = clampF(z, -34.2, 34.2); let rad: Float = 0.48
        for c in colliders where !(y + 1.45 <= c.minY || y >= c.maxY - 0.55) {
            let cx = clampF(nx, c.minX, c.maxX), cz = clampF(nz, c.minZ, c.maxZ), dx = nx - cx, dz = nz - cz, d2 = dx*dx + dz*dz
            if d2 < rad*rad {
                if d2 > 0.00001 { let d = sqrtf(d2), p = rad - d; nx += (dx/d)*p; nz += (dz/d)*p }
                else { let l = abs(nx-c.minX), r = abs(c.maxX-nx), t = abs(nz-c.minZ), b = abs(c.maxZ-nz), m = min(min(l,r), min(t,b)); if m==l { nx=c.minX-rad } else if m==r { nx=c.maxX+rad } else if m==t { nz=c.minZ-rad } else { nz=c.maxZ+rad } }
            }
        }
        return (nx, nz)
    }
    private func shadeAt(_ x: Float, _ z: Float) -> Float {
        if x > -35.5 && x < -17.5 && z > 7.2 && z < 21.8 { return 0.85 }
        if (x > -10.8 && x < -1.2 && z > 15 && z < 20) || (x > 17.6 && x < 26.4 && z > 3.5 && z < 8.5) || (x > -26.8 && x < -19.2 && z > -8.2 && z < -3.8) { return 0.45 }
        return 0
    }
    private func zoneAt(_ x: Float, _ z: Float) -> String {
        if x > 14 && z < -6 { return "Bombsite A" }; if x > 16 && z >= -6 { return "A Long" }
        if x < -14 && z < -6 { return "Bombsite B" }; if x < -16 && z >= -6 { return "B Tunnels" }
        if z > 18 { return "CT Spawn" }; if z < -18 { return "T Spawn" }; return "Mid Doors"
    }
    private func segAABB(_ a: SCNVector3, _ b: SCNVector3, _ c: ColliderAABB) -> Float? {
        let d = vSub(b, a); var t0: Float = 0, t1: Float = 1
        func ax(_ o: Float, _ v: Float, _ lo: Float, _ hi: Float) -> Bool {
            if abs(v) < 1e-6 { return o >= lo && o <= hi }
            var a1 = (lo - o)/v, a2 = (hi - o)/v; if a1 > a2 { swap(&a1, &a2) }
            t0 = max(t0, a1); t1 = min(t1, a2); return t0 <= t1
        }
        return (ax(a.x, d.x, c.minX, c.maxX) && ax(a.y, d.y, c.minY, c.maxY) && ax(a.z, d.z, c.minZ, c.maxZ)) ? t0 : nil
    }
    private func hasLOS(_ a: SCNVector3, _ b: SCNVector3) -> Bool { !colliders.contains { segAABB(a, b, $0) != nil } }
    private func camFwd() -> SCNVector3 {
        let p = clampF(playerPitch + recoilPitch, -1.35, 1.35), y = playerYaw + recoilYaw
        return vNorm(SCNVector3(-sinf(y)*cosf(p), sinf(p), -cosf(y)*cosf(p)))
    }
    private func raycast(_ maxD: Float, _ spr: Float) -> (EnemyEntity?, Bool, SCNVector3)? {
        let o = SCNVector3(playerPos.x, playerPos.y + eyeHeight, playerPos.z)
        var d = camFwd(); d.x += Float.random(in: -spr...spr); d.y += Float.random(in: -spr...spr); d.z += Float.random(in: -spr...spr); d = vNorm(d)
        let end = vAdd(o, vMul(d, maxD)); var wt: Float = 1
        for c in colliders { if let t = segAABB(o, end, c), t < wt { wt = t } }
        var best = wt * maxD, hitE: EnemyEntity?, hs = false, hp = vAdd(o, vMul(d, best))
        for e in enemies where e.alive {
            let oc = vSub(o, SCNVector3(e.pos.x, e.pos.y + 1.59, e.pos.z)), b = vDot(oc, d), disc = b*b - (vDot(oc, oc) - 0.0576)
            if disc >= 0 { let t = -b - sqrtf(disc); if t > 0.1 && t < best { best = t; hitE = e; hs = true; hp = vAdd(o, vMul(d, t)) } }
            let bx = ColliderAABB(minX: e.pos.x-0.34, maxX: e.pos.x+0.34, minY: e.pos.y, maxY: e.pos.y+1.46, minZ: e.pos.z-0.34, maxZ: e.pos.z+0.34, radar: false, isCrate: false)
            if let f = segAABB(o, end, bx) { let td = f * maxD; if td < best { best = td; hitE = e; hs = false; hp = vAdd(o, vMul(d, td)) } }
        }
        return (hitE, hs, hp)
    }

    @objc private func onFrame(_ link: CADisplayLink) {
        let now = link.timestamp; if lastTime == 0 { lastTime = now; return }
        let dt = Float(min(0.05, now - lastTime)); lastTime = now
        if phase == .menu {
            let t = Float(now) * 0.14
            cameraPivot.position = SCNVector3(sinf(t)*16, 4.2, 22 + cosf(t)*6)
            cameraPivot.eulerAngles = SCNVector3(0, sinf(t)*0.35, 0); cameraNode.eulerAngles = SCNVector3(-0.08, 0, 0); vmRoot.isHidden = true; return
        }
        vmRoot.isHidden = zoomStage > 0
        if phase == .roundEnd {
            roundEndTimer -= dt; if roundEndTimer <= 0 { if ctScore >= 3 { setPhase(.victory) } else if tScore >= 3 { setPhase(.defeat) } else { roundNum += 1; startRound() } }; return
        }
        if phase != .playing || hudEditing { return }
        timerSec = max(0, timerSec - dt); fireCooldown = max(0, fireCooldown - dt); hitAlpha = max(0, hitAlpha - dt*4.5)
        dmgFlash = max(0, dmgFlash - dt*2.2); hsBanner = max(0, hsBanner - dt*1.1); muzzleTimer = max(0, muzzleTimer - dt)
        vmKick = max(0, vmKick - dt*7.5); vmKickPitch = max(0, vmKickPitch - dt*8); vmEquip = min(1, vmEquip + dt*3.8); vmSlash = max(0, vmSlash - dt)
        recoilPitch = lerpF(recoilPitch, 0, min(1, dt*8.5)); recoilYaw = lerpF(recoilYaw, 0, min(1, dt*8.5))
        if isReloading { reloadTimer -= dt; if reloadTimer <= 0 { let s = kWeapons[weaponId]!, take = min(s.magSize - (ammoMap[weaponId] ?? 0), reserveMap[weaponId] ?? 0); ammoMap[weaponId] = (ammoMap[weaponId] ?? 0) + take; reserveMap[weaponId] = (reserveMap[weaponId] ?? 0) - take; isReloading = false } }

        let spec = kWeapons[weaponId]!, spd = (isCrouching ? 3.5 : 6.4) * spec.moveSpeedMult
        let mx = Float(moveVec.x), my = Float(moveVec.y)
        let wx = -sinf(playerYaw)*(-my) + cosf(playerYaw)*mx, wz = -cosf(playerYaw)*(-my) - sinf(playerYaw)*mx, wl = sqrtf(wx*wx + wz*wz), ma = min(1, wl)
        if wl > 0.05 {
            let r = resolveXZ(playerPos.x + wx/wl*spd*ma*dt, playerPos.z + wz/wl*spd*ma*dt, playerPos.y); playerPos.x = r.0; playerPos.z = r.1
            bobPhase += dt * (isCrouching ? 6.5 : 10.2) * ma; stepAccum += dt * ma
            if isGrounded && stepAccum > (isCrouching ? 0.56 : 0.36) { stepAccum = 0; audio.playStep() }
        } else { bobPhase += dt * 1.4 }
        playerVelY -= 19.5 * dt; playerPos.y += playerVelY * dt
        let fy = groundY(playerPos.x, playerPos.z, playerPos.y)
        if playerPos.y <= fy { playerPos.y = fy; playerVelY = 0; isGrounded = true } else { isGrounded = false }
        eyeHeight = lerpF(eyeHeight, isCrouching ? 1.08 : 1.62, min(1, dt*10)); camRoll = lerpF(camRoll, -mx*0.024, min(1, dt*9))
        let by = (wl > 0.05 && isGrounded) ? sinf(bobPhase*2)*0.042*ma : sinf(bobPhase)*0.008
        cameraPivot.position = SCNVector3(playerPos.x, playerPos.y + eyeHeight + by, playerPos.z)
        cameraPivot.eulerAngles = SCNVector3(0, playerYaw + recoilYaw, 0); cameraNode.eulerAngles = SCNVector3(clampF(playerPitch + recoilPitch, -1.35, 1.35), 0, camRoll)

        let tv = zoomStage > 0 ? spec.adsPos : spec.hipPos, sl: Float = vmSlash > 0 ? sinf(vmSlash*18)*0.65 : 0
        vmRoot.position = vMul(SCNVector3(tv.x + sinf(bobPhase)*0.006*ma, tv.y + (1-vmEquip)*(-0.14) + abs(cosf(bobPhase))*0.008*ma, tv.z + vmKick*0.045), 0.38)
        vmSwayNode.eulerAngles = SCNVector3(vmKickPitch*0.16 - sl*0.4, -sl*0.7, 0)
        if let mz = vmMuzzles[weaponId] { mz.isHidden = muzzleTimer <= 0; mz.eulerAngles.z += dt*28 }
        vmKeyLight.intensity = CGFloat(lerpF(560, 180, shadeAt(playerPos.x, playerPos.z)))
        spreadVis = lerpF(spreadVis, clampF(ma*0.65 + recoilPitch*8, 0, 1), min(1, dt*12))

        var shoot = fireHeld && (spec.automatic || fireCooldown <= 0)
        if !shoot && hudConfig.autoFire && fireCooldown <= 0 && !isReloading, let hit = raycast(spec.range, 0.004), hit.0 != nil { shoot = true }
        if shoot { tryFire() }
        updateEnemies(dt); updateFX(dt)
        if timerSec <= 0 && mode == .rounds { tScore += 1; roundResultText = "TIME UP • T WIN"; roundEndTimer = 2.4; setPhase(.roundEnd) }
        if now - lastHudTick >= 0.05 { lastHudTick = now; updateHud() }
    }

    private func tryFire() {
        let s = kWeapons[weaponId]!; if fireCooldown > 0 || isReloading { return }
        if !s.isMelee { let cur = ammoMap[weaponId] ?? 0; if cur <= 0 { startReload(); return }; ammoMap[weaponId] = cur - 1 }
        fireCooldown = 1 / s.fireRate; audio.playShot(weaponId); UIImpactFeedbackGenerator(style: weaponId == .awp ? .heavy : .light).impactOccurred()
        if s.isMelee { vmSlash = 0.28 } else { muzzleTimer = s.suppressed ? 0.03 : 0.06; vmKick = 1; vmKickPitch = 1; recoilPitch += s.recoilPitch * (zoomStage > 0 ? 0.5 : 1); recoilYaw += Float.random(in: -s.recoilYaw...s.recoilYaw) }
        let spr = s.baseSpread + Float(hypot(moveVec.x, moveVec.y)) * s.moveSpread * (zoomStage > 0 ? 0.25 : 1)
        if let (he, hs, pt) = raycast(s.range, spr) {
            if !s.isMelee { spawnTracer(vAdd(SCNVector3(playerPos.x, playerPos.y+eyeHeight, playerPos.z), vMul(camFwd(), 0.55)), pt, UIColor(rgb: 0xffd580)) }
            spawnImpact(pt, he != nil)
            if let e = he {
                e.hp -= s.damage * (hs ? s.headshotMult : 1); e.hitFlashTimer = 0.14; hitAlpha = 1; hitHS = hs; audio.playHit(hs: hs); if hs { hsBanner = 1 }
                e.hpFill.scale = SCNVector3(max(0.01, e.hp / e.maxHp), 1, 1)
                if e.hp <= 0 && e.alive {
                    e.alive = false; e.deathTimer = 0; e.hpBg.isHidden = true; kills += 1; if hs { headshots += 1 }; cash += hs ? 450 : 300
                    killFeed.insert(KillFeedEntry(id: nextFeedId, killer: "YOU", victim: e.name, weapon: weaponId, headshot: hs, isPlayerKill: true, timestamp: CACurrentMediaTime()), at: 0); nextFeedId += 1
                    if killFeed.count > 4 { killFeed.removeLast() }; rebuildKillFeed()
                    if mode == .rounds && enemies.allSatisfy({ !$0.alive }) { ctScore += 1; roundResultText = "CT WIN • ELIMINATED"; roundEndTimer = 2.4; setPhase(.roundEnd) }
                    else if mode == .deathmatch && kills >= targetKills { setPhase(.victory) }
                }
            }
        }
        if !s.isMelee && (ammoMap[weaponId] ?? 0) == 0 { startReload() }
        if !s.automatic { fireHeld = false }
    }
    private func startReload() {
        let s = kWeapons[weaponId]!; if s.isMelee || isReloading || (ammoMap[weaponId] ?? 0) >= s.magSize || (reserveMap[weaponId] ?? 0) <= 0 { return }
        isReloading = true; reloadTimer = s.reloadTime; zoomStage = 0; scopeView.zoomStage = 0; scopeView.isHidden = true; cameraNode.camera?.fieldOfView = hudConfig.graphics.fov; audio.playReload()
    }
    private func spawnTracer(_ a: SCNVector3, _ b: SCNVector3, _ col: UIColor) {
        if !hudConfig.graphics.effects { return }; let d = vSub(b, a), l = vLen(d); if l < 0.4 { return }
        let g = SCNCylinder(radius: 0.014, height: CGFloat(min(l, 16))); g.materials = [makeBasic(col)]
        let n = SCNNode(geometry: g); n.position = vAdd(a, vMul(d, 0.5)); n.look(at: b, up: SCNVector3(0, 1, 0), localFront: SCNVector3(0, 1, 0)); fxRoot.addChildNode(n); tracers.append(TracerFX(n, 0.06))
    }
    private func spawnImpact(_ pt: SCNVector3, _ blood: Bool) {
        let m = makeBasic(blood ? UIColor(rgb: 0xdc2626) : UIColor(rgb: 0xffe4ad))
        for _ in 0..<(hudConfig.graphics.effects ? 6 : 2) { let n = boxN(0.055, 0.055, 0.055, m); n.position = pt; fxRoot.addChildNode(n); particles.append(ParticleFX(n, SCNVector3(Float.random(in: -3.2...3.2), Float.random(in: 1...4.2), Float.random(in: -3.2...3.2)), 0.32, 11)) }
    }
    private func updateEnemies(_ dt: Float) {
        let pEye = SCNVector3(playerPos.x, playerPos.y + eyeHeight, playerPos.z)
        for e in enemies {
            if !e.alive {
                e.deathTimer += dt; e.bodyPivot.eulerAngles.x = lerpF(e.bodyPivot.eulerAngles.x, -Float.pi/2, min(1, dt*7)); e.bodyPivot.position.y = lerpF(e.bodyPivot.position.y, -0.18, min(1, dt*6))
                if (mode == .deathmatch || mode == .practice) && e.deathTimer > 3.2 { e.pos = enemySpawns[Int.random(in: 0..<enemySpawns.count)]; e.hp = e.maxHp; e.alive = true; e.hpBg.isHidden = false; e.hpFill.scale = SCNVector3(1,1,1); e.bodyPivot.eulerAngles = SCNVector3(0,0,0); e.bodyPivot.position = SCNVector3(0,0,0); e.root.position = e.pos }
                continue
            }
            e.flashTimer = max(0, e.flashTimer - dt); e.hitFlashTimer = max(0, e.hitFlashTimer - dt); e.firingRadarTimer = max(0, e.firingRadarTimer - dt); e.fireCooldown -= dt
            e.muzzleFlash.isHidden = e.flashTimer <= 0; e.torsoNode.geometry?.firstMaterial?.emission.contents = e.hitFlashTimer > 0 ? UIColor(rgb: 0xff5555) : UIColor.black
            let tp = vSub(pEye, SCNVector3(e.pos.x, e.pos.y + 1.45, e.pos.z)), dist = vLen(tp)
            let see = mode != .practice && dist < 44 && hasLOS(SCNVector3(e.pos.x, e.pos.y + 1.45, e.pos.z), pEye)
            if see {
                e.yaw = atan2f(-tp.x, -tp.z)
                if e.fireCooldown <= 0 {
                    e.fireCooldown = Float.random(in: 0.72...1.35); e.flashTimer = 0.08; e.firingRadarTimer = 0.6
                    spawnTracer(SCNVector3(e.pos.x, e.pos.y + 1.25, e.pos.z), pEye, UIColor(rgb: 0xff8a65))
                    if Float.random(in: 0...1) < clampF(0.45 - dist*0.006, 0.14, 0.42) {
                        var dmg = Float.random(in: 9...16); if armor > 0 { let a = min(armor, dmg*0.45); armor -= a; dmg -= a*0.5 }
                        hp -= dmg; dmgFlash = 1; dmgAngle = atan2f(tp.x, tp.z) - playerYaw
                        if hp <= 0 { deaths += 1; if mode == .rounds { tScore += 1; roundResultText = "T WIN • ELIMINATED"; roundEndTimer = 2.4; setPhase(.roundEnd) } else { hp = 100; armor = 100; playerPos = playerSpawn } }
                    }
                }
            } else {
                let d = vSub(patrolWPs[e.waypointIdx % patrolWPs.count], e.pos), len = hypot(d.x, d.z)
                if len < 1.2 { e.waypointIdx = (e.waypointIdx + 1) % patrolWPs.count }
                else { let s: Float = mode == .practice ? 1.8 : 2.9; e.pos.x += d.x/len*s*dt; e.pos.z += d.z/len*s*dt; e.pos.y = groundY(e.pos.x, e.pos.z, e.pos.y); e.yaw = atan2f(-d.x, -d.z) }
            }
            e.walkCycle += dt * (see ? 1.5 : 6.8); let sw = see ? 0 : sinf(e.walkCycle)*0.52
            e.leftHip.eulerAngles.x = sw; e.rightHip.eulerAngles.x = -sw; e.leftKnee.eulerAngles.x = max(0, -sw*0.85); e.rightKnee.eulerAngles.x = max(0, sw*0.85)
            e.root.position = e.pos; e.root.eulerAngles = SCNVector3(0, e.yaw, 0)
        }
    }
    private func updateFX(_ dt: Float) {
        tracers = tracers.filter { $0.life -= dt; $0.node.opacity = CGFloat(max(0, $0.life/$0.maxLife)); if $0.life <= 0 { $0.node.removeFromParentNode(); return false }; return true }
        particles = particles.filter { $0.life -= dt; $0.vel.y -= $0.g*dt; $0.node.position = vAdd($0.node.position, vMul($0.vel, dt)); $0.node.opacity = CGFloat(max(0, $0.life/$0.maxLife)); if $0.life <= 0 { $0.node.removeFromParentNode(); return false }; return true }
    }

    // MARK: - HUD & 3-Tab Editor

    private func glass(_ v: UIView, _ r: CGFloat = 10, _ a: CGFloat = 0.72) {
        v.backgroundColor = UIColor(rgb: 0x0b1120, alpha: a); v.layer.cornerRadius = r; v.layer.borderWidth = 1; v.layer.borderColor = UIColor(white: 1, alpha: 0.14).cgColor; v.clipsToBounds = true
    }
    private func tactBtn(_ b: UIButton, _ t: String, _ sz: CGFloat, _ sel: Selector) {
        b.frame = CGRect(x: 0, y: 0, width: sz, height: sz); b.backgroundColor = UIColor(rgb: 0x0f172a, alpha: 0.72)
        b.layer.cornerRadius = sz/2; b.layer.borderWidth = 1.5; b.layer.borderColor = UIColor(white: 1, alpha: 0.25).cgColor
        b.setTitle(t, for: .normal); b.setTitleColor(.white, for: .normal); b.titleLabel?.font = .systemFont(ofSize: 12, weight: .bold); b.addTarget(self, action: sel, for: .touchUpInside)
    }
    private func sliderRow(_ l: UILabel, _ lo: Float, _ hi: Float, _ s: UISlider, _ sel: Selector) -> UIView {
        let st = UIStackView(); st.axis = .vertical; st.spacing = 2; l.font = .monospacedDigitSystemFont(ofSize: 11, weight: .bold); l.textColor = UIColor(white: 1, alpha: 0.9)
        s.minimumValue = lo; s.maximumValue = hi; s.tintColor = UIColor(rgb: 0xf59e0b); s.addTarget(self, action: sel, for: .valueChanged)
        st.addArrangedSubview(l); st.addArrangedSubview(s); return st
    }

    private func buildUI() {
        for v in [damageArcView, scopeView, crosshairView, hudContainer] { v.frame = view.bounds; view.addSubview(v) }
        joystickView.onChange = { [weak self] v in self?.moveVec = v }; hudContainer.addSubview(joystickView); hudMap[.joystick] = joystickView

        radarWrap.frame = CGRect(x: 0, y: 0, width: 210, height: 100); radarView.frame = CGRect(x: 0, y: 0, width: 96, height: 96); radarView.colliders = colliders; radarWrap.addSubview(radarView)
        zoneLbl.frame = CGRect(x: 104, y: 18, width: 106, height: 22); zoneLbl.font = .systemFont(ofSize: 12, weight: .heavy); zoneLbl.textColor = .white; radarWrap.addSubview(zoneLbl)
        cashLbl.frame = CGRect(x: 104, y: 40, width: 106, height: 24); cashLbl.font = .monospacedDigitSystemFont(ofSize: 16, weight: .black); cashLbl.textColor = UIColor(rgb: 0x34d399); radarWrap.addSubview(cashLbl)
        hudContainer.addSubview(radarWrap); hudMap[.radar] = radarWrap

        scoreboardWrap.frame = CGRect(x: 0, y: 0, width: 204, height: 44); glass(scoreboardWrap, 10, 0.78)
        ctScoreLbl.frame = CGRect(x: 0, y: 0, width: 52, height: 44); ctScoreLbl.textAlignment = .center; ctScoreLbl.font = .monospacedDigitSystemFont(ofSize: 20, weight: .black); ctScoreLbl.textColor = UIColor(rgb: 0x38bdf8)
        tScoreLbl.frame = CGRect(x: 152, y: 0, width: 52, height: 44); tScoreLbl.textAlignment = .center; tScoreLbl.font = .monospacedDigitSystemFont(ofSize: 20, weight: .black); tScoreLbl.textColor = UIColor(rgb: 0xf59e0b)
        timerLbl.frame = CGRect(x: 52, y: 4, width: 100, height: 22); timerLbl.textAlignment = .center; timerLbl.font = .monospacedDigitSystemFont(ofSize: 15, weight: .bold); timerLbl.textColor = .white
        roundLbl.frame = CGRect(x: 52, y: 24, width: 100, height: 16); roundLbl.textAlignment = .center; roundLbl.font = .systemFont(ofSize: 10, weight: .bold); roundLbl.textColor = UIColor(rgb: 0x94a3b8)
        for v in [ctScoreLbl, timerLbl, roundLbl, tScoreLbl] { scoreboardWrap.addSubview(v) }; hudContainer.addSubview(scoreboardWrap); hudMap[.scoreboard] = scoreboardWrap

        vitalsWrap.frame = CGRect(x: 0, y: 0, width: 168, height: 42); glass(vitalsWrap, 10, 0.78)
        hpLbl.frame = CGRect(x: 10, y: 0, width: 74, height: 42); hpLbl.font = .monospacedDigitSystemFont(ofSize: 19, weight: .black); hpLbl.textColor = UIColor(rgb: 0x4ade80)
        armorLbl.frame = CGRect(x: 86, y: 0, width: 72, height: 42); armorLbl.font = .monospacedDigitSystemFont(ofSize: 19, weight: .black); armorLbl.textColor = UIColor(rgb: 0x60a5fa)
        vitalsWrap.addSubview(hpLbl); vitalsWrap.addSubview(armorLbl); hudContainer.addSubview(vitalsWrap); hudMap[.vitals] = vitalsWrap

        weaponsWrap.frame = CGRect(x: 0, y: 0, width: 320, height: 68)
        ammoLbl.frame = CGRect(x: 90, y: 0, width: 76, height: 24); ammoLbl.textAlignment = .right; ammoLbl.font = .monospacedDigitSystemFont(ofSize: 20, weight: .black); ammoLbl.textColor = .white
        reserveLbl.frame = CGRect(x: 170, y: 5, width: 62, height: 18); reserveLbl.font = .monospacedDigitSystemFont(ofSize: 13, weight: .bold); reserveLbl.textColor = UIColor(rgb: 0x94a3b8)
        reloadBg.frame = CGRect(x: 98, y: 25, width: 124, height: 4); reloadBg.backgroundColor = UIColor(white: 1, alpha: 0.16); reloadBg.layer.cornerRadius = 2; reloadBg.isHidden = true
        reloadFill.frame = CGRect(x: 0, y: 0, width: 0, height: 4); reloadFill.backgroundColor = UIColor(rgb: 0xf59e0b); reloadFill.layer.cornerRadius = 2; reloadBg.addSubview(reloadFill)
        let strip = UIStackView(); strip.frame = CGRect(x: 0, y: 34, width: 320, height: 32); strip.spacing = 4; strip.distribution = .fillEqually
        for (i, id) in kWeaponOrder.enumerated() { let b = UIButton(type: .system); b.tag = i; b.layer.cornerRadius = 6; b.layer.borderWidth = 1; b.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); b.setTitle(kWeapons[id]?.shortName, for: .normal); b.addTarget(self, action: #selector(onWeaponTap(_:)), for: .touchUpInside); strip.addArrangedSubview(b); weaponBtns[id] = b }
        for v in [ammoLbl, reserveLbl, reloadBg, strip] { weaponsWrap.addSubview(v) }; hudContainer.addSubview(weaponsWrap); hudMap[.weapons] = weaponsWrap

        fireBtn.frame = CGRect(x: 0, y: 0, width: 82, height: 82); fireBtn.backgroundColor = UIColor(rgb: 0xf59e0b, alpha: 0.85); fireBtn.layer.cornerRadius = 41; fireBtn.layer.borderWidth = 3; fireBtn.layer.borderColor = UIColor(rgb: 0xfef3c7, alpha: 0.8).cgColor
        fireBtn.setImage(UIImage(systemName: "scope")?.withConfiguration(UIImage.SymbolConfiguration(pointSize: 28, weight: .bold)), for: .normal); fireBtn.tintColor = .white
        fireBtn.addTarget(self, action: #selector(onFireDown), for: .touchDown); fireBtn.addTarget(self, action: #selector(onFireUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        hudContainer.addSubview(fireBtn); hudMap[.fire] = fireBtn
        tactBtn(scopeBtn, "ADS", 58, #selector(onScopeTap)); hudContainer.addSubview(scopeBtn); hudMap[.scope] = scopeBtn
        tactBtn(reloadBtn, "R", 50, #selector(onReloadTap)); hudContainer.addSubview(reloadBtn); hudMap[.reload] = reloadBtn
        tactBtn(jumpBtn, "▲", 50, #selector(onJumpTap)); hudContainer.addSubview(jumpBtn); hudMap[.jump] = jumpBtn
        tactBtn(crouchBtn, "▼", 50, #selector(onCrouchTap)); hudContainer.addSubview(crouchBtn); hudMap[.crouch] = crouchBtn

        topRightBar.axis = .horizontal; topRightBar.spacing = 8; topRightBar.translatesAutoresizingMaskIntoConstraints = false
        let hudO = UIButton(type: .system); hudO.setImage(UIImage(systemName: "slider.horizontal.3"), for: .normal); hudO.addTarget(self, action: #selector(onOpenHud), for: .touchUpInside)
        muteBtn.setImage(UIImage(systemName: "speaker.wave.2.fill"), for: .normal); muteBtn.addTarget(self, action: #selector(onMute), for: .touchUpInside)
        let pauO = UIButton(type: .system); pauO.setImage(UIImage(systemName: "pause.fill"), for: .normal); pauO.addTarget(self, action: #selector(onPause), for: .touchUpInside)
        for b in [hudO, muteBtn, pauO] { b.tintColor = .white; glass(b, 8, 0.72); b.widthAnchor.constraint(equalToConstant: 36).isActive = true; b.heightAnchor.constraint(equalToConstant: 36).isActive = true; topRightBar.addArrangedSubview(b) }
        view.addSubview(topRightBar)
        killFeedStack.axis = .vertical; killFeedStack.spacing = 4; killFeedStack.alignment = .trailing; killFeedStack.translatesAutoresizingMaskIntoConstraints = false; killFeedStack.isUserInteractionEnabled = false; hudContainer.addSubview(killFeedStack)
        hsBannerLbl.text = "HEADSHOT"; hsBannerLbl.font = .systemFont(ofSize: 20, weight: .black); hsBannerLbl.textColor = UIColor(rgb: 0xffd166); hsBannerLbl.alpha = 0; hsBannerLbl.translatesAutoresizingMaskIntoConstraints = false; hudContainer.addSubview(hsBannerLbl)
        NSLayoutConstraint.activate([
            topRightBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10), topRightBar.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -12),
            killFeedStack.topAnchor.constraint(equalTo: topRightBar.bottomAnchor, constant: 8), killFeedStack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -12),
            hsBannerLbl.centerXAnchor.constraint(equalTo: view.centerXAnchor), hsBannerLbl.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -68),
        ])
        buildOverlays()
    }

    private func pinFull(_ v: UIView) {
        v.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(v)
        NSLayoutConstraint.activate([v.leadingAnchor.constraint(equalTo: view.leadingAnchor), v.trailingAnchor.constraint(equalTo: view.trailingAnchor), v.topAnchor.constraint(equalTo: view.topAnchor), v.bottomAnchor.constraint(equalTo: view.bottomAnchor)])
    }

    private func buildOverlays() {
        pinFull(menuOverlay)
        let ms = UIStackView(); ms.axis = .vertical; ms.spacing = 10; ms.alignment = .leading; ms.translatesAutoresizingMaskIntoConstraints = false; menuOverlay.addSubview(ms)
        let sub = UILabel(); sub.text = "DUST ARENA"; sub.font = .systemFont(ofSize: 12, weight: .heavy); sub.textColor = UIColor(rgb: 0xf59e0b)
        menuBestLbl.text = "BEST  \(bestScore)"; menuBestLbl.font = .monospacedDigitSystemFont(ofSize: 11, weight: .bold); menuBestLbl.textColor = UIColor(white: 1, alpha: 0.72)
        let tag = UIStackView(arrangedSubviews: [sub, menuBestLbl]); tag.spacing = 14; ms.addArrangedSubview(tag)
        let ttl = UILabel(); ttl.text = "SANDSTRIKE"; ttl.font = .systemFont(ofSize: 44, weight: .black); ttl.textColor = .white; ms.addArrangedSubview(ttl)
        let mr = UIStackView(); mr.spacing = 8
        for (i, m) in GameMode.allCases.enumerated() { let b = UIButton(type: .system); b.tag = i; b.setTitle("  \(m.label)  ", for: .normal); b.titleLabel?.font = .systemFont(ofSize: 12, weight: .bold); b.layer.cornerRadius = 8; b.layer.borderWidth = 1; b.heightAnchor.constraint(equalToConstant: 32).isActive = true; b.addTarget(self, action: #selector(onMode(_:)), for: .touchUpInside); modeBtns[m] = b; mr.addArrangedSubview(b) }
        ms.addArrangedSubview(mr); refreshModes()
        let play = UIButton(type: .system); play.setTitle("  PLAY  ", for: .normal); play.setTitleColor(.black, for: .normal); play.titleLabel?.font = .systemFont(ofSize: 15, weight: .black); play.backgroundColor = UIColor(rgb: 0xf59e0b); play.layer.cornerRadius = 10; play.widthAnchor.constraint(equalToConstant: 124).isActive = true; play.heightAnchor.constraint(equalToConstant: 42).isActive = true; play.addTarget(self, action: #selector(onPlay), for: .touchUpInside)
        let hb = UIButton(type: .system); hb.setTitle("  HUD  ", for: .normal); hb.setTitleColor(.white, for: .normal); hb.titleLabel?.font = .systemFont(ofSize: 13, weight: .bold); glass(hb, 10, 0.72); hb.heightAnchor.constraint(equalToConstant: 42).isActive = true; hb.addTarget(self, action: #selector(onOpenHud), for: .touchUpInside)
        let gb = UIButton(type: .system); gb.setTitle("  Graphics  ", for: .normal); gb.setTitleColor(.white, for: .normal); gb.titleLabel?.font = .systemFont(ofSize: 13, weight: .bold); glass(gb, 10, 0.72); gb.heightAnchor.constraint(equalToConstant: 42).isActive = true; gb.addTarget(self, action: #selector(onOpenGfx), for: .touchUpInside)
        let cr = UIStackView(arrangedSubviews: [play, hb, gb]); cr.spacing = 10; ms.addArrangedSubview(cr)
        NSLayoutConstraint.activate([ms.leadingAnchor.constraint(equalTo: menuOverlay.safeAreaLayoutGuide.leadingAnchor, constant: 28), ms.bottomAnchor.constraint(equalTo: menuOverlay.safeAreaLayoutGuide.bottomAnchor, constant: -24)])

        roundEndOverlay.backgroundColor = UIColor(white: 0, alpha: 0.25); roundEndOverlay.isUserInteractionEnabled = false; pinFull(roundEndOverlay)
        roundEndLbl.font = .systemFont(ofSize: 28, weight: .black); roundEndLbl.textColor = .white; roundEndLbl.translatesAutoresizingMaskIntoConstraints = false; roundEndOverlay.addSubview(roundEndLbl)
        NSLayoutConstraint.activate([roundEndLbl.centerXAnchor.constraint(equalTo: roundEndOverlay.centerXAnchor), roundEndLbl.centerYAnchor.constraint(equalTo: roundEndOverlay.centerYAnchor)])

        pauseOverlay.backgroundColor = UIColor(white: 0, alpha: 0.45); pinFull(pauseOverlay)
        let pc = UIView(); glass(pc, 16, 0.9); pc.translatesAutoresizingMaskIntoConstraints = false
        let pt = UILabel(); pt.text = "PAUSED"; pt.font = .systemFont(ofSize: 24, weight: .black); pt.textColor = .white; pt.textAlignment = .center
        let rs = UIButton(type: .system); rs.setTitle("RESUME", for: .normal); rs.backgroundColor = UIColor(rgb: 0xf59e0b); rs.setTitleColor(.black, for: .normal); rs.titleLabel?.font = .systemFont(ofSize: 14, weight: .black); rs.layer.cornerRadius = 8; rs.heightAnchor.constraint(equalToConstant: 40).isActive = true; rs.addTarget(self, action: #selector(onResume), for: .touchUpInside)
        let mm = UIButton(type: .system); mm.setTitle("MAIN MENU", for: .normal); mm.setTitleColor(.white, for: .normal); mm.backgroundColor = UIColor(white: 1, alpha: 0.12); mm.layer.cornerRadius = 8; mm.heightAnchor.constraint(equalToConstant: 38).isActive = true; mm.addTarget(self, action: #selector(onMenu), for: .touchUpInside)
        let ps = UIStackView(arrangedSubviews: [pt, rs, mm]); ps.axis = .vertical; ps.spacing = 12; ps.translatesAutoresizingMaskIntoConstraints = false; pc.addSubview(ps); pauseOverlay.addSubview(pc)
        NSLayoutConstraint.activate([pc.centerXAnchor.constraint(equalTo: pauseOverlay.centerXAnchor), pc.centerYAnchor.constraint(equalTo: pauseOverlay.centerYAnchor), pc.widthAnchor.constraint(equalToConstant: 240), ps.leadingAnchor.constraint(equalTo: pc.leadingAnchor, constant: 20), ps.trailingAnchor.constraint(equalTo: pc.trailingAnchor, constant: -20), ps.topAnchor.constraint(equalTo: pc.topAnchor, constant: 20), ps.bottomAnchor.constraint(equalTo: pc.bottomAnchor, constant: -20)])

        endOverlay.backgroundColor = UIColor(white: 0, alpha: 0.55); pinFull(endOverlay)
        let ec = UIView(); glass(ec, 16, 0.92); ec.translatesAutoresizingMaskIntoConstraints = false
        endTitleLbl.font = .systemFont(ofSize: 30, weight: .black); endTitleLbl.textAlignment = .center; endSubLbl.font = .systemFont(ofSize: 12, weight: .bold); endSubLbl.textColor = UIColor(rgb: 0x94a3b8); endSubLbl.textAlignment = .center
        func col(_ t: String, _ v: UILabel) -> UIStackView { let l = UILabel(); l.text = t; l.font = .systemFont(ofSize: 10, weight: .bold); l.textColor = UIColor(rgb: 0x94a3b8); l.textAlignment = .center; v.font = .monospacedDigitSystemFont(ofSize: 22, weight: .black); v.textColor = .white; v.textAlignment = .center; let s = UIStackView(arrangedSubviews: [v, l]); s.axis = .vertical; return s }
        let cols = UIStackView(arrangedSubviews: [col("KILLS", endKillsLbl), col("HEADSHOTS", endHsLbl), col("SCORE", endScoreLbl)]); cols.distribution = .fillEqually
        let rt = UIButton(type: .system); rt.setTitle("PLAY AGAIN", for: .normal); rt.backgroundColor = UIColor(rgb: 0xf59e0b); rt.setTitleColor(.black, for: .normal); rt.titleLabel?.font = .systemFont(ofSize: 14, weight: .black); rt.layer.cornerRadius = 8; rt.heightAnchor.constraint(equalToConstant: 40).isActive = true; rt.addTarget(self, action: #selector(onPlay), for: .touchUpInside)
        let bm = UIButton(type: .system); bm.setTitle("MENU", for: .normal); bm.setTitleColor(.white, for: .normal); bm.backgroundColor = UIColor(white: 1, alpha: 0.12); bm.layer.cornerRadius = 8; bm.heightAnchor.constraint(equalToConstant: 36).isActive = true; bm.addTarget(self, action: #selector(onMenu), for: .touchUpInside)
        let es = UIStackView(arrangedSubviews: [endTitleLbl, endSubLbl, cols, rt, bm]); es.axis = .vertical; es.spacing = 12; es.translatesAutoresizingMaskIntoConstraints = false; ec.addSubview(es); endOverlay.addSubview(ec)
        NSLayoutConstraint.activate([ec.centerXAnchor.constraint(equalTo: endOverlay.centerXAnchor), ec.centerYAnchor.constraint(equalTo: endOverlay.centerYAnchor), ec.widthAnchor.constraint(equalToConstant: 310), es.leadingAnchor.constraint(equalTo: ec.leadingAnchor, constant: 20), es.trailingAnchor.constraint(equalTo: ec.trailingAnchor, constant: -20), es.topAnchor.constraint(equalTo: ec.topAnchor, constant: 20), es.bottomAnchor.constraint(equalTo: ec.bottomAnchor, constant: -20)])
    }

    private func buildEditorPanel() {
        editorOverlay.backgroundColor = UIColor(white: 0, alpha: 0.10); editorOverlay.isHidden = true; pinFull(editorOverlay)
        glass(editorPanel, 14, 0.88); editorPanel.translatesAutoresizingMaskIntoConstraints = false; editorOverlay.addSubview(editorPanel)
        let tb = UIStackView(); tb.spacing = 6; tb.distribution = .fillEqually; tb.translatesAutoresizingMaskIntoConstraints = false
        for (i, n) in ["HUD Layout", "Crosshair", "Graphics"].enumerated() { let b = UIButton(type: .system); b.tag = i; b.setTitle(n, for: .normal); b.titleLabel?.font = .systemFont(ofSize: 11, weight: .bold); b.layer.cornerRadius = 7; b.addTarget(self, action: #selector(onEdTab(_:)), for: .touchUpInside); tb.addArrangedSubview(b); editorTabBtns.append(b) }
        let cl = UIButton(type: .system); cl.setTitle("Done", for: .normal); cl.setTitleColor(.black, for: .normal); cl.titleLabel?.font = .systemFont(ofSize: 12, weight: .black); cl.backgroundColor = UIColor(rgb: 0xf59e0b); cl.layer.cornerRadius = 7; cl.translatesAutoresizingMaskIntoConstraints = false; cl.addTarget(self, action: #selector(onCloseEd), for: .touchUpInside)
        editorPanel.addSubview(tb); editorPanel.addSubview(cl)

        edSelLbl.font = .systemFont(ofSize: 12, weight: .black); edSelLbl.textColor = UIColor(rgb: 0xf59e0b)
        edVisBtn.setTitle("Shown", for: .normal); edVisBtn.setTitleColor(.white, for: .normal); edVisBtn.backgroundColor = UIColor(white: 1, alpha: 0.14); edVisBtn.layer.cornerRadius = 6; edVisBtn.titleLabel?.font = .systemFont(ofSize: 11, weight: .bold); edVisBtn.addTarget(self, action: #selector(onVis), for: .touchUpInside)
        let rst = UIButton(type: .system); rst.setTitle("Reset", for: .normal); rst.setTitleColor(.white, for: .normal); rst.backgroundColor = UIColor(rgb: 0xef4444, alpha: 0.6); rst.layer.cornerRadius = 6; rst.titleLabel?.font = .systemFont(ofSize: 11, weight: .bold); rst.addTarget(self, action: #selector(onReset), for: .touchUpInside)
        let lt = UIStackView(arrangedSubviews: [edSelLbl, edVisBtn, rst]); lt.spacing = 6; lt.distribution = .fillEqually
        let ls = UIStackView(arrangedSubviews: [lt, sliderRow(edScaleLbl, 0.5, 1.6, edScaleS, #selector(onHudS)), sliderRow(edOpLbl, 0.25, 1, edOpS, #selector(onHudS))]); ls.axis = .vertical; ls.spacing = 8; ls.translatesAutoresizingMaskIntoConstraints = false; edLayoutP.addSubview(ls)

        let cr = UIStackView(); cr.spacing = 6
        for (i, h) in kCrosshairColors.enumerated() { let b = UIButton(type: .system); b.tag = i; b.backgroundColor = UIColor(hex: h); b.layer.cornerRadius = 11; b.layer.borderColor = UIColor.white.cgColor; b.widthAnchor.constraint(equalToConstant: 22).isActive = true; b.heightAnchor.constraint(equalToConstant: 22).isActive = true; b.addTarget(self, action: #selector(onCol(_:)), for: .touchUpInside); cr.addArrangedSubview(b); edColorBtns.append(b) }
        edDotBtn.setTitle("Dot", for: .normal); edDotBtn.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); edDotBtn.layer.cornerRadius = 6; edDotBtn.addTarget(self, action: #selector(onDot), for: .touchUpInside); cr.addArrangedSubview(edDotBtn)
        edAutoBtn.setTitle("Auto", for: .normal); edAutoBtn.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); edAutoBtn.layer.cornerRadius = 6; edAutoBtn.addTarget(self, action: #selector(onAuto), for: .touchUpInside); cr.addArrangedSubview(edAutoBtn)
        let cs = UIStackView(arrangedSubviews: [cr, sliderRow(edChSzLbl, 4, 18, edChSzS, #selector(onChS)), sliderRow(edChGapLbl, 2, 14, edChGapS, #selector(onChS)), sliderRow(edChThLbl, 1, 4, edChThS, #selector(onChS)), sliderRow(edSensLbl, 0.4, 2.4, edSensS, #selector(onSens))]); cs.axis = .vertical; cs.spacing = 6; cs.translatesAutoresizingMaskIntoConstraints = false; edChP.addSubview(cs)

        let pr = UIStackView(); pr.spacing = 4; pr.distribution = .fillEqually
        for (i, p) in [GraphicsPreset.low, .medium, .high, .ultra].enumerated() { let b = UIButton(type: .system); b.tag = i; b.setTitle(p.rawValue.uppercased(), for: .normal); b.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); b.layer.cornerRadius = 6; b.addTarget(self, action: #selector(onPreset(_:)), for: .touchUpInside); pr.addArrangedSubview(b); edPresetBtns.append(b) }
        edFxBtn.setTitle("FX", for: .normal); edFxBtn.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); edFxBtn.layer.cornerRadius = 6; edFxBtn.addTarget(self, action: #selector(onFx), for: .touchUpInside); pr.addArrangedSubview(edFxBtn)
        let sr = UIStackView(); sr.spacing = 4; sr.distribution = .fillEqually
        for (i, t) in ["OFF", "1K", "2K", "4K"].enumerated() { let b = UIButton(type: .system); b.tag = i; b.setTitle("SH \(t)", for: .normal); b.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); b.layer.cornerRadius = 6; b.addTarget(self, action: #selector(onSh(_:)), for: .touchUpInside); sr.addArrangedSubview(b); edShadowBtns.append(b) }
        let tr = UIStackView(); tr.spacing = 4; tr.distribution = .fillEqually
        for (i, t) in TimeOfDay.allCases.enumerated() { let b = UIButton(type: .system); b.tag = i; b.setTitle(t.label, for: .normal); b.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); b.layer.cornerRadius = 6; b.addTarget(self, action: #selector(onTod(_:)), for: .touchUpInside); tr.addArrangedSubview(b); edTodBtns.append(b) }
        let gm = UIStackView(arrangedSubviews: [pr, sr, tr, sliderRow(edResLbl, 0.5, 1.35, edResS, #selector(onGfxS)), sliderRow(edFovLbl, 65, 100, edFovS, #selector(onGfxS)), sliderRow(edExpLbl, 0.75, 1.4, edExpS, #selector(onGfxS)), sliderRow(edFogLbl, 0, 1.5, edFogS, #selector(onGfxS)), sliderRow(edEnvLbl, 0.4, 1.6, edEnvS, #selector(onGfxS))]); gm.axis = .vertical; gm.spacing = 5; gm.translatesAutoresizingMaskIntoConstraints = false; edGfxP.addSubview(gm)

        for (p, inner) in [(edLayoutP, ls), (edChP, cs), (edGfxP, gm)] {
            p.translatesAutoresizingMaskIntoConstraints = false; editorPanel.addSubview(p)
            NSLayoutConstraint.activate([
                p.leadingAnchor.constraint(equalTo: editorPanel.leadingAnchor, constant: 12), p.trailingAnchor.constraint(equalTo: editorPanel.trailingAnchor, constant: -12),
                p.topAnchor.constraint(equalTo: tb.bottomAnchor, constant: 10), p.bottomAnchor.constraint(equalTo: editorPanel.bottomAnchor, constant: -12),
                inner.leadingAnchor.constraint(equalTo: p.leadingAnchor), inner.trailingAnchor.constraint(equalTo: p.trailingAnchor), inner.topAnchor.constraint(equalTo: p.topAnchor), inner.bottomAnchor.constraint(equalTo: p.bottomAnchor),
            ])
        }
        NSLayoutConstraint.activate([
            editorPanel.centerXAnchor.constraint(equalTo: editorOverlay.centerXAnchor), editorPanel.topAnchor.constraint(equalTo: editorOverlay.safeAreaLayoutGuide.topAnchor, constant: 10), editorPanel.widthAnchor.constraint(equalToConstant: 368),
            tb.leadingAnchor.constraint(equalTo: editorPanel.leadingAnchor, constant: 10), tb.topAnchor.constraint(equalTo: editorPanel.topAnchor, constant: 10), tb.trailingAnchor.constraint(equalTo: cl.leadingAnchor, constant: -8), tb.heightAnchor.constraint(equalToConstant: 30),
            cl.trailingAnchor.constraint(equalTo: editorPanel.trailingAnchor, constant: -10), cl.topAnchor.constraint(equalTo: editorPanel.topAnchor, constant: 10), cl.widthAnchor.constraint(equalToConstant: 58), cl.heightAnchor.constraint(equalToConstant: 30),
        ])
    }

    private func applyHudLayout() {
        let w = view.bounds.width, h = view.bounds.height; guard w > 10 && h > 10 else { return }
        for (id, v) in hudMap {
            let l = hudConfig.el(id); v.center = CGPoint(x: w * l.x / 100, y: h * l.y / 100); v.transform = CGAffineTransform(scaleX: l.scale, y: l.scale)
            v.alpha = l.visible ? l.opacity : (hudEditing ? 0.25 : 0); v.isHidden = !l.visible && !hudEditing
            if hudEditing && id == selHud { v.layer.borderWidth = 2.2; v.layer.borderColor = UIColor(rgb: 0xf59e0b).cgColor }
        }
        crosshairView.config = hudConfig.crosshair; crosshairView.setNeedsDisplay()
    }

    private func refreshEd() {
        for (i, b) in editorTabBtns.enumerated() { b.backgroundColor = i == editorTab ? UIColor(rgb: 0xf59e0b) : UIColor(white: 1, alpha: 0.12); b.setTitleColor(i == editorTab ? .black : .white, for: .normal) }
        edLayoutP.isHidden = editorTab != 0; edChP.isHidden = editorTab != 1; edGfxP.isHidden = editorTab != 2
        let el = hudConfig.el(selHud); edSelLbl.text = selHud.label; edVisBtn.setTitle(el.visible ? "Shown" : "Hidden", for: .normal)
        edScaleS.value = Float(el.scale); edScaleLbl.text = String(format: "Size  %.0f%%", el.scale*100)
        edOpS.value = Float(el.opacity); edOpLbl.text = String(format: "Opacity  %.0f%%", el.opacity*100)
        for (i, b) in edColorBtns.enumerated() { b.layer.borderWidth = kCrosshairColors[i] == hudConfig.crosshair.color ? 2.5 : 0 }
        edDotBtn.backgroundColor = hudConfig.crosshair.dot ? UIColor(rgb: 0xf59e0b) : UIColor(white: 1, alpha: 0.14); edDotBtn.setTitleColor(hudConfig.crosshair.dot ? .black : .white, for: .normal)
        edAutoBtn.backgroundColor = hudConfig.autoFire ? UIColor(rgb: 0xf59e0b) : UIColor(white: 1, alpha: 0.14); edAutoBtn.setTitleColor(hudConfig.autoFire ? .black : .white, for: .normal)
        edChSzS.value = Float(hudConfig.crosshair.size); edChSzLbl.text = String(format: "Size  %.0f", hudConfig.crosshair.size)
        edChGapS.value = Float(hudConfig.crosshair.gap); edChGapLbl.text = String(format: "Gap  %.0f", hudConfig.crosshair.gap)
        edChThS.value = Float(hudConfig.crosshair.thickness); edChThLbl.text = String(format: "Width  %.1f", hudConfig.crosshair.thickness)
        edSensS.value = Float(hudConfig.sensitivity); edSensLbl.text = String(format: "Sens  %.2f", hudConfig.sensitivity)
        let g = hudConfig.graphics
        for (i, p) in [GraphicsPreset.low, .medium, .high, .ultra].enumerated() { let a = g.preset == p; edPresetBtns[i].backgroundColor = a ? UIColor(rgb: 0xf59e0b) : UIColor(white: 1, alpha: 0.12); edPresetBtns[i].setTitleColor(a ? .black : .white, for: .normal) }
        edFxBtn.backgroundColor = g.effects ? UIColor(rgb: 0x34d399) : UIColor(white: 1, alpha: 0.12); edFxBtn.setTitleColor(g.effects ? .black : .white, for: .normal)
        for (i, s) in ShadowQuality.allCases.enumerated() { let a = g.shadows == s; edShadowBtns[i].backgroundColor = a ? UIColor(rgb: 0x38bdf8) : UIColor(white: 1, alpha: 0.12); edShadowBtns[i].setTitleColor(a ? .black : .white, for: .normal) }
        for (i, t) in TimeOfDay.allCases.enumerated() { let a = g.timeOfDay == t; edTodBtns[i].backgroundColor = a ? UIColor(rgb: 0xf59e0b) : UIColor(white: 1, alpha: 0.12); edTodBtns[i].setTitleColor(a ? .black : .white, for: .normal) }
        edResS.value = Float(g.resolutionScale); edResLbl.text = String(format: "Res  %.0f%%", g.resolutionScale*100)
        edFovS.value = Float(g.fov); edFovLbl.text = String(format: "FOV  %.0f°", g.fov)
        edExpS.value = Float(g.exposure); edExpLbl.text = String(format: "Exp  %.2f", g.exposure)
        edFogS.value = Float(g.fogDensity); edFogLbl.text = String(format: "Fog  %.2f", g.fogDensity)
        edEnvS.value = Float(g.envIntensity); edEnvLbl.text = String(format: "Refl  %.2f", g.envIntensity)
    }

    private func updateHud() {
        ctScoreLbl.text = "\(ctScore)"; tScoreLbl.text = "\(tScore)"; timerLbl.text = String(format: "%d:%02d", Int(timerSec)/60, Int(timerSec)%60)
        roundLbl.text = mode == .rounds ? "R\(roundNum)/\(maxRounds)" : "\(kills)/\(targetKills)"
        hpLbl.text = "+\(Int(max(0, ceilf(hp))))"; armorLbl.text = "⛨\(Int(max(0, ceilf(armor))))"
        zoneLbl.text = zoneAt(playerPos.x, playerPos.z); cashLbl.text = "$\(cash)"; roundEndLbl.text = roundResultText
        let s = kWeapons[weaponId]!
        if s.isMelee { ammoLbl.text = "∞"; reserveLbl.text = "" } else { ammoLbl.text = "\(ammoMap[weaponId] ?? 0)"; reserveLbl.text = "/ \(reserveMap[weaponId] ?? 0)" }
        reloadBg.isHidden = !isReloading; if isReloading && s.reloadTime > 0 { reloadFill.frame.size.width = 124 * CGFloat(clampF(1 - reloadTimer/s.reloadTime, 0, 1)) }
        for (id, b) in weaponBtns { let a = id == weaponId; b.backgroundColor = a ? UIColor(rgb: 0xf59e0b, alpha: 0.9) : UIColor(rgb: 0x0b1120, alpha: 0.72); b.setTitleColor(a ? .black : .white, for: .normal); b.layer.borderColor = a ? UIColor(rgb: 0xfef3c7).cgColor : UIColor(white: 1, alpha: 0.16).cgColor }
        radarView.playerX = playerPos.x; radarView.playerZ = playerPos.z; radarView.playerYaw = playerYaw; radarView.blips = enemies.map { ($0.pos.x, $0.pos.z, $0.alive, $0.firingRadarTimer > 0) }; radarView.setNeedsDisplay()
        crosshairView.spreadVisual = CGFloat(spreadVis); crosshairView.hitMarkerAlpha = CGFloat(hitAlpha); crosshairView.hitMarkerHeadshot = hitHS; crosshairView.isHidden = (phase != .playing && phase != .roundEnd) || zoomStage > 0; crosshairView.setNeedsDisplay()
        damageArcView.flash = CGFloat(dmgFlash); damageArcView.angle = CGFloat(dmgAngle); damageArcView.setNeedsDisplay()
        hsBannerLbl.alpha = CGFloat(min(1, hsBanner*1.4))
        crouchBtn.backgroundColor = isCrouching ? UIColor(rgb: 0xf59e0b, alpha: 0.85) : UIColor(rgb: 0x0f172a, alpha: 0.72)
        scopeBtn.backgroundColor = zoomStage > 0 ? UIColor(rgb: 0x38bdf8, alpha: 0.85) : UIColor(rgb: 0x0f172a, alpha: 0.72)
        let now = CACurrentMediaTime(); if killFeed.contains(where: { now - $0.timestamp > 5 }) { killFeed.removeAll { now - $0.timestamp > 5 }; rebuildKillFeed() }
    }
    private func rebuildKillFeed() {
        for v in killFeedStack.arrangedSubviews { killFeedStack.removeArrangedSubview(v); v.removeFromSuperview() }
        for e in killFeed { let l = UILabel(); l.text = "  \(e.killer) [\(kWeapons[e.weapon]?.shortName ?? "")]\(e.headshot ? " ⌖" : "") \(e.victim)  "; l.font = .systemFont(ofSize: 10, weight: .bold); l.textColor = e.isPlayerKill ? UIColor(rgb: 0xfef08a) : .white; l.backgroundColor = UIColor(rgb: 0x0f172a, alpha: 0.75); l.layer.cornerRadius = 4; l.clipsToBounds = true; killFeedStack.addArrangedSubview(l) }
    }
    private func refreshModes() {
        for (m, b) in modeBtns { let a = m == mode; b.backgroundColor = a ? UIColor(rgb: 0xf59e0b, alpha: 0.92) : UIColor(rgb: 0x0b1120, alpha: 0.65); b.setTitleColor(a ? .black : .white, for: .normal); b.layer.borderColor = a ? UIColor(rgb: 0xfef3c7).cgColor : UIColor(white: 1, alpha: 0.25).cgColor }
    }

    // MARK: - Touch & Actions

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if hudEditing {
            guard let t = touches.first else { return }; let p = t.location(in: view); if editorPanel.frame.contains(p) { return }
            for (id, v) in hudMap where v.frame.insetBy(dx: -8, dy: -8).contains(p) { selHud = id; dragHud = id; applyHudLayout(); refreshEd(); return }
            return
        }
        guard phase == .playing else { return }
        for t in touches {
            let p = t.location(in: view)
            if joyTouch == nil && joystickView.frame.insetBy(dx: -24, dy: -24).contains(p) { joyTouch = t; joystickView.updateWithTouchPoint(t.location(in: joystickView)) }
            else if lookTouch == nil && p.x > view.bounds.width * 0.28 { lookTouch = t; lastLook = p }
        }
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if hudEditing, let id = dragHud, let t = touches.first {
            let p = t.location(in: view); var el = hudConfig.el(id); el.x = clampCG(p.x/max(1, view.bounds.width)*100, 5, 95); el.y = clampCG(p.y/max(1, view.bounds.height)*100, 5, 95); hudConfig.setEl(id, el); applyHudLayout(); return
        }
        for t in touches {
            if t == joyTouch { joystickView.updateWithTouchPoint(t.location(in: joystickView)) }
            else if t == lookTouch {
                let p = t.location(in: view), sens = Float(hudConfig.sensitivity)*0.0052*(zoomStage == 2 ? 0.32 : (zoomStage == 1 ? 0.56 : 1))
                playerYaw -= Float(p.x - lastLook.x)*sens; playerPitch = clampF(playerPitch - Float(p.y - lastLook.y)*sens, -1.28, 1.28); lastLook = p
            }
        }
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if hudEditing { if dragHud != nil { dragHud = nil; hudConfig.save() }; return }
        for t in touches { if t == joyTouch { joyTouch = nil; joystickView.reset() }; if t == lookTouch { lookTouch = nil } }
    }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { touchesEnded(touches, with: event) }

    @objc private func onPlay() { startMatch() }
    @objc private func onMode(_ b: UIButton) { mode = GameMode.allCases[b.tag]; refreshModes() }
    @objc private func onPause() { if phase == .playing { setPhase(.paused) } }
    @objc private func onResume() { setPhase(.playing) }
    @objc private func onMenu() { setPhase(.menu) }
    @objc private func onWeaponTap(_ b: UIButton) { selectWeapon(kWeaponOrder[b.tag]) }
    @objc private func onFireDown() { fireHeld = true; if phase == .playing { tryFire() } }
    @objc private func onFireUp() { fireHeld = false }
    @objc private func onReloadTap() { if phase == .playing { startReload() } }
    @objc private func onJumpTap() { if phase == .playing && isGrounded { playerVelY = 7.4; isGrounded = false } }
    @objc private func onCrouchTap() { isCrouching.toggle() }
    @objc private func onScopeTap() {
        let s = kWeapons[weaponId]!; if s.isMelee { return }
        if s.hasScope { zoomStage = (zoomStage+1)%3; scopeView.zoomStage = zoomStage; scopeView.isHidden = zoomStage == 0; scopeView.setNeedsDisplay(); cameraNode.camera?.fieldOfView = zoomStage == 2 ? s.zoomFov2 : (zoomStage == 1 ? s.zoomFov : hudConfig.graphics.fov) }
        else { zoomStage = zoomStage == 0 ? 1 : 0; scopeView.isHidden = true; cameraNode.camera?.fieldOfView = zoomStage == 1 ? s.zoomFov : hudConfig.graphics.fov }
    }
    @objc private func onMute() { audio.muted.toggle(); muteBtn.setImage(UIImage(systemName: audio.muted ? "speaker.slash.fill" : "speaker.wave.2.fill"), for: .normal) }
    @objc private func onOpenHud() { openEd(0) }
    @objc private func onOpenGfx() { openEd(2) }
    private func openEd(_ tab: Int) { if !hudEditing { prevPhase = phase }; hudEditing = true; editorTab = tab; editorOverlay.isHidden = false; hudContainer.isHidden = false; menuOverlay.isHidden = true; pauseOverlay.isHidden = true; applyHudLayout(); refreshEd() }
    @objc private func onCloseEd() { hudEditing = false; editorOverlay.isHidden = true; hudConfig.save(); applyHudLayout(); setPhase(prevPhase) }
    @objc private func onEdTab(_ b: UIButton) { editorTab = b.tag; refreshEd() }
    @objc private func onVis() { var el = hudConfig.el(selHud); el.visible.toggle(); hudConfig.setEl(selHud, el); applyHudLayout(); refreshEd() }
    @objc private func onHudS() { var el = hudConfig.el(selHud); el.scale = CGFloat(edScaleS.value); el.opacity = CGFloat(edOpS.value); hudConfig.setEl(selHud, el); applyHudLayout(); refreshEd() }
    @objc private func onReset() { hudConfig = HudConfig.makeDefault(); applyGraphics(hudConfig.graphics); applyHudLayout(); refreshEd(); hudConfig.save() }
    @objc private func onCol(_ b: UIButton) { hudConfig.crosshair.color = kCrosshairColors[b.tag]; applyHudLayout(); refreshEd() }
    @objc private func onDot() { hudConfig.crosshair.dot.toggle(); applyHudLayout(); refreshEd() }
    @objc private func onAuto() { hudConfig.autoFire.toggle(); refreshEd() }
    @objc private func onChS() { hudConfig.crosshair.size = CGFloat(edChSzS.value); hudConfig.crosshair.gap = CGFloat(edChGapS.value); hudConfig.crosshair.thickness = CGFloat(edChThS.value); applyHudLayout(); refreshEd() }
    @objc private func onSens() { hudConfig.sensitivity = CGFloat(edSensS.value); refreshEd() }
    @objc private func onPreset(_ b: UIButton) { if let g = kGraphicsPresets[[GraphicsPreset.low, .medium, .high, .ultra][b.tag]] { hudConfig.graphics = g; applyGraphics(g); refreshEd(); hudConfig.save() } }
    @objc private func onFx() { hudConfig.graphics.effects.toggle(); hudConfig.graphics.preset = .custom; applyGraphics(hudConfig.graphics); refreshEd(); hudConfig.save() }
    @objc private func onSh(_ b: UIButton) { hudConfig.graphics.shadows = ShadowQuality.allCases[b.tag]; hudConfig.graphics.preset = .custom; applyGraphics(hudConfig.graphics); refreshEd(); hudConfig.save() }
    @objc private func onTod(_ b: UIButton) { hudConfig.graphics.timeOfDay = TimeOfDay.allCases[b.tag]; hudConfig.graphics.preset = .custom; applyGraphics(hudConfig.graphics); refreshEd(); hudConfig.save() }
    @objc private func onGfxS() { var g = hudConfig.graphics; g.preset = .custom; g.resolutionScale = CGFloat(edResS.value); g.fov = CGFloat(edFovS.value); g.exposure = CGFloat(edExpS.value); g.fogDensity = CGFloat(edFogS.value); g.envIntensity = CGFloat(edEnvS.value); hudConfig.graphics = g; applyGraphics(g); refreshEd(); hudConfig.save() }
}
