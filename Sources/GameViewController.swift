import UIKit
import SceneKit
import AVFoundation
import QuartzCore
import AudioToolbox

// MARK: - Core Types & Config (1:1 HTML Parity)

enum WeaponId: String, CaseIterable {
    case ak47, m4a1s, awp, deagle, knife
}

struct WeaponSpec {
    let id: WeaponId
    let name: String
    let shortName: String
    let slotLabel: String
    let isMelee: Bool
    let hasScope: Bool
    let suppressed: Bool
    let automatic: Bool
    let damage: Float
    let headshotMult: Float
    let fireRate: Float
    let magSize: Int
    let reserveAmmo: Int
    let reloadTime: Float
    let baseSpread: Float
    let moveSpread: Float
    let recoilPitch: Float
    let recoilYaw: Float
    let range: Float
    let moveSpeedMult: Float
    let price: Int
    let zoomFov: CGFloat
    let zoomFov2: CGFloat
    let hipPos: SCNVector3
    let adsPos: SCNVector3
}

let kWeaponOrder: [WeaponId] = [.ak47, .m4a1s, .awp, .deagle, .knife]

let kWeapons: [WeaponId: WeaponSpec] = [
    .ak47: WeaponSpec(
        id: .ak47, name: "AK-47", shortName: "AK-47", slotLabel: "1",
        isMelee: false, hasScope: false, suppressed: false, automatic: true,
        damage: 36, headshotMult: 4.0, fireRate: 10.0, magSize: 30, reserveAmmo: 90,
        reloadTime: 2.2, baseSpread: 0.004, moveSpread: 0.048, recoilPitch: 0.022, recoilYaw: 0.011,
        range: 120, moveSpeedMult: 0.94, price: 2700, zoomFov: 56, zoomFov2: 56,
        hipPos: SCNVector3(0.22, -0.21, -0.44), adsPos: SCNVector3(0.0, -0.142, -0.32)
    ),
    .m4a1s: WeaponSpec(
        id: .m4a1s, name: "M4A1-S", shortName: "M4A1-S", slotLabel: "2",
        isMelee: false, hasScope: false, suppressed: true, automatic: true,
        damage: 33, headshotMult: 3.1, fireRate: 10.5, magSize: 25, reserveAmmo: 75,
        reloadTime: 2.0, baseSpread: 0.0025, moveSpread: 0.036, recoilPitch: 0.014, recoilYaw: 0.007,
        range: 120, moveSpeedMult: 0.96, price: 2900, zoomFov: 52, zoomFov2: 52,
        hipPos: SCNVector3(0.21, -0.21, -0.43), adsPos: SCNVector3(0.0, -0.155, -0.31)
    ),
    .awp: WeaponSpec(
        id: .awp, name: "AWP", shortName: "AWP", slotLabel: "3",
        isMelee: false, hasScope: true, suppressed: false, automatic: false,
        damage: 115, headshotMult: 4.0, fireRate: 0.72, magSize: 5, reserveAmmo: 25,
        reloadTime: 2.8, baseSpread: 0.0005, moveSpread: 0.09, recoilPitch: 0.072, recoilYaw: 0.015,
        range: 180, moveSpeedMult: 0.84, price: 4750, zoomFov: 34, zoomFov2: 14,
        hipPos: SCNVector3(0.23, -0.22, -0.46), adsPos: SCNVector3(0.0, -0.16, -0.24)
    ),
    .deagle: WeaponSpec(
        id: .deagle, name: "Desert Eagle", shortName: "DEAGLE", slotLabel: "4",
        isMelee: false, hasScope: false, suppressed: false, automatic: false,
        damage: 54, headshotMult: 3.8, fireRate: 3.5, magSize: 7, reserveAmmo: 35,
        reloadTime: 1.75, baseSpread: 0.005, moveSpread: 0.04, recoilPitch: 0.045, recoilYaw: 0.016,
        range: 95, moveSpeedMult: 1.0, price: 700, zoomFov: 60, zoomFov2: 60,
        hipPos: SCNVector3(0.20, -0.19, -0.38), adsPos: SCNVector3(0.0, -0.118, -0.30)
    ),
    .knife: WeaponSpec(
        id: .knife, name: "Karambit", shortName: "KNIFE", slotLabel: "5",
        isMelee: true, hasScope: false, suppressed: false, automatic: false,
        damage: 65, headshotMult: 1.8, fireRate: 1.8, magSize: 0, reserveAmmo: 0,
        reloadTime: 0, baseSpread: 0, moveSpread: 0, recoilPitch: 0, recoilYaw: 0,
        range: 3.2, moveSpeedMult: 1.12, price: 0, zoomFov: 78, zoomFov2: 78,
        hipPos: SCNVector3(0.22, -0.22, -0.34), adsPos: SCNVector3(0.16, -0.20, -0.32)
    ),
]

enum GameMode: String, CaseIterable {
    case rounds, deathmatch, practice
    var label: String {
        switch self {
        case .rounds: return "Round Match"
        case .deathmatch: return "Deathmatch"
        case .practice: return "Aim Range"
        }
    }
}

enum GamePhase {
    case menu, playing, paused, roundEnd, victory, defeat
}

enum HudElementId: String, CaseIterable, Codable {
    case joystick, fire, scope, reload, jump, crouch, radar, scoreboard, vitals, weapons
    var label: String {
        switch self {
        case .joystick: return "Move Stick"
        case .fire: return "Fire Button"
        case .scope: return "Aim / Scope"
        case .reload: return "Reload"
        case .jump: return "Jump"
        case .crouch: return "Crouch"
        case .radar: return "Radar Map"
        case .scoreboard: return "Scoreboard"
        case .vitals: return "HP & Armor"
        case .weapons: return "Weapons Bar"
        }
    }
}

struct HudElementLayout: Codable {
    var x: CGFloat
    var y: CGFloat
    var scale: CGFloat
    var opacity: CGFloat
    var visible: Bool
}

struct CrosshairConfig: Codable {
    var color: String
    var size: CGFloat
    var gap: CGFloat
    var thickness: CGFloat
    var dot: Bool
    var dynamic: Bool
}

enum GraphicsPreset: String, Codable, CaseIterable {
    case low, medium, high, ultra, custom
}

enum ShadowQuality: String, Codable, CaseIterable {
    case off, low, high, ultra
    var mapSize: CGFloat {
        switch self {
        case .off: return 0
        case .low: return 1024
        case .high: return 2048
        case .ultra: return 4096
        }
    }
}

enum TimeOfDay: String, Codable, CaseIterable {
    case midday, afternoon, golden
    var label: String {
        switch self {
        case .midday: return "Noon"
        case .afternoon: return "Afternoon"
        case .golden: return "Golden"
        }
    }
}

struct GraphicsConfig: Codable {
    var preset: GraphicsPreset
    var resolutionScale: CGFloat
    var shadows: ShadowQuality
    var fov: CGFloat
    var exposure: CGFloat
    var fogDensity: CGFloat
    var envIntensity: CGFloat
    var effects: Bool
    var timeOfDay: TimeOfDay
}

let kGraphicsPresets: [GraphicsPreset: GraphicsConfig] = [
    .low: GraphicsConfig(preset: .low, resolutionScale: 0.75, shadows: .off, fov: 75, exposure: 0.95, fogDensity: 0.85, envIntensity: 0.65, effects: false, timeOfDay: .midday),
    .medium: GraphicsConfig(preset: .medium, resolutionScale: 1.0, shadows: .low, fov: 78, exposure: 1.0, fogDensity: 0.6, envIntensity: 0.95, effects: true, timeOfDay: .afternoon),
    .high: GraphicsConfig(preset: .high, resolutionScale: 1.15, shadows: .high, fov: 80, exposure: 1.02, fogDensity: 0.48, envIntensity: 1.15, effects: true, timeOfDay: .afternoon),
    .ultra: GraphicsConfig(preset: .ultra, resolutionScale: 1.35, shadows: .ultra, fov: 82, exposure: 1.05, fogDensity: 0.38, envIntensity: 1.35, effects: true, timeOfDay: .golden),
]

let kCrosshairColors: [String] = ["#5eead4", "#4ade80", "#facc15", "#f87171", "#f8fafc", "#c084fc"]

struct HudConfig: Codable {
    var layout: [String: HudElementLayout]
    var crosshair: CrosshairConfig
    var sensitivity: CGFloat
    var autoFire: Bool
    var graphics: GraphicsConfig

    static let storageKey = "sandstrike_ios_hud_v2"

    static func makeDefault() -> HudConfig {
        return HudConfig(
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
            sensitivity: 1.0,
            autoFire: false,
            graphics: kGraphicsPresets[.high]!
        )
    }

    static func load() -> HudConfig {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              var decoded = try? JSONDecoder().decode(HudConfig.self, from: data) else {
            return makeDefault()
        }
        let def = makeDefault()
        for id in HudElementId.allCases {
            if decoded.layout[id.rawValue] == nil {
                decoded.layout[id.rawValue] = def.layout[id.rawValue]
            }
        }
        return decoded
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: HudConfig.storageKey)
        }
    }

    func el(_ id: HudElementId) -> HudElementLayout {
        return layout[id.rawValue] ?? HudConfig.makeDefault().layout[id.rawValue]!
    }

    mutating func setEl(_ id: HudElementId, _ v: HudElementLayout) {
        layout[id.rawValue] = v
    }
}

struct ColliderAABB {
    let minX: Float
    let maxX: Float
    let minY: Float
    let maxY: Float
    let minZ: Float
    let maxZ: Float
    let radar: Bool
    let isCrate: Bool
}

struct RampSurface {
    let minX: Float
    let maxX: Float
    let minZ: Float
    let maxZ: Float
    let startY: Float
    let endY: Float
}

struct KillFeedEntry {
    let id: Int
    let killer: String
    let victim: String
    let weapon: WeaponId
    let headshot: Bool
    let isPlayerKill: Bool
    let timestamp: TimeInterval
}

enum EnemyArchetype: CaseIterable {
    case eliteCrew, phoenix, guerrilla
}

final class EnemyEntity {
    let id: Int
    let name: String
    let archetype: EnemyArchetype
    let root: SCNNode
    let bodyPivot: SCNNode
    let headNode: SCNNode
    let torsoNode: SCNNode
    let leftHip: SCNNode
    let leftKnee: SCNNode
    let rightHip: SCNNode
    let rightKnee: SCNNode
    let gunNode: SCNNode
    let muzzleFlash: SCNNode
    let hpBg: SCNNode
    let hpFill: SCNNode

    var pos: SCNVector3
    var yaw: Float = 0
    var hp: Float = 100
    let maxHp: Float = 100
    var alive: Bool = true
    var deathTimer: Float = 0
    var waypointIdx: Int = 0
    var walkCycle: Float = 0
    var fireCooldown: Float = 1.2
    var flashTimer: Float = 0
    var hitFlashTimer: Float = 0
    var firingRadarTimer: Float = 0
    var baseTorsoColor: UIColor

    init(id: Int, name: String, archetype: EnemyArchetype, root: SCNNode, bodyPivot: SCNNode,
         headNode: SCNNode, torsoNode: SCNNode, leftHip: SCNNode, leftKnee: SCNNode,
         rightHip: SCNNode, rightKnee: SCNNode, gunNode: SCNNode, muzzleFlash: SCNNode,
         hpBg: SCNNode, hpFill: SCNNode, pos: SCNVector3, baseTorsoColor: UIColor) {
        self.id = id
        self.name = name
        self.archetype = archetype
        self.root = root
        self.bodyPivot = bodyPivot
        self.headNode = headNode
        self.torsoNode = torsoNode
        self.leftHip = leftHip
        self.leftKnee = leftKnee
        self.rightHip = rightHip
        self.rightKnee = rightKnee
        self.gunNode = gunNode
        self.muzzleFlash = muzzleFlash
        self.hpBg = hpBg
        self.hpFill = hpFill
        self.pos = pos
        self.baseTorsoColor = baseTorsoColor
    }
}

final class TracerFX {
    let node: SCNNode
    var life: Float
    let maxLife: Float
    init(node: SCNNode, life: Float) {
        self.node = node
        self.life = life
        self.maxLife = life
    }
}

final class ParticleFX {
    let node: SCNNode
    var vel: SCNVector3
    var life: Float
    let maxLife: Float
    let gravity: Float
    init(node: SCNNode, vel: SCNVector3, life: Float, gravity: Float) {
        self.node = node
        self.vel = vel
        self.life = life
        self.maxLife = life
        self.gravity = gravity
    }
}

// MARK: - Math & Scene Helpers

extension UIColor {
    convenience init(hex: String, alpha: CGFloat = 1.0) {
        let s = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var n: UInt64 = 0
        Scanner(string: s).scanHexInt64(&n)
        let r = CGFloat((n >> 16) & 0xFF) / 255.0
        let g = CGFloat((n >> 8) & 0xFF) / 255.0
        let b = CGFloat(n & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }

    convenience init(rgb: Int, alpha: CGFloat = 1.0) {
        let r = CGFloat((rgb >> 16) & 0xFF) / 255.0
        let g = CGFloat((rgb >> 8) & 0xFF) / 255.0
        let b = CGFloat(rgb & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}

func clampF(_ v: Float, _ lo: Float, _ hi: Float) -> Float { return min(hi, max(lo, v)) }
func clampCG(_ v: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat { return min(hi, max(lo, v)) }
func lerpF(_ a: Float, _ b: Float, _ t: Float) -> Float { return a + (b - a) * t }

func vecLen(_ v: SCNVector3) -> Float { return sqrtf(v.x * v.x + v.y * v.y + v.z * v.z) }
func vecSub(_ a: SCNVector3, _ b: SCNVector3) -> SCNVector3 { return SCNVector3(a.x - b.x, a.y - b.y, a.z - b.z) }
func vecAdd(_ a: SCNVector3, _ b: SCNVector3) -> SCNVector3 { return SCNVector3(a.x + b.x, a.y + b.y, a.z + b.z) }
func vecMul(_ a: SCNVector3, _ s: Float) -> SCNVector3 { return SCNVector3(a.x * s, a.y * s, a.z * s) }
func vecDot(_ a: SCNVector3, _ b: SCNVector3) -> Float { return a.x * b.x + a.y * b.y + a.z * b.z }
func vecNorm(_ v: SCNVector3) -> SCNVector3 {
    let l = vecLen(v)
    return l > 0.0001 ? SCNVector3(v.x / l, v.y / l, v.z / l) : SCNVector3(0, 0, -1)
}

func makeMat(_ color: UIColor, rough: CGFloat = 0.72, metal: CGFloat = 0.05) -> SCNMaterial {
    let m = SCNMaterial()
    m.lightingModel = .physicallyBased
    m.diffuse.contents = color
    m.roughness.contents = rough
    m.metalness.contents = metal
    return m
}

func makeBasicMat(_ color: UIColor, doubleSided: Bool = false) -> SCNMaterial {
    let m = SCNMaterial()
    m.lightingModel = .constant
    m.diffuse.contents = color
    m.isDoubleSided = doubleSided
    return m
}

func makePBR(diff: UIImage, norm: UIImage?, rough: UIImage?, roughVal: CGFloat = 1.0, metal: CGFloat = 0.02, repeatS: Float = 1, repeatT: Float = 1) -> SCNMaterial {
    let m = SCNMaterial()
    m.lightingModel = .physicallyBased
    m.diffuse.contents = diff
    m.diffuse.wrapS = .repeat
    m.diffuse.wrapT = .repeat
    m.diffuse.contentsTransform = SCNMatrix4MakeScale(repeatS, repeatT, 1)
    if let n = norm {
        m.normal.contents = n
        m.normal.wrapS = .repeat
        m.normal.wrapT = .repeat
        m.normal.contentsTransform = SCNMatrix4MakeScale(repeatS, repeatT, 1)
        m.normal.intensity = 0.9
    }
    if let r = rough {
        m.roughness.contents = r
        m.roughness.wrapS = .repeat
        m.roughness.wrapT = .repeat
        m.roughness.contentsTransform = SCNMatrix4MakeScale(repeatS, repeatT, 1)
    } else {
        m.roughness.contents = roughVal
    }
    m.metalness.contents = metal
    return m
}

func boxNode(_ w: CGFloat, _ h: CGFloat, _ d: CGFloat, _ mat: SCNMaterial, chamfer: CGFloat = 0) -> SCNNode {
    let g = SCNBox(width: w, height: h, length: d, chamferRadius: chamfer)
    g.materials = [mat]
    return SCNNode(geometry: g)
}

func cylNode(_ r: CGFloat, _ h: CGFloat, _ mat: SCNMaterial, segs: Int = 16) -> SCNNode {
    let g = SCNCylinder(radius: r, height: h)
    g.radialSegmentCount = segs
    g.materials = [mat]
    return SCNNode(geometry: g)
}

func coneNode(_ topR: CGFloat, _ botR: CGFloat, _ h: CGFloat, _ mat: SCNMaterial, segs: Int = 16) -> SCNNode {
    let g = SCNCone(topRadius: topR, bottomRadius: botR, height: h)
    g.radialSegmentCount = segs
    g.materials = [mat]
    return SCNNode(geometry: g)
}

func capNode(_ r: CGFloat, _ h: CGFloat, _ mat: SCNMaterial) -> SCNNode {
    let g = SCNCapsule(capRadius: r, height: h)
    g.materials = [mat]
    return SCNNode(geometry: g)
}

func sphereNode(_ r: CGFloat, _ mat: SCNMaterial, segs: Int = 16) -> SCNNode {
    let g = SCNSphere(radius: r)
    g.segmentCount = segs
    g.materials = [mat]
    return SCNNode(geometry: g)
}

func torusNode(_ ringR: CGFloat, _ pipeR: CGFloat, _ mat: SCNMaterial, ringSegs: Int = 20) -> SCNNode {
    let g = SCNTorus(ringRadius: ringR, pipeRadius: pipeR)
    g.ringSegmentCount = ringSegs
    g.pipeSegmentCount = 8
    g.materials = [mat]
    return SCNNode(geometry: g)
}

func planeNode(_ w: CGFloat, _ h: CGFloat, _ mat: SCNMaterial) -> SCNNode {
    let g = SCNPlane(width: w, height: h)
    g.materials = [mat]
    return SCNNode(geometry: g)
}

// MARK: - Procedural Audio Engine

final class ProceduralAudio {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
    var muted: Bool = false

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        try? engine.start()
    }

    private func playSamples(_ dur: Float, _ gen: (Float, Float) -> Float) {
        if muted { return }
        if !engine.isRunning { try? engine.start() }
        let sr: Float = 44100
        let count = AVAudioFrameCount(max(64, Int(sr * dur)))
        guard let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count),
              let ch = buf.floatChannelData?[0] else { return }
        buf.frameLength = count
        for i in 0..<Int(count) {
            let t = Float(i) / sr
            let p = Float(i) / Float(count)
            ch[i] = clampF(gen(t, p), -0.95, 0.95)
        }
        player.scheduleBuffer(buf, completionHandler: nil)
        if !player.isPlaying { player.play() }
    }

    func playShot(_ weapon: WeaponId) {
        switch weapon {
        case .ak47:
            playSamples(0.16) { t, p in
                let env = expf(-p * 11)
                let noise = Float.random(in: -1...1) * 0.65
                let body = sinf(2 * .pi * lerpF(180, 58, p) * t) * 0.55
                return (noise + body) * env * 0.62
            }
        case .m4a1s:
            playSamples(0.11) { t, p in
                let env = expf(-p * 14)
                let noise = Float.random(in: -1...1) * 0.35
                let thump = sinf(2 * .pi * lerpF(310, 120, p) * t) * 0.3
                return (noise + thump) * env * 0.45
            }
        case .awp:
            playSamples(0.36) { t, p in
                let env = expf(-p * 6.5)
                let crack = Float.random(in: -1...1) * 0.85 * expf(-p * 12)
                let boom = sinf(2 * .pi * lerpF(140, 36, p) * t) * 0.78
                return (crack + boom) * env * 0.85
            }
        case .deagle:
            playSamples(0.20) { t, p in
                let env = expf(-p * 9.5)
                let noise = Float.random(in: -1...1) * 0.72
                let punch = sinf(2 * .pi * lerpF(240, 72, p) * t) * 0.58
                return (noise + punch) * env * 0.68
            }
        case .knife:
            playSamples(0.12) { _, p in
                let env = sinf(p * .pi)
                return Float.random(in: -1...1) * env * 0.28
            }
        }
    }

    func playHit(headshot: Bool) {
        if headshot {
            playSamples(0.14) { t, p in
                let env = expf(-p * 10)
                return (sinf(2 * .pi * 1650 * t) * 0.45 + sinf(2 * .pi * 2480 * t) * 0.3) * env
            }
        } else {
            playSamples(0.06) { t, p in
                sinf(2 * .pi * 760 * t) * expf(-p * 18) * 0.26
            }
        }
    }

    func playReload() {
        playSamples(0.14) { t, p in
            let click1 = p < 0.2 ? sinf(2 * .pi * 520 * t) * expf(-p * 30) : 0
            let click2 = (p > 0.6 && p < 0.85) ? sinf(2 * .pi * 880 * t) * expf(-(p - 0.6) * 26) : 0
            return (click1 + click2) * 0.32
        }
    }

    func playStep() {
        playSamples(0.06) { _, p in
            Float.random(in: -1...1) * expf(-p * 24) * 0.14
        }
    }
}

// MARK: - Procedural PBR Textures (Diffuse + Sobel Normal + Roughness + Sky)

struct ProceduralTextures {
    let sandDiff: UIImage
    let sandNorm: UIImage
    let sandRough: UIImage
    let wallDiff: UIImage
    let wallNorm: UIImage
    let wallRough: UIImage
    let crateDiff: UIImage
    let crateNorm: UIImage
    let crateRough: UIImage
    let doorDiff: UIImage
    let doorRough: UIImage
    let walnutDiff: UIImage
    let muzzleFlash: UIImage
    let bombsiteA: UIImage
    let bombsiteB: UIImage
    let aoBox: UIImage
    let aoRadial: UIImage
    let facePlain: UIImage
    let faceMask: UIImage

    private static func makeCanvas(_ size: Int, _ draw: (CGContext, CGFloat) -> Void) -> UIImage {
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1.0
        let r = UIGraphicsImageRenderer(size: CGSize(width: size, height: size), format: fmt)
        return r.image { ctx in
            draw(ctx.cgContext, CGFloat(size))
        }
    }

    private static func makeNormalAndRough(from image: UIImage, strength: Float, minR: Float, maxR: Float) -> (UIImage, UIImage) {
        let size = 128
        let total = size * size
        var gray = [Float](repeating: 0.5, count: total)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        var rgba = [UInt8](repeating: 0, count: total * 4)
        if let cg = image.cgImage,
           let ctx = CGContext(data: &rgba, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4, space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) {
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: size, height: size))
            for i in 0..<total {
                let r = Float(rgba[i * 4]) / 255.0
                let g = Float(rgba[i * 4 + 1]) / 255.0
                let b = Float(rgba[i * 4 + 2]) / 255.0
                gray[i] = 0.299 * r + 0.587 * g + 0.114 * b
            }
        }
        var normBuf = [UInt8](repeating: 255, count: total * 4)
        var roughBuf = [UInt8](repeating: 255, count: total * 4)
        for y in 0..<size {
            let ym = (y - 1 + size) % size
            let yp = (y + 1) % size
            for x in 0..<size {
                let xm = (x - 1 + size) % size
                let xp = (x + 1) % size
                let dx = (gray[y * size + xp] - gray[y * size + xm]) * strength
                let dy = (gray[yp * size + x] - gray[ym * size + x]) * strength
                var nx = -dx
                var ny = -dy
                var nz: Float = 1.0
                let inv = 1.0 / sqrtf(nx * nx + ny * ny + nz * nz)
                nx *= inv; ny *= inv; nz *= inv
                let idx = (y * size + x) * 4
                normBuf[idx] = UInt8(clampF((nx * 0.5 + 0.5) * 255, 0, 255))
                normBuf[idx + 1] = UInt8(clampF((ny * 0.5 + 0.5) * 255, 0, 255))
                normBuf[idx + 2] = UInt8(clampF((nz * 0.5 + 0.5) * 255, 0, 255))
                normBuf[idx + 3] = 255

                let rv = clampF(lerpF(maxR, minR, gray[y * size + x]) * 255, 0, 255)
                let rb = UInt8(rv)
                roughBuf[idx] = rb; roughBuf[idx + 1] = rb; roughBuf[idx + 2] = rb; roughBuf[idx + 3] = 255
            }
        }
        func imgFromBytes(_ bytes: [UInt8]) -> UIImage {
            var copy = bytes
            guard let ctx = CGContext(data: &copy, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4, space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
                  let cg = ctx.makeImage() else { return image }
            return UIImage(cgImage: cg)
        }
        return (imgFromBytes(normBuf), imgFromBytes(roughBuf))
    }

    static func generateSkyImage(for tod: TimeOfDay) -> UIImage {
        let w = 512, h = 256
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1.0
        return UIGraphicsImageRenderer(size: CGSize(width: w, height: h), format: fmt).image { rc in
            let ctx = rc.cgContext
            let colors: [CGColor]
            switch tod {
            case .midday:
                colors = [UIColor(rgb: 0x1e5ca6).cgColor, UIColor(rgb: 0x5ea3dc).cgColor, UIColor(rgb: 0xcfe2ef).cgColor, UIColor(rgb: 0xcbb086).cgColor, UIColor(rgb: 0x8f7149).cgColor]
            case .afternoon:
                colors = [UIColor(rgb: 0x1e4d88).cgColor, UIColor(rgb: 0x5b94cc).cgColor, UIColor(rgb: 0xead8be).cgColor, UIColor(rgb: 0xcda876).cgColor, UIColor(rgb: 0x82623c).cgColor]
            case .golden:
                colors = [UIColor(rgb: 0x1d3560).cgColor, UIColor(rgb: 0x6f739a).cgColor, UIColor(rgb: 0xf4b678).cgColor, UIColor(rgb: 0xc68852).cgColor, UIColor(rgb: 0x6d4a2a).cgColor]
            }
            let locs: [CGFloat] = [0.0, 0.28, 0.50, 0.62, 1.0]
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: locs) {
                ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: h), options: [])
            }
            // Sun disc glow
            let sunX: CGFloat = tod == .golden ? 350 : (tod == .afternoon ? 330 : 280)
            let sunY: CGFloat = tod == .golden ? 112 : (tod == .afternoon ? 82 : 44)
            let sunCols = [UIColor(white: 1.0, alpha: 0.95).cgColor, UIColor(rgb: 0xffe4ad, alpha: 0.45).cgColor, UIColor(rgb: 0xffe4ad, alpha: 0.0).cgColor] as CFArray
            if let sg = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: sunCols, locations: [0, 0.25, 1]) {
                ctx.drawRadialGradient(sg, startCenter: CGPoint(x: sunX, y: sunY), startRadius: 2, endCenter: CGPoint(x: sunX, y: sunY), endRadius: 56, options: [])
            }
        }
    }

    static func generate() -> ProceduralTextures {
        let sandDiff = makeCanvas(256) { ctx, s in
            ctx.setFillColor(UIColor(rgb: 0xd0b082).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
            for _ in 0..<2400 {
                let x = CGFloat.random(in: 0..<s), y = CGFloat.random(in: 0..<s)
                let a = CGFloat.random(in: 0.04...0.16)
                let col = Bool.random() ? UIColor(rgb: 0x8f6b3e, alpha: a) : UIColor(rgb: 0xf4e1be, alpha: a)
                ctx.setFillColor(col.cgColor)
                ctx.fill(CGRect(x: x, y: y, width: CGFloat.random(in: 1...3), height: CGFloat.random(in: 1...2)))
            }
            // Subtle desert cobblestones
            ctx.setStrokeColor(UIColor(rgb: 0x8d6c43, alpha: 0.22).cgColor)
            ctx.setLineWidth(1.5)
            for row in 0..<8 {
                let y = CGFloat(row) * 32
                ctx.stroke(CGRect(x: 0, y: y, width: s, height: 32))
                let off: CGFloat = row % 2 == 0 ? 0 : 16
                for col in 0..<8 {
                    ctx.move(to: CGPoint(x: CGFloat(col) * 32 + off, y: y))
                    ctx.addLine(to: CGPoint(x: CGFloat(col) * 32 + off, y: y + 32))
                }
                ctx.strokePath()
            }
        }
        let (sandNorm, sandRough) = makeNormalAndRough(from: sandDiff, strength: 2.2, minR: 0.78, maxR: 0.98)

        let wallDiff = makeCanvas(256) { ctx, s in
            ctx.setFillColor(UIColor(rgb: 0xd8bf97).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
            // Terracotta stripes
            ctx.setFillColor(UIColor(rgb: 0xb06c48, alpha: 0.42).cgColor)
            ctx.fill(CGRect(x: 0, y: 28, width: s, height: 14))
            ctx.fill(CGRect(x: 0, y: s - 46, width: s, height: 46))
            // Sandstone block lines
            ctx.setStrokeColor(UIColor(rgb: 0x7e5f3d, alpha: 0.35).cgColor)
            ctx.setLineWidth(2)
            for row in 0..<8 {
                let y = CGFloat(row) * 32
                ctx.move(to: CGPoint(x: 0, y: y)); ctx.addLine(to: CGPoint(x: s, y: y))
                let off: CGFloat = row % 2 == 0 ? 0 : 32
                for col in 0..<4 {
                    let x = (CGFloat(col) * 64 + off).truncatingRemainder(dividingBy: s)
                    ctx.move(to: CGPoint(x: x, y: y)); ctx.addLine(to: CGPoint(x: x, y: y + 32))
                }
            }
            ctx.strokePath()
            for _ in 0..<1800 {
                let x = CGFloat.random(in: 0..<s), y = CGFloat.random(in: 0..<s)
                ctx.setFillColor(UIColor(rgb: 0x6f5134, alpha: CGFloat.random(in: 0.03...0.11)).cgColor)
                ctx.fill(CGRect(x: x, y: y, width: 2, height: 2))
            }
        }
        let (wallNorm, wallRough) = makeNormalAndRough(from: wallDiff, strength: 3.0, minR: 0.72, maxR: 0.96)

        let crateDiff = makeCanvas(256) { ctx, s in
            ctx.setFillColor(UIColor(rgb: 0x9b7245).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
            for i in 0..<8 {
                let y = CGFloat(i) * (s / 8)
                ctx.setFillColor(UIColor(rgb: i % 2 == 0 ? 0x8d653b : 0xa57b4e, alpha: 0.5).cgColor)
                ctx.fill(CGRect(x: 0, y: y, width: s, height: s / 8 - 2))
            }
            // Diagonal wooden brace
            ctx.setStrokeColor(UIColor(rgb: 0x734e2a).cgColor)
            ctx.setLineWidth(24)
            ctx.move(to: CGPoint(x: 20, y: 20)); ctx.addLine(to: CGPoint(x: s - 20, y: s - 20))
            ctx.strokePath()
            // Border frame
            ctx.setStrokeColor(UIColor(rgb: 0x5c3c20).cgColor)
            ctx.setLineWidth(28)
            ctx.stroke(CGRect(x: 14, y: 14, width: s - 28, height: s - 28))
            // Nails
            ctx.setFillColor(UIColor(rgb: 0x262626).cgColor)
            for p in [CGPoint(x: 20, y: 20), CGPoint(x: s - 20, y: 20), CGPoint(x: 20, y: s - 20), CGPoint(x: s - 20, y: s - 20)] {
                ctx.fillEllipse(in: CGRect(x: p.x - 4, y: p.y - 4, width: 8, height: 8))
            }
            // Stencil markings
            let attrs: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 18), .foregroundColor: UIColor(rgb: 0x3b2613, alpha: 0.72)]
            ("▲ UP" as NSString).draw(at: CGPoint(x: 34, y: 32), withAttributes: attrs)
            ("D-02" as NSString).draw(at: CGPoint(x: s - 82, y: s - 56), withAttributes: attrs)
        }
        let (crateNorm, crateRough) = makeNormalAndRough(from: crateDiff, strength: 3.4, minR: 0.65, maxR: 0.94)

        let doorDiff = makeCanvas(256) { ctx, s in
            ctx.setFillColor(UIColor(rgb: 0x4b5358).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
            ctx.setStrokeColor(UIColor(rgb: 0x2e3438).cgColor)
            ctx.setLineWidth(14)
            ctx.stroke(CGRect(x: 7, y: 7, width: s - 14, height: s - 14))
            ctx.setFillColor(UIColor(rgb: 0x3c4347).cgColor)
            ctx.fill(CGRect(x: 24, y: 24, width: s - 48, height: 90))
            ctx.fill(CGRect(x: 24, y: 136, width: s - 48, height: 96))
            // Rivets
            ctx.setFillColor(UIColor(rgb: 0x737d82).cgColor)
            for i in 0..<6 {
                let y = CGFloat(i) * 42 + 22
                ctx.fillEllipse(in: CGRect(x: 12, y: y, width: 7, height: 7))
                ctx.fillEllipse(in: CGRect(x: s - 19, y: y, width: 7, height: 7))
            }
            for _ in 0..<600 {
                ctx.setFillColor(UIColor(rgb: 0x705030, alpha: CGFloat.random(in: 0.03...0.10)).cgColor)
                ctx.fill(CGRect(x: CGFloat.random(in: 0..<s), y: CGFloat.random(in: 0..<s), width: 3, height: 3))
            }
        }
        let (_, doorRough) = makeNormalAndRough(from: doorDiff, strength: 2.0, minR: 0.35, maxR: 0.72)

        let walnutDiff = makeCanvas(128) { ctx, s in
            ctx.setFillColor(UIColor(rgb: 0x6b3e1f).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
            for i in 0..<24 {
                ctx.setFillColor(UIColor(rgb: i % 2 == 0 ? 0x522d14 : 0x824f2a, alpha: 0.35).cgColor)
                ctx.fill(CGRect(x: 0, y: CGFloat(i) * (s / 24), width: s, height: 3))
            }
        }

        let muzzleFlash = makeCanvas(128) { ctx, s in
            let c = CGPoint(x: s / 2, y: s / 2)
            let cols = [UIColor.white.cgColor, UIColor(rgb: 0xffd26a, alpha: 0.9).cgColor, UIColor(rgb: 0xff7b20, alpha: 0.0).cgColor] as CFArray
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cols, locations: [0, 0.35, 1]) {
                ctx.drawRadialGradient(g, startCenter: c, startRadius: 2, endCenter: c, endRadius: s * 0.45, options: [])
            }
            ctx.translateBy(x: c.x, y: c.y)
            ctx.setFillColor(UIColor(rgb: 0xfff3c4, alpha: 0.95).cgColor)
            for i in 0..<6 {
                ctx.saveGState()
                ctx.rotate(by: CGFloat(i) * (.pi / 3))
                let path = UIBezierPath()
                path.move(to: CGPoint(x: 0, y: -s * 0.48))
                path.addLine(to: CGPoint(x: 8, y: 0))
                path.addLine(to: CGPoint(x: -8, y: 0))
                path.close()
                ctx.addPath(path.cgPath)
                ctx.fillPath()
                ctx.restoreGState()
            }
        }

        func makeDecal(_ letter: String) -> UIImage {
            return makeCanvas(256) { ctx, s in
                ctx.setStrokeColor(UIColor(rgb: 0xd93a2b, alpha: 0.85).cgColor)
                ctx.setLineWidth(18)
                ctx.stroke(CGRect(x: 22, y: 22, width: s - 44, height: s - 44))
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 144, weight: .black),
                    .foregroundColor: UIColor(rgb: 0xd93a2b, alpha: 0.88)
                ]
                let ns = letter as NSString
                let sz = ns.size(withAttributes: attrs)
                ns.draw(at: CGPoint(x: (s - sz.width) / 2, y: (s - sz.height) / 2), withAttributes: attrs)
            }
        }

        let aoBox = makeCanvas(128) { ctx, s in
            let pad: CGFloat = 20
            ctx.setFillColor(UIColor(white: 0, alpha: 0.65).cgColor)
            ctx.fill(CGRect(x: pad, y: pad, width: s - pad * 2, height: s - pad * 2))
            ctx.setStrokeColor(UIColor(white: 0, alpha: 0.25).cgColor)
            ctx.setLineWidth(16)
            ctx.stroke(CGRect(x: pad, y: pad, width: s - pad * 2, height: s - pad * 2))
        }

        let aoRadial = makeCanvas(128) { ctx, s in
            let c = CGPoint(x: s / 2, y: s / 2)
            let cols = [UIColor(white: 0, alpha: 0.72).cgColor, UIColor(white: 0, alpha: 0.35).cgColor, UIColor(white: 0, alpha: 0.0).cgColor] as CFArray
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cols, locations: [0, 0.55, 1]) {
                ctx.drawRadialGradient(g, startCenter: c, startRadius: 4, endCenter: c, endRadius: s * 0.48, options: [])
            }
        }

        let facePlain = makeCanvas(128) { ctx, s in
            ctx.setFillColor(UIColor(rgb: 0xc89570).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
            // Brows & eyes
            ctx.setFillColor(UIColor(rgb: 0x2b1d14).cgColor)
            ctx.fill(CGRect(x: 34, y: 40, width: 22, height: 6))
            ctx.fill(CGRect(x: 72, y: 40, width: 22, height: 6))
            ctx.setFillColor(UIColor.white.cgColor)
            ctx.fillEllipse(in: CGRect(x: 37, y: 50, width: 16, height: 10))
            ctx.fillEllipse(in: CGRect(x: 75, y: 50, width: 16, height: 10))
            ctx.setFillColor(UIColor(rgb: 0x1d1612).cgColor)
            ctx.fillEllipse(in: CGRect(x: 42, y: 51, width: 7, height: 8))
            ctx.fillEllipse(in: CGRect(x: 80, y: 51, width: 7, height: 8))
            // Stubble & mouth
            ctx.setFillColor(UIColor(rgb: 0x5c4230, alpha: 0.35).cgColor)
            ctx.fill(CGRect(x: 30, y: 78, width: 68, height: 34))
            ctx.setFillColor(UIColor(rgb: 0x6b3a2e).cgColor)
            ctx.fill(CGRect(x: 48, y: 88, width: 32, height: 6))
        }

        let faceMask = makeCanvas(128) { ctx, s in
            ctx.setFillColor(UIColor(rgb: 0x26282a).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
            // Subtle knit ribs
            ctx.setStrokeColor(UIColor(white: 1, alpha: 0.05).cgColor)
            ctx.setLineWidth(2)
            for i in stride(from: 0, to: Int(s), by: 8) {
                ctx.move(to: CGPoint(x: i, y: 0)); ctx.addLine(to: CGPoint(x: i, y: Int(s)))
            }
            ctx.strokePath()
            // Oval eye slit
            ctx.setFillColor(UIColor(rgb: 0xc89570).cgColor)
            ctx.fillEllipse(in: CGRect(x: 24, y: 40, width: 80, height: 28))
            ctx.setFillColor(UIColor.white.cgColor)
            ctx.fillEllipse(in: CGRect(x: 36, y: 49, width: 16, height: 10))
            ctx.fillEllipse(in: CGRect(x: 76, y: 49, width: 16, height: 10))
            ctx.setFillColor(UIColor(rgb: 0x1b1512).cgColor)
            ctx.fillEllipse(in: CGRect(x: 41, y: 50, width: 7, height: 8))
            ctx.fillEllipse(in: CGRect(x: 81, y: 50, width: 7, height: 8))
        }

        return ProceduralTextures(
            sandDiff: sandDiff, sandNorm: sandNorm, sandRough: sandRough,
            wallDiff: wallDiff, wallNorm: wallNorm, wallRough: wallRough,
            crateDiff: crateDiff, crateNorm: crateNorm, crateRough: crateRough,
            doorDiff: doorDiff, doorRough: doorRough, walnutDiff: walnutDiff,
            muzzleFlash: muzzleFlash,
            bombsiteA: makeDecal("A"), bombsiteB: makeDecal("B"),
            aoBox: aoBox, aoRadial: aoRadial,
            facePlain: facePlain, faceMask: faceMask
        )
    }
}

// MARK: - Custom HUD Overlay Views

final class CrosshairView: UIView {
    var config = CrosshairConfig(color: "#5eead4", size: 8, gap: 5, thickness: 2, dot: true, dynamic: true)
    var spreadVisual: CGFloat = 0
    var hitMarkerAlpha: CGFloat = 0
    var hitMarkerHeadshot: Bool = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isUserInteractionEnabled = false
    }
    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let cx = rect.midX, cy = rect.midY
        let dyn = config.dynamic ? spreadVisual * 14 : 0
        let gap = config.gap + dyn
        let len = config.size
        let th = config.thickness
        let col = UIColor(hex: config.color)

        func drawBar(_ r: CGRect) {
            ctx.setFillColor(UIColor(white: 0, alpha: 0.55).cgColor)
            ctx.fill(r.insetBy(dx: -0.7, dy: -0.7))
            ctx.setFillColor(col.cgColor)
            ctx.fill(r)
        }
        drawBar(CGRect(x: cx - th / 2, y: cy - gap - len, width: th, height: len))
        drawBar(CGRect(x: cx - th / 2, y: cy + gap, width: th, height: len))
        drawBar(CGRect(x: cx - gap - len, y: cy - th / 2, width: len, height: th))
        drawBar(CGRect(x: cx + gap, y: cy - th / 2, width: len, height: th))
        if config.dot {
            let ds = max(2, th)
            drawBar(CGRect(x: cx - ds / 2, y: cy - ds / 2, width: ds, height: ds))
        }
        if hitMarkerAlpha > 0.02 {
            let hc = hitMarkerHeadshot ? UIColor(rgb: 0xff3b30, alpha: hitMarkerAlpha) : UIColor(white: 1, alpha: hitMarkerAlpha)
            ctx.setStrokeColor(hc.cgColor)
            ctx.setLineWidth(hitMarkerHeadshot ? 2.6 : 2.0)
            let d1: CGFloat = 5, d2: CGFloat = hitMarkerHeadshot ? 14 : 11
            for sx in [-1, 1] as [CGFloat] {
                for sy in [-1, 1] as [CGFloat] {
                    ctx.move(to: CGPoint(x: cx + sx * d1, y: cy + sy * d1))
                    ctx.addLine(to: CGPoint(x: cx + sx * d2, y: cy + sy * d2))
                }
            }
            ctx.strokePath()
        }
    }
}

final class DamageArcView: UIView {
    var flash: CGFloat = 0
    var angle: CGFloat = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isUserInteractionEnabled = false
    }
    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ rect: CGRect) {
        guard flash > 0.02, let ctx = UIGraphicsGetCurrentContext() else { return }
        ctx.setFillColor(UIColor(rgb: 0xef4444, alpha: flash * 0.25).cgColor)
        ctx.fill(rect)
        let cx = rect.midX, cy = rect.midY
        let r = min(rect.width, rect.height) * 0.30
        let a = -CGFloat.pi / 2 + angle
        ctx.setStrokeColor(UIColor(rgb: 0xff3b30, alpha: min(1, flash * 1.4)).cgColor)
        ctx.setLineWidth(5)
        ctx.setLineCap(.round)
        ctx.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: a - 0.38, endAngle: a + 0.38, clockwise: false)
        ctx.strokePath()
    }
}

final class ScopeOverlayView: UIView {
    var zoomStage: Int = 0
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isUserInteractionEnabled = false
        isHidden = true
    }
    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ rect: CGRect) {
        guard zoomStage > 0, let ctx = UIGraphicsGetCurrentContext() else { return }
        let cx = rect.midX, cy = rect.midY
        let radius = min(rect.width, rect.height) * (zoomStage == 2 ? 0.44 : 0.46)
        ctx.setFillColor(UIColor.black.cgColor)
        let path = UIBezierPath(rect: rect)
        path.append(UIBezierPath(arcCenter: CGPoint(x: cx, y: cy), radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: true))
        path.usesEvenOddFillRule = true
        ctx.addPath(path.cgPath)
        ctx.fillPath(using: .evenOdd)

        ctx.setStrokeColor(UIColor(white: 0, alpha: 0.92).cgColor)
        ctx.setLineWidth(1.4)
        ctx.move(to: CGPoint(x: cx - radius, y: cy)); ctx.addLine(to: CGPoint(x: cx + radius, y: cy))
        ctx.move(to: CGPoint(x: cx, y: cy - radius)); ctx.addLine(to: CGPoint(x: cx, y: cy + radius))
        ctx.strokePath()
        // Mil-dot ticks
        for i in 1...4 {
            let off = CGFloat(i) * (radius / 5.5)
            let tw: CGFloat = i == 2 ? 8 : 5
            ctx.move(to: CGPoint(x: cx - off, y: cy - tw)); ctx.addLine(to: CGPoint(x: cx - off, y: cy + tw))
            ctx.move(to: CGPoint(x: cx + off, y: cy - tw)); ctx.addLine(to: CGPoint(x: cx + off, y: cy + tw))
            ctx.move(to: CGPoint(x: cx - tw, y: cy + off)); ctx.addLine(to: CGPoint(x: cx + tw, y: cy + off))
        }
        ctx.strokePath()
        ctx.setFillColor(UIColor(rgb: 0xff3b30).cgColor)
        ctx.fillEllipse(in: CGRect(x: cx - 2.5, y: cy - 2.5, width: 5, height: 5))
    }
}

final class RadarView: UIView {
    var playerX: Float = 0
    var playerZ: Float = 27
    var playerYaw: Float = 0
    var colliders: [ColliderAABB] = []
    var blips: [(Float, Float, Bool, Bool)] = []
    let arenaSize: Float = 74

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(rgb: 0x0f172a, alpha: 0.82)
        layer.cornerRadius = 10
        layer.borderWidth = 1.5
        layer.borderColor = UIColor(rgb: 0x94a3b8, alpha: 0.4).cgColor
        clipsToBounds = true
        isUserInteractionEnabled = false
    }
    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let s = min(rect.width, rect.height)
        let cx = rect.midX, cy = rect.midY
        let scale = s / CGFloat(arenaSize)

        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: CGFloat(playerYaw))

        // Walls
        ctx.setFillColor(UIColor(rgb: 0xcbd5e1, alpha: 0.45).cgColor)
        for c in colliders where c.radar {
            let x = CGFloat(c.minX - playerX) * scale
            let y = CGFloat(c.minZ - playerZ) * scale
            let w = CGFloat(c.maxX - c.minX) * scale
            let h = CGFloat(c.maxZ - c.minZ) * scale
            ctx.fill(CGRect(x: x, y: y, width: w, height: h))
        }
        // Enemies
        for (ex, ez, active, firing) in blips where active {
            let bx = CGFloat(ex - playerX) * scale
            let by = CGFloat(ez - playerZ) * scale
            let r: CGFloat = firing ? 4.2 : 3.0
            ctx.setFillColor((firing ? UIColor(rgb: 0xff3b30) : UIColor(rgb: 0xf97316)).cgColor)
            ctx.fillEllipse(in: CGRect(x: bx - r, y: by - r, width: r * 2, height: r * 2))
        }
        ctx.restoreGState()

        // FOV cone + player marker
        ctx.setFillColor(UIColor(rgb: 0x38bdf8, alpha: 0.16).cgColor)
        ctx.move(to: CGPoint(x: cx, y: cy))
        ctx.addArc(center: CGPoint(x: cx, y: cy), radius: s * 0.45, startAngle: -.pi * 0.72, endAngle: -.pi * 0.28, clockwise: false)
        ctx.closePath()
        ctx.fillPath()

        ctx.setFillColor(UIColor(rgb: 0x38bdf8).cgColor)
        ctx.fillEllipse(in: CGRect(x: cx - 3.5, y: cy - 3.5, width: 7, height: 7))
        ctx.setStrokeColor(UIColor.white.cgColor)
        ctx.setLineWidth(1.2)
        ctx.strokeEllipse(in: CGRect(x: cx - 3.5, y: cy - 3.5, width: 7, height: 7))
    }
}

final class JoystickView: UIView {
    private let knob = UIView()
    var vector: CGPoint = .zero
    var onChange: ((CGPoint) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(white: 1, alpha: 0.08)
        layer.cornerRadius = 56
        layer.borderWidth = 1.8
        layer.borderColor = UIColor(white: 1, alpha: 0.24).cgColor

        knob.frame = CGRect(x: 34, y: 34, width: 44, height: 44)
        knob.layer.cornerRadius = 22
        knob.backgroundColor = UIColor(white: 1, alpha: 0.34)
        knob.layer.borderWidth = 1.5
        knob.layer.borderColor = UIColor(white: 1, alpha: 0.6).cgColor
        addSubview(knob)
    }
    required init?(coder: NSCoder) { fatalError() }

    func updateWithTouchPoint(_ p: CGPoint) {
        let c = CGPoint(x: bounds.midX, y: bounds.midY)
        let dx = p.x - c.x, dy = p.y - c.y
        let maxR: CGFloat = 38
        let d = hypot(dx, dy)
        let clamped = d > maxR ? maxR / d : 1.0
        let ox = dx * clamped, oy = dy * clamped
        knob.center = CGPoint(x: c.x + ox, y: c.y + oy)
        vector = CGPoint(x: ox / maxR, y: oy / maxR)
        onChange?(vector)
    }

    func reset() {
        knob.center = CGPoint(x: bounds.midX, y: bounds.midY)
        vector = .zero
        onChange?(.zero)
    }
}

// MARK: - Main Game View Controller

final class GameViewController: UIViewController {
    // SceneKit
    private var scnView: SCNView!
    private var scene: SCNScene!
    private var mapRoot = SCNNode()
    private var fxRoot = SCNNode()
    private var enemyRoot = SCNNode()
    private var cameraPivot = SCNNode()
    private var cameraNode = SCNNode()
    private var vmRoot = SCNNode()
    private var vmSwayNode = SCNNode()
    private var vmModels: [WeaponId: SCNNode] = [:]
    private var vmMuzzles: [WeaponId: SCNNode] = [:]
    private var vmKeyLight = SCNLight()
    private var vmKeyNode = SCNNode()
    private var sunLight = SCNLight()
    private var sunNode = SCNNode()
    private var ambientLight = SCNLight()
    private var ambientNode = SCNNode()
    private var skyTexCache: [TimeOfDay: UIImage] = [:]
    private var tex: ProceduralTextures!
    private let audio = ProceduralAudio()

    // Map Data
    private var colliders: [ColliderAABB] = []
    private var ramps: [RampSurface] = []
    private let playerSpawn = SCNVector3(0, 0, 27)
    private let enemySpawns: [SCNVector3] = [
        SCNVector3(0, 0, -25), SCNVector3(-22, 0, -26), SCNVector3(24, 1.35, -23),
        SCNVector3(-27, 0, -6), SCNVector3(26, 0, 8), SCNVector3(-12, 0, -14),
        SCNVector3(11, 0, -17), SCNVector3(28, 0, 28)
    ]
    private let patrolWaypoints: [SCNVector3] = [
        SCNVector3(0, 0, -18), SCNVector3(-8, 0, -8), SCNVector3(8, 0, -8),
        SCNVector3(0, 0, 5), SCNVector3(-20, 0, -10), SCNVector3(-25, 0, -22),
        SCNVector3(21, 0, 3), SCNVector3(22, 1.35, -16), SCNVector3(12, 0, 15),
        SCNVector3(-12, 0, 16)
    ]

    // State
    private var hudConfig = HudConfig.load()
    private var phase: GamePhase = .menu
    private var mode: GameMode = .rounds
    private var playerPos = SCNVector3(0, 0, 27)
    private var playerVelY: Float = 0
    private var playerYaw: Float = 0
    private var playerPitch: Float = 0
    private var recoilPitch: Float = 0
    private var recoilYaw: Float = 0
    private var isGrounded: Bool = true
    private var isCrouching: Bool = false
    private var eyeHeight: Float = 1.62
    private var bobPhase: Float = 0
    private var stepAccum: Float = 0
    private var camRoll: Float = 0

    private var hp: Float = 100
    private var armor: Float = 100
    private var cash: Int = 4200
    private var weaponId: WeaponId = .ak47
    private var ammoMap: [WeaponId: Int] = [:]
    private var reserveMap: [WeaponId: Int] = [:]
    private var isReloading: Bool = false
    private var reloadTimer: Float = 0
    private var fireCooldown: Float = 0
    private var zoomStage: Int = 0
    private var vmKick: Float = 0
    private var vmKickPitch: Float = 0
    private var vmEquipProgress: Float = 1.0
    private var vmSlashTimer: Float = 0

    private var kills: Int = 0
    private var deaths: Int = 0
    private var headshots: Int = 0
    private var streak: Int = 0
    private var roundNum: Int = 1
    private let maxRounds: Int = 5
    private var ctScore: Int = 0
    private var tScore: Int = 0
    private let targetKills: Int = 15
    private var timerSeconds: Float = 105
    private var roundEndTimer: Float = 0
    private var roundResultText: String = ""
    private var bestScore: Int = UserDefaults.standard.integer(forKey: "sandstrike_best_score")

    private var hitMarkerAlpha: Float = 0
    private var hitMarkerHeadshot: Bool = false
    private var damageFlash: Float = 0
    private var damageAngle: Float = 0
    private var headshotBanner: Float = 0
    private var muzzleFlashTimer: Float = 0
    private var spreadVisual: Float = 0
    private var killFeed: [KillFeedEntry] = []
    private var nextFeedId: Int = 1

    private var enemies: [EnemyEntity] = []
    private var tracers: [TracerFX] = []
    private var particles: [ParticleFX] = []

    // Loop & Input
    private var displayLink: CADisplayLink?
    private var lastFrameTime: CFTimeInterval = 0
    private var moveVector: CGPoint = .zero
    private var fireHeld: Bool = false
    private var joystickTouch: UITouch?
    private var lookTouch: UITouch?
    private var lastLookPoint: CGPoint = .zero
    private var hudEditing: Bool = false
    private var selectedHudId: HudElementId = .fire
    private var dragHudId: HudElementId?
    private var editorTab: Int = 0
    private var prevPhaseBeforeEditor: GamePhase = .menu
    private var lastHudTick: CFTimeInterval = 0

    // HUD Views
    private var hudContainer = UIView()
    private var crosshairView = CrosshairView()
    private var damageArcView = DamageArcView()
    private var scopeView = ScopeOverlayView()
    private var joystickView = JoystickView(frame: CGRect(x: 0, y: 0, width: 112, height: 112))
    private var radarWrap = UIView()
    private var radarView = RadarView()
    private var zoneLbl = UILabel()
    private var cashLbl = UILabel()
    private var scoreboardWrap = UIView()
    private var ctScoreLbl = UILabel()
    private var tScoreLbl = UILabel()
    private var timerLbl = UILabel()
    private var roundLbl = UILabel()
    private var vitalsWrap = UIView()
    private var hpLbl = UILabel()
    private var armorLbl = UILabel()
    private var weaponsWrap = UIView()
    private var ammoLbl = UILabel()
    private var reserveLbl = UILabel()
    private var reloadBarBg = UIView()
    private var reloadBarFill = UIView()
    private var weaponBtns: [WeaponId: UIButton] = [:]
    private var fireBtn = UIButton(type: .custom)
    private var scopeBtn = UIButton(type: .system)
    private var reloadBtn = UIButton(type: .system)
    private var jumpBtn = UIButton(type: .system)
    private var crouchBtn = UIButton(type: .system)
    private var topRightBar = UIStackView()
    private var muteBtn = UIButton(type: .system)
    private var killFeedStack = UIStackView()
    private var headshotBannerLbl = UILabel()

    // Overlays
    private var menuOverlay = UIView()
    private var modeButtons: [GameMode: UIButton] = [:]
    private var menuBestLbl = UILabel()
    private var pauseOverlay = UIView()
    private var roundEndOverlay = UIView()
    private var roundEndLbl = UILabel()
    private var endOverlay = UIView()
    private var endTitleLbl = UILabel()
    private var endSubLbl = UILabel()
    private var endKillsLbl = UILabel()
    private var endHsLbl = UILabel()
    private var endScoreLbl = UILabel()

    // Editor UI
    private var editorOverlay = UIView()
    private var editorGridView = UIView()
    private var editorPanel = UIView()
    private var editorTabBtns: [UIButton] = []
    private var editorPanelLayout = UIView()
    private var editorPanelCrosshair = UIView()
    private var editorPanelGraphics = UIView()
    private var edSelTitleLbl = UILabel()
    private var edVisBtn = UIButton(type: .system)
    private var edScaleLbl = UILabel()
    private var edScaleSlider = UISlider()
    private var edOpacityLbl = UILabel()
    private var edOpacitySlider = UISlider()
    private var edColorBtns: [UIButton] = []
    private var edDotBtn = UIButton(type: .system)
    private var edAutoBtn = UIButton(type: .system)
    private var edChSizeLbl = UILabel()
    private var edChSizeSlider = UISlider()
    private var edChGapLbl = UILabel()
    private var edChGapSlider = UISlider()
    private var edChThickLbl = UILabel()
    private var edChThickSlider = UISlider()
    private var edSensLbl = UILabel()
    private var edSensSlider = UISlider()
    private var edPresetBtns: [UIButton] = []
    private var edFxBtn = UIButton(type: .system)
    private var edShadowBtns: [UIButton] = []
    private var edTodBtns: [UIButton] = []
    private var edResLbl = UILabel()
    private var edResSlider = UISlider()
    private var edFovLbl = UILabel()
    private var edFovSlider = UISlider()
    private var edExpLbl = UILabel()
    private var edExpSlider = UISlider()
    private var edFogLbl = UILabel()
    private var edFogSlider = UISlider()
    private var edEnvLbl = UILabel()
    private var edEnvSlider = UISlider()

    private var hudMap: [HudElementId: UIView] = [:]

    override var prefersStatusBarHidden: Bool { return true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { return .landscape }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        view.isMultipleTouchEnabled = true
        tex = ProceduralTextures.generate()
        resetAmmo()
        setupScene()
        setupLighting()
        buildMap()
        buildAllWeapons()
        applyGraphicsConfig(hudConfig.graphics)
        buildUI()
        buildEditorPanel()
        applyHudLayout()
        spawnEnemies(count: 5)
        setPhase(.menu)
        startLoop()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        scnView.frame = view.bounds
        damageArcView.frame = view.bounds
        scopeView.frame = view.bounds
        crosshairView.frame = view.bounds
        hudContainer.frame = view.bounds
        editorGridView.frame = view.bounds
        applyHudLayout()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        displayLink?.invalidate()
        displayLink = nil
    }

    deinit {
        displayLink?.invalidate()
    }

    // MARK: - Scene & Lighting

    private func setupScene() {
        scnView = SCNView(frame: view.bounds)
        scnView.antialiasingMode = .multisampling4X
        scnView.preferredFramesPerSecond = 60
        scnView.isMultipleTouchEnabled = true
        scnView.isUserInteractionEnabled = false
        view.addSubview(scnView)

        scene = SCNScene()
        scnView.scene = scene
        scene.rootNode.addChildNode(mapRoot)
        scene.rootNode.addChildNode(enemyRoot)
        scene.rootNode.addChildNode(fxRoot)

        cameraPivot.position = SCNVector3(playerPos.x, playerPos.y + eyeHeight, playerPos.z)
        let cam = SCNCamera()
        cam.zNear = 0.05
        cam.zFar = 280
        cam.fieldOfView = hudConfig.graphics.fov
        cam.wantsHDR = true
        cam.exposureOffset = 0
        cam.minimumExposure = -1
        cam.maximumExposure = 1
        cameraNode.camera = cam
        cameraPivot.addChildNode(cameraNode)
        scene.rootNode.addChildNode(cameraPivot)
        scnView.pointOfView = cameraNode

        // Scale viewmodel down inside player radius so it never clips through walls
        vmRoot.scale = SCNVector3(0.38, 0.38, 0.38)
        vmRoot.addChildNode(vmSwayNode)
        cameraNode.addChildNode(vmRoot)
    }

    private func setupLighting() {
        sunLight.type = .directional
        sunLight.color = UIColor(rgb: 0xfff0d2)
        sunLight.intensity = 2200
        sunLight.castsShadow = true
        sunLight.shadowColor = UIColor(rgb: 0x2c3448, alpha: 0.62)
        sunLight.shadowMode = .forward
        sunLight.shadowSampleCount = 4
        sunLight.shadowRadius = 2.8
        sunLight.shadowBias = 0.004
        sunLight.orthographicScale = 44
        sunLight.zNear = 1
        sunLight.zFar = 140
        sunLight.automaticallyAdjustsShadowProjection = false
        sunNode.light = sunLight
        sunNode.position = SCNVector3(38, 46, 26)
        sunNode.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(sunNode)

        ambientLight.type = .ambient
        ambientLight.color = UIColor(rgb: 0xd0ddec)
        ambientLight.intensity = 420
        ambientNode.light = ambientLight
        scene.rootNode.addChildNode(ambientNode)

        vmKeyLight.type = .omni
        vmKeyLight.color = UIColor(rgb: 0xfff3d8)
        vmKeyLight.intensity = 520
        vmKeyLight.attenuationEndDistance = 12
        vmKeyNode.light = vmKeyLight
        vmKeyNode.position = SCNVector3(1.5, 2.0, 0.5)
        cameraNode.addChildNode(vmKeyNode)
    }

    private func applyGraphicsConfig(_ g: GraphicsConfig) {
        let scale = clampCG(g.resolutionScale, 0.5, 1.35)
        scnView.contentScaleFactor = UIScreen.main.scale * scale
        if zoomStage == 0 {
            cameraNode.camera?.fieldOfView = clampCG(g.fov, 65, 100)
        }
        let expOffset = (g.exposure - 1.0) * 1.4
        cameraNode.camera?.exposureOffset = expOffset

        if skyTexCache[g.timeOfDay] == nil {
            skyTexCache[g.timeOfDay] = ProceduralTextures.generateSkyImage(for: g.timeOfDay)
        }
        let sky = skyTexCache[g.timeOfDay]!
        scene.background.contents = sky
        scene.lightingEnvironment.contents = sky
        scene.lightingEnvironment.intensity = clampCG(g.envIntensity, 0.4, 1.6)

        switch g.timeOfDay {
        case .midday:
            sunLight.color = UIColor(rgb: 0xfff7e8)
            sunLight.intensity = 2350
            sunNode.position = SCNVector3(18, 62, 14)
            ambientLight.color = UIColor(rgb: 0xdbe8f7)
            ambientLight.intensity = 480
            scene.fogColor = UIColor(rgb: 0xdfd3be)
        case .afternoon:
            sunLight.color = UIColor(rgb: 0xffebd0)
            sunLight.intensity = 2250
            sunNode.position = SCNVector3(38, 44, 24)
            ambientLight.color = UIColor(rgb: 0xcbdcf0)
            ambientLight.intensity = 410
            scene.fogColor = UIColor(rgb: 0xe3cca6)
        case .golden:
            sunLight.color = UIColor(rgb: 0xffc078)
            sunLight.intensity = 2100
            sunNode.position = SCNVector3(48, 21, 18)
            ambientLight.color = UIColor(rgb: 0xb9b0cf)
            ambientLight.intensity = 350
            scene.fogColor = UIColor(rgb: 0xe4ad7c)
        }
        sunNode.look(at: SCNVector3(0, 0, 0))

        if g.shadows == .off {
            sunLight.castsShadow = false
        } else {
            sunLight.castsShadow = true
            let s = g.shadows.mapSize
            sunLight.shadowMapSize = CGSize(width: s, height: s)
        }

        let fogMul = max(0, g.fogDensity)
        if fogMul < 0.05 {
            scene.fogStartDistance = 400
            scene.fogEndDistance = 800
        } else {
            scene.fogStartDistance = CGFloat(lerpF(80, 28, Float(min(1.5, fogMul) / 1.5)))
            scene.fogEndDistance = CGFloat(lerpF(260, 105, Float(min(1.5, fogMul) / 1.5)))
            scene.fogDensityExponent = 1.35
        }
    }

    // MARK: - Dust II Map Builder

    private func buildArchWall(width: CGFloat, height: CGFloat, depth: CGFloat, archWidth: CGFloat, archSpringY: CGFloat, mat: SCNMaterial, trimMat: SCNMaterial) -> SCNNode {
        let g = SCNNode()
        let hw = width / 2
        let ahw = archWidth / 2
        let path = UIBezierPath()
        path.move(to: CGPoint(x: -hw, y: 0))
        path.addLine(to: CGPoint(x: -ahw, y: 0))
        path.addLine(to: CGPoint(x: -ahw, y: archSpringY))
        path.addArc(withCenter: CGPoint(x: 0, y: archSpringY), radius: ahw, startAngle: .pi, endAngle: 0, clockwise: false)
        path.addLine(to: CGPoint(x: ahw, y: 0))
        path.addLine(to: CGPoint(x: hw, y: 0))
        path.addLine(to: CGPoint(x: hw, y: height))
        path.addLine(to: CGPoint(x: -hw, y: height))
        path.close()
        path.flatness = 0.05

        let shape = SCNShape(path: path, extrusionDepth: depth)
        shape.materials = [mat]
        let archNode = SCNNode(geometry: shape)
        archNode.castsShadow = true
        g.addChildNode(archNode)

        let moldF = torusNode(ahw + 0.14, 0.16, trimMat, ringSegs: 24)
        moldF.position = SCNVector3(0, Float(archSpringY), Float(depth / 2 + 0.06))
        moldF.eulerAngles = SCNVector3(Float.pi / 2, 0, 0)
        // Upper half only via clipping scale looks cleaner with segmented strip boxes:
        moldF.removeFromParentNode()
        for i in 0..<10 {
            let a = Float.pi * (Float(i) + 0.5) / 10.0
            let rx = cosf(a) * Float(ahw + 0.12)
            let ry = Float(archSpringY) + sinf(a) * Float(ahw + 0.12)
            let stone = boxNode(CGFloat(ahw * 0.34), 0.28, depth + 0.22, trimMat, chamfer: 0.04)
            stone.position = SCNVector3(rx, ry, 0)
            stone.eulerAngles = SCNVector3(0, 0, a - Float.pi / 2)
            g.addChildNode(stone)
        }
        return g
    }

    private func buildCurvedAwning(w: Float, d: Float, mat: SCNMaterial) -> SCNNode {
        let segX = 10, segZ = 6
        var verts: [SCNVector3] = []
        var indices: [Int32] = []
        for iz in 0...segZ {
            let v = Float(iz) / Float(segZ) - 0.5
            let pz = v * d
            for ix in 0...segX {
                let u = Float(ix) / Float(segX) - 0.5
                let px = u * w
                let sag = -0.35 * cosf(u * .pi) * cosf(v * .pi)
                verts.append(SCNVector3(px, sag, pz))
            }
        }
        let stride = segX + 1
        for iz in 0..<segZ {
            for ix in 0..<segX {
                let a = Int32(iz * stride + ix)
                let b = a + 1
                let c = Int32((iz + 1) * stride + ix)
                let e = c + 1
                indices.append(contentsOf: [a, c, b, b, c, e])
            }
        }
        let src = SCNGeometrySource(vertices: verts)
        let el = SCNGeometryElement(indices: indices, primitiveType: .triangles)
        let geo = SCNGeometry(sources: [src], elements: [el])
        mat.isDoubleSided = true
        geo.materials = [mat]
        let n = SCNNode(geometry: geo)
        n.castsShadow = true
        return n
    }

    private func buildSandbagStack() -> SCNNode {
        let g = SCNNode()
        let bagMat = makeMat(UIColor(rgb: 0xb99d73), rough: 0.95, metal: 0.0)
        for row in 0..<3 {
            let count = row == 2 ? 3 : 4
            let startX = -Float(count - 1) * 0.42
            for i in 0..<count {
                let bag = capNode(0.18, 0.78, bagMat)
                bag.eulerAngles = SCNVector3(0, Float.random(in: -0.1...0.1), Float.pi / 2)
                bag.scale = SCNVector3(1.0, 1.0, 1.25)
                bag.position = SCNVector3(startX + Float(i) * 0.84, 0.18 + Float(row) * 0.28, (row % 2 == 0 ? 0.05 : -0.05))
                g.addChildNode(bag)
            }
        }
        return g
    }

    private func buildBarrel(colorHex: Int) -> SCNNode {
        let g = SCNNode()
        let mat = makeMat(UIColor(rgb: colorHex), rough: 0.48, metal: 0.42)
        let rimMat = makeMat(UIColor(rgb: 0x222629), rough: 0.45, metal: 0.6)
        let body = cylNode(0.42, 1.22, mat, segs: 18)
        body.position = SCNVector3(0, 0.61, 0)
        g.addChildNode(body)
        for ry in [0.12, 0.42, 0.80, 1.12] as [Float] {
            let rib = torusNode(0.42, 0.028, rimMat, ringSegs: 18)
            rib.position = SCNVector3(0, ry, 0)
            g.addChildNode(rib)
        }
        let bung = cylNode(0.05, 0.04, rimMat, segs: 10)
        bung.position = SCNVector3(0.18, 1.23, 0.05)
        g.addChildNode(bung)
        return g
    }

    private func buildPalmTree() -> SCNNode {
        let g = SCNNode()
        let trunkMat = makeMat(UIColor(rgb: 0x7b5b3e), rough: 0.92, metal: 0.0)
        let frondMat = makeMat(UIColor(rgb: 0x4d7337), rough: 0.85, metal: 0.0)
        frondMat.isDoubleSided = true
        var px: Float = 0, py: Float = 0
        for i in 0..<8 {
            let r = CGFloat(lerpF(0.32, 0.16, Float(i) / 7.0))
            let seg = coneNode(r * 0.92, r, 0.85, trunkMat, segs: 10)
            px += Float(i) * 0.025
            seg.position = SCNVector3(px, py + 0.4, 0)
            seg.eulerAngles = SCNVector3(0, 0, -0.05 - Float(i) * 0.015)
            g.addChildNode(seg)
            py += 0.72
        }
        let crown = SCNNode()
        crown.position = SCNVector3(px + 0.1, py, 0)
        for i in 0..<9 {
            let ang = Float(i) * (2 * .pi / 9)
            let frond = SCNNode()
            frond.eulerAngles = SCNVector3(0, ang, 0)
            let leaf = boxNode(0.68, 0.05, 2.8, frondMat)
            leaf.position = SCNVector3(0, -0.15, 1.35)
            leaf.eulerAngles = SCNVector3(0.28 + Float(i % 2) * 0.16, 0, 0)
            frond.addChildNode(leaf)
            crown.addChildNode(frond)
        }
        g.addChildNode(crown)
        return g
    }

    private func buildMap() {
        let groundMat = makePBR(diff: tex.sandDiff, norm: tex.sandNorm, rough: tex.sandRough, metal: 0.02, repeatS: 10, repeatT: 10)
        let wallMat = makePBR(diff: tex.wallDiff, norm: tex.wallNorm, rough: tex.wallRough, metal: 0.02, repeatS: 3, repeatT: 1.5)
        let wallTrimMat = makePBR(diff: tex.wallDiff, norm: tex.wallNorm, rough: nil, roughVal: 0.82, metal: 0.04, repeatS: 2, repeatT: 1)
        wallTrimMat.multiply.contents = UIColor(rgb: 0xd0a97c)
        let crateMat = makePBR(diff: tex.crateDiff, norm: tex.crateNorm, rough: tex.crateRough, metal: 0.04, repeatS: 1, repeatT: 1)
        let doorMat = makePBR(diff: tex.doorDiff, norm: nil, rough: tex.doorRough, metal: 0.42, repeatS: 1, repeatT: 1)
        let duneMat = makeMat(UIColor(rgb: 0xc9a36f), rough: 0.96, metal: 0.0)
        let domeMat = makeMat(UIColor(rgb: 0xdfcaa3), rough: 0.85, metal: 0.02)
        let awBlue = makeMat(UIColor(rgb: 0x3b6380), rough: 0.92, metal: 0.02)
        let awRed = makeMat(UIColor(rgb: 0x9b4534), rough: 0.92, metal: 0.02)

        let aoBoxMat = makeBasicMat(.white, doubleSided: true)
        aoBoxMat.diffuse.contents = tex.aoBox
        aoBoxMat.transparency = 0.72
        aoBoxMat.writesToDepthBuffer = false

        let aoRadMat = makeBasicMat(.white, doubleSided: true)
        aoRadMat.diffuse.contents = tex.aoRadial
        aoRadMat.transparency = 0.78
        aoRadMat.writesToDepthBuffer = false

        func addAoBox(_ x: Float, _ y: Float, _ z: Float, _ w: Float, _ d: Float, _ pad: Float = 1.05) {
            let ao = planeNode(CGFloat(w + pad), CGFloat(d + pad), aoBoxMat)
            ao.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
            ao.position = SCNVector3(x, y + 0.015, z)
            mapRoot.addChildNode(ao)
        }
        func addAoRad(_ x: Float, _ y: Float, _ z: Float, _ r: Float) {
            let ao = planeNode(CGFloat(r * 2), CGFloat(r * 2), aoRadMat)
            ao.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
            ao.position = SCNVector3(x, y + 0.018, z)
            mapRoot.addChildNode(ao)
        }

        // Outer desert & main courtyard floor
        let outer = planeNode(280, 280, duneMat)
        outer.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        outer.position = SCNVector3(0, -0.05, 0)
        mapRoot.addChildNode(outer)

        let floor = planeNode(76, 76, groundMat)
        floor.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        mapRoot.addChildNode(floor)

        func addBox(_ x: Float, _ y: Float, _ z: Float, _ w: Float, _ h: Float, _ d: Float, _ mat: SCNMaterial, radar: Bool = true, isCrate: Bool = false) -> SCNNode {
            let n = boxNode(CGFloat(w), CGFloat(h), CGFloat(d), mat)
            n.position = SCNVector3(x, y + h / 2, z)
            n.castsShadow = true
            mapRoot.addChildNode(n)
            if y == 0 || isCrate { addAoBox(x, y, z, w, d, isCrate ? 0.85 : 1.55) }
            colliders.append(ColliderAABB(minX: x - w / 2, maxX: x + w / 2, minY: y, maxY: y + h, minZ: z - d / 2, maxZ: z + d / 2, radar: radar, isCrate: isCrate))
            return n
        }

        func addCrate(_ x: Float, _ y: Float, _ z: Float, _ w: Float, _ h: Float, _ d: Float) {
            let m = addBox(x, y, z, w, h, d, crateMat, radar: false, isCrate: true)
            let cap = boxNode(CGFloat(w + 0.06), 0.1, CGFloat(d + 0.06), wallTrimMat)
            cap.position = SCNVector3(0, h / 2 - 0.05, 0)
            m.addChildNode(cap)
        }

        // Perimeter walls + coping caps
        let wallH: Float = 6.2
        let peri: [(Float, Float, Float, Float, Float)] = [
            (0, -36, 74, wallH, 2.2), (0, 36, 74, wallH, 2.2),
            (-36, 0, 2.2, wallH, 74), (36, 0, 2.2, wallH, 74)
        ]
        for (px, pz, pw, ph, pd) in peri {
            _ = addBox(px, 0, pz, pw, ph, pd, wallMat)
            let cap = boxNode(CGFloat(pw + 0.35), 0.45, CGFloat(pd + 0.35), wallTrimMat)
            cap.position = SCNVector3(px, ph + 0.22, pz)
            mapRoot.addChildNode(cap)
        }

        // Outer sand dunes
        let dunes: [(Float, Float, Float, Float)] = [
            (-68, -64, 34, 16), (0, -82, 46, 20), (72, -62, 38, 18),
            (-80, 10, 36, 15), (82, 8, 40, 16), (-64, 70, 38, 17),
            (16, 84, 44, 19), (70, 68, 36, 15)
        ]
        for (mx, mz, mr, mh) in dunes {
            let d = sphereNode(CGFloat(mr), duneMat, segs: 16)
            d.scale = SCNVector3(1.3, mh / mr, 0.95)
            d.position = SCNVector3(mx, -0.5, mz)
            mapRoot.addChildNode(d)
        }

        // Distant North African domes
        let towns: [(Float, Float, Float, Float, Float, Bool)] = [
            (-46, -24, 12, 10.5, 14, true), (-48, 18, 14, 9.5, 16, false),
            (47, -22, 13, 11.5, 15, true), (46, 20, 12, 9.2, 14, false),
            (-20, -47, 15, 10, 12, true), (22, -46, 14, 11, 12, true)
        ]
        for (bx, bz, bw, bh, bd, hasDome) in towns {
            let b = boxNode(CGFloat(bw), CGFloat(bh), CGFloat(bd), wallMat)
            b.position = SCNVector3(bx, bh / 2, bz)
            mapRoot.addChildNode(b)
            if hasDome {
                let dome = sphereNode(CGFloat(min(bw, bd) * 0.36), domeMat, segs: 16)
                dome.position = SCNVector3(bx, bh, bz)
                mapRoot.addChildNode(dome)
            }
        }

        // Mid vaulted archway & angled double doors
        let midArch = buildArchWall(width: 14, height: 6.2, depth: 2.0, archWidth: 9.2, archSpringY: 3.0, mat: wallMat, trimMat: wallTrimMat)
        midArch.position = SCNVector3(0, 0, -2)
        mapRoot.addChildNode(midArch)
        _ = addBox(-11.5, 0, -2, 11, 5.4, 1.8, wallMat)
        _ = addBox(11.5, 0, -2, 11, 5.4, 1.8, wallMat)
        let doorL = addBox(-3.6, 0, -1.6, 3.5, 3.9, 0.45, doorMat)
        doorL.eulerAngles = SCNVector3(0, 0.2, 0)
        let doorR = addBox(3.4, 0, -2.3, 3.5, 3.9, 0.45, doorMat)
        doorR.eulerAngles = SCNVector3(0, -0.22, 0)

        // Mid cover
        addCrate(-5.2, 0, 8.5, 2.4, 1.65, 2.4)
        addCrate(4.8, 0, 12.0, 2.1, 1.5, 2.1)
        addCrate(0.0, 0, -12.5, 2.3, 1.6, 2.3)
        let midBags = buildSandbagStack()
        midBags.position = SCNVector3(-2.2, 0, 14.5)
        midBags.eulerAngles = SCNVector3(0, 0.25, 0)
        mapRoot.addChildNode(midBags)
        addAoBox(-2.2, 0, 14.5, 3.2, 1.3, 0.7)
        colliders.append(ColliderAABB(minX: -3.7, maxX: -0.7, minY: 0, maxY: 0.9, minZ: 14.0, maxZ: 15.0, radar: false, isCrate: true))

        // Bombsite A platform + ramp + decal + crates
        _ = addBox(22.5, 0, -16.5, 16, 1.35, 16, wallTrimMat, radar: false)
        ramps.append(RampSurface(minX: 16.5, maxX: 22.5, minZ: -8.5, maxZ: -3.5, startY: 0, endY: 1.35))
        let rampA = boxNode(6, 1.35, 5.2, wallTrimMat)
        rampA.position = SCNVector3(19.5, 0.2, -6.0)
        rampA.eulerAngles = SCNVector3(atan2f(1.35, 5.0), 0, 0)
        mapRoot.addChildNode(rampA)

        let matA = makeBasicMat(.white, doubleSided: true)
        matA.diffuse.contents = tex.bombsiteA
        let decalA = planeNode(5.6, 5.6, matA)
        decalA.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        decalA.position = SCNVector3(22.5, 1.37, -16.5)
        mapRoot.addChildNode(decalA)

        addCrate(26, 1.35, -18, 2.2, 2.0, 2.2)
        addCrate(26, 3.35, -18, 2.0, 1.85, 2.0)
        addCrate(23.5, 1.35, -19.2, 2.2, 1.9, 2.2)
        addCrate(18.5, 1.35, -14.5, 2.1, 1.5, 2.1)
        let siteABags = buildSandbagStack()
        siteABags.position = SCNVector3(16.5, 1.35, -18)
        siteABags.eulerAngles = SCNVector3(0, Float.pi / 2, 0)
        mapRoot.addChildNode(siteABags)

        _ = addBox(17.5, 0, 12, 2.0, 5.2, 16, wallMat)
        _ = addBox(25, 0, 21, 9, 4.8, 2.0, wallMat)

        // Bombsite B decal + crates + pillar + roofed B-Tunnel
        let matB = makeBasicMat(.white, doubleSided: true)
        matB.diffuse.contents = tex.bombsiteB
        let decalB = planeNode(5.6, 5.6, matB)
        decalB.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        decalB.position = SCNVector3(-22, 0.03, -17)
        mapRoot.addChildNode(decalB)

        addCrate(-24, 0, -18, 2.4, 2.1, 2.4)
        addCrate(-24, 2.1, -18, 2.0, 1.9, 2.0)
        addCrate(-19.5, 0, -13.5, 2.2, 1.75, 2.2)
        addCrate(-28.5, 0, -10.5, 2.2, 2.1, 2.2)

        let pillar = cylNode(1.35, 5.4, wallMat, segs: 20)
        pillar.position = SCNVector3(-15.5, 2.7, -24.5)
        pillar.castsShadow = true
        mapRoot.addChildNode(pillar)
        addAoRad(-15.5, 0, -24.5, 2.25)
        colliders.append(ColliderAABB(minX: -16.9, maxX: -14.1, minY: 0, maxY: 5.4, minZ: -25.9, maxZ: -23.1, radar: true, isCrate: false))

        let bArch = buildArchWall(width: 12, height: 5.8, depth: 2.0, archWidth: 6.2, archSpringY: 2.6, mat: wallMat, trimMat: wallTrimMat)
        bArch.position = SCNVector3(-26.5, 0, 4.5)
        mapRoot.addChildNode(bArch)
        _ = addBox(-17.5, 0, 13, 2.0, 5.2, 17, wallMat)
        _ = addBox(-26, 0, 4.5, 8.5, 4.8, 2.0, wallMat)
        let bRoof = boxNode(17.5, 1.2, 14, wallMat)
        bRoof.position = SCNVector3(-26.5, 5.0, 14.5)
        bRoof.castsShadow = true
        mapRoot.addChildNode(bRoof)

        let bShadeMat = makeBasicMat(UIColor(rgb: 0x161210, alpha: 0.36), doubleSided: true)
        bShadeMat.writesToDepthBuffer = false
        let bShade = planeNode(17.0, 14.0, bShadeMat)
        bShade.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        bShade.position = SCNVector3(-26.5, 0.012, 14.5)
        mapRoot.addChildNode(bShade)

        // CT Spawn archway
        let ctArch = buildArchWall(width: 16, height: 5.2, depth: 2.0, archWidth: 10.5, archSpringY: 2.5, mat: wallMat, trimMat: wallTrimMat)
        ctArch.position = SCNVector3(0, 0, 22.8)
        mapRoot.addChildNode(ctArch)
        _ = addBox(-8, 0, 25, 2.2, 4.6, 6.5, wallMat)
        _ = addBox(8, 0, 25, 2.2, 4.6, 6.5, wallMat)

        // Sagged awnings
        let aw1 = buildCurvedAwning(w: 9.5, d: 4.8, mat: awBlue)
        aw1.position = SCNVector3(-6, 4.8, 17.5)
        aw1.eulerAngles = SCNVector3(0, 0, 0.08)
        mapRoot.addChildNode(aw1)
        let aw2 = buildCurvedAwning(w: 8.5, d: 5.0, mat: awRed)
        aw2.position = SCNVector3(22, 4.9, 6)
        aw2.eulerAngles = SCNVector3(0, 0, -0.06)
        mapRoot.addChildNode(aw2)
        let aw3 = buildCurvedAwning(w: 7.5, d: 4.2, mat: awBlue)
        aw3.position = SCNVector3(-23, 4.6, -6)
        mapRoot.addChildNode(aw3)

        // Oil barrels
        let barrels: [(Float, Float, Int)] = [
            (-11, 20.5, 0x3b6682), (-10, 19.6, 0x9b4534), (13.5, 1.2, 0x9b4534),
            (29, -11, 0x3b6682), (-31, -22, 0x9b4534), (6.5, -24, 0x3b6682)
        ]
        for (bx, bz, col) in barrels {
            let b = buildBarrel(colorHex: col)
            b.position = SCNVector3(bx, 0, bz)
            mapRoot.addChildNode(b)
            addAoRad(bx, 0, bz, 0.85)
            colliders.append(ColliderAABB(minX: bx - 0.52, maxX: bx + 0.52, minY: 0, maxY: 1.25, minZ: bz - 0.52, maxZ: bz + 0.52, radar: false, isCrate: true))
        }

        // Palm trees
        let palms: [(Float, Float, Float)] = [
            (-32, 31, 0.2), (32, 30, 1.6), (32, -31, 2.4), (-32, -30, 0.9), (12, -30, 3.8)
        ]
        for (px, pz, rot) in palms {
            let p = buildPalmTree()
            p.position = SCNVector3(px, 0, pz)
            p.eulerAngles = SCNVector3(0, rot, 0)
            mapRoot.addChildNode(p)
            addAoRad(px, 0, pz, 1.15)
        }
    }

// ==================== END OF PART 1 ====================

    // MARK: - Weapons & Viewmodels

    private func buildArms(_ skinMat: SCNMaterial, _ sleeveMat: SCNMaterial, _ gloveMat: SCNMaterial) -> SCNNode {
        let g = SCNNode()
        // Left support arm
        let lSleeve = cylNode(0.036, 0.24, sleeveMat, segs: 12)
        lSleeve.position = SCNVector3(-0.14, -0.10, -0.04)
        lSleeve.eulerAngles = SCNVector3(0.95, 0, -0.58)
        g.addChildNode(lSleeve)
        let lArm = cylNode(0.028, 0.16, skinMat, segs: 12)
        lArm.position = SCNVector3(-0.075, -0.055, -0.155)
        lArm.eulerAngles = SCNVector3(1.18, 0, -0.55)
        g.addChildNode(lArm)
        let lHand = boxNode(0.056, 0.046, 0.072, gloveMat, chamfer: 0.01)
        lHand.position = SCNVector3(-0.012, -0.032, -0.22)
        g.addChildNode(lHand)

        // Right trigger arm
        let rSleeve = cylNode(0.036, 0.22, sleeveMat, segs: 12)
        rSleeve.position = SCNVector3(0.115, -0.115, 0.12)
        rSleeve.eulerAngles = SCNVector3(1.08, 0, 0.35)
        g.addChildNode(rSleeve)
        let rHand = boxNode(0.054, 0.050, 0.068, gloveMat, chamfer: 0.01)
        rHand.position = SCNVector3(0.0, -0.062, 0.025)
        g.addChildNode(rHand)
        return g
    }

    private func buildWeaponModel(_ id: WeaponId) -> (SCNNode, SCNNode) {
        let root = SCNNode()
        let gunMetal = makeMat(UIColor(rgb: 0x262a2f), rough: 0.36, metal: 0.85)
        let darkSteel = makeMat(UIColor(rgb: 0x181b1f), rough: 0.42, metal: 0.78)
        let chromeMat = makeMat(UIColor(rgb: 0xcbd5e1), rough: 0.18, metal: 0.94)
        let awpGreen = makeMat(UIColor(rgb: 0x455840), rough: 0.62, metal: 0.12)
        let goldBlade = makeMat(UIColor(rgb: 0xd4a448), rough: 0.22, metal: 0.92)
        let woodMat = makePBR(diff: tex.walnutDiff, norm: nil, rough: nil, roughVal: 0.56, metal: 0.04)
        let skinMat = makeMat(UIColor(rgb: 0xc4926c), rough: 0.78, metal: 0.0)
        let sleeveMat = makeMat(UIColor(rgb: 0x3b4856), rough: 0.88, metal: 0.02)
        let gloveMat = makeMat(UIColor(rgb: 0x222528), rough: 0.82, metal: 0.06)

        root.addChildNode(buildArms(skinMat, sleeveMat, gloveMat))

        let flashMat = makeBasicMat(.white, doubleSided: true)
        flashMat.diffuse.contents = tex.muzzleFlash
        flashMat.writesToDepthBuffer = false
        let muzzle = planeNode(0.26, 0.26, flashMat)
        muzzle.isHidden = true

        switch id {
        case .ak47:
            let rec = boxNode(0.056, 0.072, 0.28, gunMetal, chamfer: 0.006)
            root.addChildNode(rec)
            let cover = boxNode(0.052, 0.024, 0.24, darkSteel, chamfer: 0.008)
            cover.position = SCNVector3(0, 0.042, 0.01)
            root.addChildNode(cover)
            let handguard = boxNode(0.054, 0.056, 0.20, woodMat, chamfer: 0.008)
            handguard.position = SCNVector3(0, -0.002, -0.22)
            root.addChildNode(handguard)
            let stock = boxNode(0.048, 0.088, 0.24, woodMat, chamfer: 0.008)
            stock.position = SCNVector3(0, -0.025, 0.25)
            stock.eulerAngles = SCNVector3(0.14, 0, 0)
            root.addChildNode(stock)
            let barrel = cylNode(0.012, 0.34, darkSteel, segs: 12)
            barrel.eulerAngles = SCNVector3(.pi / 2, 0, 0)
            barrel.position = SCNVector3(0, 0.012, -0.44)
            root.addChildNode(barrel)
            let gasTube = cylNode(0.011, 0.22, darkSteel, segs: 10)
            gasTube.eulerAngles = SCNVector3(.pi / 2, 0, 0)
            gasTube.position = SCNVector3(0, 0.036, -0.29)
            root.addChildNode(gasTube)
            let sight = boxNode(0.012, 0.045, 0.022, darkSteel)
            sight.position = SCNVector3(0, 0.034, -0.56)
            root.addChildNode(sight)
            // Banana mag
            let mag1 = boxNode(0.030, 0.11, 0.068, darkSteel, chamfer: 0.004)
            mag1.position = SCNVector3(0, -0.075, -0.085)
            mag1.eulerAngles = SCNVector3(-0.22, 0, 0)
            root.addChildNode(mag1)
            let mag2 = boxNode(0.030, 0.10, 0.065, darkSteel, chamfer: 0.004)
            mag2.position = SCNVector3(0, -0.165, -0.12)
            mag2.eulerAngles = SCNVector3(-0.46, 0, 0)
            root.addChildNode(mag2)
            let grip = boxNode(0.036, 0.11, 0.052, woodMat, chamfer: 0.006)
            grip.position = SCNVector3(0, -0.075, 0.08)
            grip.eulerAngles = SCNVector3(0.28, 0, 0)
            root.addChildNode(grip)
            muzzle.position = SCNVector3(0, 0.015, -0.64)

        case .m4a1s:
            let rec = boxNode(0.052, 0.072, 0.26, darkSteel, chamfer: 0.006)
            root.addChildNode(rec)
            let rail = boxNode(0.032, 0.016, 0.34, gunMetal)
            rail.position = SCNVector3(0, 0.042, -0.06)
            root.addChildNode(rail)
            let guardNode = cylNode(0.026, 0.24, darkSteel, segs: 12)
            guardNode.eulerAngles = SCNVector3(.pi / 2, 0, 0)
            guardNode.position = SCNVector3(0, 0.008, -0.25)
            root.addChildNode(guardNode)
            let supp = cylNode(0.022, 0.26, gunMetal, segs: 14)
            supp.eulerAngles = SCNVector3(.pi / 2, 0, 0)
            supp.position = SCNVector3(0, 0.010, -0.50)
            root.addChildNode(supp)
            let stock = boxNode(0.042, 0.095, 0.22, darkSteel, chamfer: 0.006)
            stock.position = SCNVector3(0, -0.01, 0.24)
            root.addChildNode(stock)
            let mag = boxNode(0.028, 0.15, 0.058, gunMetal, chamfer: 0.003)
            mag.position = SCNVector3(0, -0.09, -0.075)
            mag.eulerAngles = SCNVector3(-0.08, 0, 0)
            root.addChildNode(mag)
            let rearSight = boxNode(0.026, 0.032, 0.042, gunMetal)
            rearSight.position = SCNVector3(0, 0.06, 0.04)
            root.addChildNode(rearSight)
            muzzle.scale = SCNVector3(0.45, 0.45, 0.45)
            muzzle.position = SCNVector3(0, 0.010, -0.66)

        case .awp:
            let body = boxNode(0.058, 0.078, 0.44, awpGreen, chamfer: 0.008)
            body.position = SCNVector3(0, -0.005, -0.04)
            root.addChildNode(body)
            let stock = boxNode(0.050, 0.11, 0.28, awpGreen, chamfer: 0.008)
            stock.position = SCNVector3(0, -0.025, 0.28)
            root.addChildNode(stock)
            let barrel = cylNode(0.015, 0.56, darkSteel, segs: 14)
            barrel.eulerAngles = SCNVector3(.pi / 2, 0, 0)
            barrel.position = SCNVector3(0, 0.018, -0.52)
            root.addChildNode(barrel)
            let brake = boxNode(0.036, 0.032, 0.06, gunMetal)
            brake.position = SCNVector3(0, 0.018, -0.80)
            root.addChildNode(brake)
            // Scope + blue lens
            let scope = cylNode(0.028, 0.30, darkSteel, segs: 16)
            scope.eulerAngles = SCNVector3(.pi / 2, 0, 0)
            scope.position = SCNVector3(0, 0.088, -0.06)
            root.addChildNode(scope)
            let lensMat = makeMat(UIColor(rgb: 0x1d4ed8), rough: 0.08, metal: 0.65)
            let lens = cylNode(0.024, 0.01, lensMat, segs: 16)
            lens.eulerAngles = SCNVector3(.pi / 2, 0, 0)
            lens.position = SCNVector3(0, 0.088, 0.09)
            root.addChildNode(lens)
            let mag = boxNode(0.036, 0.09, 0.082, darkSteel)
            mag.position = SCNVector3(0, -0.068, -0.05)
            root.addChildNode(mag)
            muzzle.scale = SCNVector3(1.5, 1.5, 1.5)
            muzzle.position = SCNVector3(0, 0.018, -0.86)

        case .deagle:
            let slide = boxNode(0.044, 0.052, 0.28, chromeMat, chamfer: 0.005)
            slide.position = SCNVector3(0, 0.025, -0.10)
            root.addChildNode(slide)
            let frame = boxNode(0.040, 0.032, 0.24, darkSteel, chamfer: 0.004)
            frame.position = SCNVector3(0, -0.010, -0.08)
            root.addChildNode(frame)
            let grip = boxNode(0.038, 0.12, 0.058, darkSteel, chamfer: 0.006)
            grip.position = SCNVector3(0, -0.072, 0.015)
            grip.eulerAngles = SCNVector3(0.24, 0, 0)
            root.addChildNode(grip)
            muzzle.scale = SCNVector3(0.95, 0.95, 0.95)
            muzzle.position = SCNVector3(0, 0.025, -0.28)

        case .knife:
            let handle = cylNode(0.019, 0.13, darkSteel, segs: 12)
            handle.position = SCNVector3(0, -0.02, -0.06)
            handle.eulerAngles = SCNVector3(1.05, 0, -0.18)
            root.addChildNode(handle)
            let ring = torusNode(0.024, 0.006, gunMetal, ringSegs: 16)
            ring.position = SCNVector3(-0.02, -0.052, 0.0)
            ring.eulerAngles = SCNVector3(0, .pi / 2, 0)
            root.addChildNode(ring)
            // Curved Karambit gold blade
            for i in 0..<5 {
                let t = Float(i) / 4.0
                let w = CGFloat(lerpF(0.032, 0.008, t))
                let seg = boxNode(0.008, w, 0.048, goldBlade, chamfer: 0.002)
                seg.position = SCNVector3(0.015, 0.015 + sinf(t * 1.4) * 0.055, -0.125 - t * 0.125)
                seg.eulerAngles = SCNVector3(-0.35 - t * 0.72, 0, -0.22)
                root.addChildNode(seg)
            }
        }
        root.addChildNode(muzzle)
        return (root, muzzle)
    }

    private func buildAllWeapons() {
        for id in kWeaponOrder {
            let (m, muz) = buildWeaponModel(id)
            m.isHidden = (id != weaponId)
            vmSwayNode.addChildNode(m)
            vmModels[id] = m
            vmMuzzles[id] = muz
        }
        if let spec = kWeapons[weaponId] {
            vmRoot.position = vecMul(spec.hipPos, 0.38)
        }
    }

    private func selectWeapon(_ id: WeaponId) {
        if id == weaponId && !isReloading { return }
        weaponId = id
        isReloading = false
        reloadTimer = 0
        zoomStage = 0
        vmEquipProgress = 0
        scopeView.zoomStage = 0
        scopeView.isHidden = true
        cameraNode.camera?.fieldOfView = hudConfig.graphics.fov
        for (wid, node) in vmModels {
            node.isHidden = (wid != id)
        }
        for (wid, muz) in vmMuzzles {
            muz.isHidden = true
            _ = wid
        }
        audio.playReload()
        updateHud()
    }

    private func resetAmmo() {
        for id in kWeaponOrder {
            if let s = kWeapons[id] {
                ammoMap[id] = s.magSize
                reserveMap[id] = s.reserveAmmo
            }
        }
    }

    // MARK: - Enemies (3 Dust II Archetypes + Biomechanical Gait)

    private func buildEnemyEntity(id: Int, archetype: EnemyArchetype, spawn: SCNVector3, name: String) -> EnemyEntity {
        let root = SCNNode()
        root.position = spawn
        let bodyPivot = SCNNode()
        root.addChildNode(bodyPivot)

        let skinMat = makeMat(UIColor(rgb: 0xc4926c), rough: 0.78, metal: 0.0)
        let darkMat = makeMat(UIColor(rgb: 0x232629), rough: 0.85, metal: 0.05)
        let bootMat = makeMat(UIColor(rgb: 0x2b231d), rough: 0.88, metal: 0.04)
        let gunMat = makeMat(UIColor(rgb: 0x23272c), rough: 0.40, metal: 0.82)
        let woodMat = makePBR(diff: tex.walnutDiff, norm: nil, rough: nil, roughVal: 0.6, metal: 0.02)

        let torsoColor: UIColor
        let pantColor: UIColor
        switch archetype {
        case .eliteCrew:
            torsoColor = UIColor(rgb: 0x6b6f53)
            pantColor = UIColor(rgb: 0x7a6a52)
        case .phoenix:
            torsoColor = UIColor(rgb: 0x3b4852)
            pantColor = UIColor(rgb: 0x45494e)
        case .guerrilla:
            torsoColor = UIColor(rgb: 0x6f5a3e)
            pantColor = UIColor(rgb: 0x5c5346)
        }
        let torsoMat = makeMat(torsoColor, rough: 0.86, metal: 0.02)
        let pantMat = makeMat(pantColor, rough: 0.88, metal: 0.02)

        // Torso + tactical vest
        let torso = boxNode(0.44, 0.56, 0.25, torsoMat, chamfer: 0.05)
        torso.position = SCNVector3(0, 1.15, 0)
        torso.castsShadow = true
        bodyPivot.addChildNode(torso)

        let vest = boxNode(0.40, 0.38, 0.28, darkMat, chamfer: 0.03)
        vest.position = SCNVector3(0, 1.18, 0)
        bodyPivot.addChildNode(vest)

        // Head + archetype headgear
        let head = SCNNode()
        head.position = SCNVector3(0, 1.59, 0)
        let faceMat = makeMat(.white, rough: 0.72, metal: 0.0)
        faceMat.diffuse.contents = (archetype == .phoenix) ? tex.faceMask : tex.facePlain
        let skull = boxNode(0.24, 0.26, 0.24, faceMat, chamfer: 0.06)
        skull.castsShadow = true
        head.addChildNode(skull)

        if archetype == .eliteCrew {
            // Shemagh wrap + agal ring + aviator shades
            let wrap = capNode(0.14, 0.28, makeMat(UIColor(rgb: 0xdccbb0), rough: 0.92, metal: 0.0))
            wrap.position = SCNVector3(0, 0.09, -0.01)
            head.addChildNode(wrap)
            let agal = torusNode(0.135, 0.018, darkMat, ringSegs: 16)
            agal.position = SCNVector3(0, 0.12, 0)
            head.addChildNode(agal)
            let shades = boxNode(0.20, 0.055, 0.03, makeMat(UIColor(rgb: 0x111518), rough: 0.12, metal: 0.85))
            shades.position = SCNVector3(0, 0.02, -0.12)
            head.addChildNode(shades)
        } else if archetype == .guerrilla {
            // Crimson headband + rear knot + aviators
            let band = torusNode(0.132, 0.022, makeMat(UIColor(rgb: 0x9b2226), rough: 0.85, metal: 0.0), ringSegs: 16)
            band.position = SCNVector3(0, 0.08, 0)
            head.addChildNode(band)
            let knot = boxNode(0.05, 0.14, 0.03, makeMat(UIColor(rgb: 0x9b2226), rough: 0.85, metal: 0.0))
            knot.position = SCNVector3(0.02, 0.02, 0.14)
            knot.eulerAngles = SCNVector3(0.3, 0, 0.15)
            head.addChildNode(knot)
            let shades = boxNode(0.20, 0.055, 0.03, makeMat(UIColor(rgb: 0x111518), rough: 0.12, metal: 0.85))
            shades.position = SCNVector3(0, 0.02, -0.12)
            head.addChildNode(shades)
        }
        bodyPivot.addChildNode(head)

        // Arms & AK-47 prop
        let armMat = (archetype == .guerrilla) ? skinMat : torsoMat
        let lArm = capNode(0.065, 0.50, armMat)
        lArm.position = SCNVector3(-0.27, 1.18, -0.18)
        lArm.eulerAngles = SCNVector3(1.15, 0, -0.25)
        bodyPivot.addChildNode(lArm)
        let rArm = capNode(0.065, 0.48, armMat)
        rArm.position = SCNVector3(0.27, 1.18, -0.14)
        rArm.eulerAngles = SCNVector3(1.08, 0, 0.15)
        bodyPivot.addChildNode(rArm)

        let gunNode = SCNNode()
        gunNode.position = SCNVector3(0.18, 1.12, -0.34)
        let rec = boxNode(0.06, 0.08, 0.42, gunMat)
        gunNode.addChildNode(rec)
        let stock = boxNode(0.05, 0.09, 0.22, woodMat)
        stock.position = SCNVector3(0, -0.02, 0.28)
        gunNode.addChildNode(stock)
        let barrel = cylNode(0.015, 0.34, gunMat, segs: 8)
        barrel.eulerAngles = SCNVector3(.pi / 2, 0, 0)
        barrel.position = SCNVector3(0, 0.015, -0.34)
        gunNode.addChildNode(barrel)
        let mag = boxNode(0.035, 0.16, 0.07, gunMat)
        mag.position = SCNVector3(0, -0.10, -0.08)
        mag.eulerAngles = SCNVector3(-0.35, 0, 0)
        gunNode.addChildNode(mag)

        let flashMat = makeBasicMat(.white, doubleSided: true)
        flashMat.diffuse.contents = tex.muzzleFlash
        flashMat.writesToDepthBuffer = false
        let mFlash = planeNode(0.45, 0.45, flashMat)
        mFlash.position = SCNVector3(0, 0.02, -0.56)
        mFlash.isHidden = true
        gunNode.addChildNode(mFlash)
        bodyPivot.addChildNode(gunNode)

        // Articulated legs: hip -> knee -> ankle
        func makeLeg(_ xOff: Float) -> (SCNNode, SCNNode) {
            let hip = SCNNode()
            hip.position = SCNVector3(xOff, 0.86, 0)
            let thigh = capNode(0.09, 0.42, pantMat)
            thigh.position = SCNVector3(0, -0.20, 0)
            thigh.castsShadow = true
            hip.addChildNode(thigh)
            let knee = SCNNode()
            knee.position = SCNVector3(0, -0.40, 0)
            let shin = capNode(0.075, 0.40, pantMat)
            shin.position = SCNVector3(0, -0.20, 0)
            shin.castsShadow = true
            knee.addChildNode(shin)
            let boot = boxNode(0.14, 0.12, 0.25, bootMat, chamfer: 0.03)
            boot.position = SCNVector3(0, -0.40, -0.05)
            knee.addChildNode(boot)
            hip.addChildNode(knee)
            bodyPivot.addChildNode(hip)
            return (hip, knee)
        }
        let (lHip, lKnee) = makeLeg(-0.125)
        let (rHip, rKnee) = makeLeg(0.125)

        // Floating HP bar
        let hpBg = planeNode(0.72, 0.08, makeBasicMat(UIColor(white: 0, alpha: 0.55), doubleSided: true))
        hpBg.position = SCNVector3(0, 1.98, 0)
        hpBg.constraints = [SCNBillboardConstraint()]
        let hpFill = planeNode(0.68, 0.05, makeBasicMat(UIColor(rgb: 0xef4444), doubleSided: true))
        hpFill.position = SCNVector3(0, 0, 0.005)
        hpBg.addChildNode(hpFill)
        root.addChildNode(hpBg)

        enemyRoot.addChildNode(root)
        return EnemyEntity(id: id, name: name, archetype: archetype, root: root, bodyPivot: bodyPivot,
                           headNode: head, torsoNode: torso, leftHip: lHip, leftKnee: lKnee,
                           rightHip: rHip, rightKnee: rKnee, gunNode: gunNode, muzzleFlash: mFlash,
                           hpBg: hpBg, hpFill: hpFill, pos: spawn, baseTorsoColor: torsoColor)
    }

    private func spawnEnemies(count: Int) {
        for e in enemies { e.root.removeFromParentNode() }
        enemies.removeAll()
        let names = ["Viper", "Scorpion", "Mirage", "Kobra", "Nomad", "Jackal", "Falcon", "Ghost"]
        let archs = EnemyArchetype.allCases
        for i in 0..<count {
            let sp = enemySpawns[i % enemySpawns.count]
            let ent = buildEnemyEntity(id: i + 1, archetype: archs[i % archs.count], spawn: sp, name: names[i % names.count])
            ent.waypointIdx = (i * 2) % patrolWaypoints.count
            enemies.append(ent)
        }
    }

    // MARK: - Game Flow & Physics

    private func startMatch(newMode: GameMode? = nil) {
        if let m = newMode { mode = m }
        kills = 0; deaths = 0; headshots = 0; streak = 0
        roundNum = 1; ctScore = 0; tScore = 0; cash = 4200
        startRound()
    }

    private func startRound() {
        hp = 100; armor = 100
        playerPos = playerSpawn
        playerVelY = 0; playerYaw = 0; playerPitch = 0
        recoilPitch = 0; recoilYaw = 0; isCrouching = false
        zoomStage = 0; scopeView.zoomStage = 0; scopeView.isHidden = true
        cameraNode.camera?.fieldOfView = hudConfig.graphics.fov
        timerSeconds = (mode == .rounds) ? 105 : 180
        resetAmmo()
        isReloading = false; reloadTimer = 0
        let count = (mode == .practice) ? 6 : 5
        spawnEnemies(count: count)
        setPhase(.playing)
        updateHud()
    }

    private func setPhase(_ newPhase: GamePhase) {
        phase = newPhase
        menuOverlay.isHidden = (phase != .menu)
        pauseOverlay.isHidden = (phase != .paused)
        roundEndOverlay.isHidden = (phase != .roundEnd)
        endOverlay.isHidden = !(phase == .victory || phase == .defeat)
        let inGame = (phase == .playing || phase == .roundEnd)
        hudContainer.isHidden = !inGame && !hudEditing
        crosshairView.isHidden = !inGame || zoomStage > 0
        topRightBar.isHidden = (phase == .menu)
        if phase != .playing { fireHeld = false; moveVector = .zero; joystickView.reset() }
        if phase == .victory || phase == .defeat {
            let totalScore = kills * 100 + headshots * 50 + ctScore * 200
            if totalScore > bestScore {
                bestScore = totalScore
                UserDefaults.standard.set(bestScore, forKey: "sandstrike_best_score")
            }
            endTitleLbl.text = (phase == .victory) ? "VICTORY" : "DEFEAT"
            endTitleLbl.textColor = (phase == .victory) ? UIColor(rgb: 0x34d399) : UIColor(rgb: 0xf87171)
            endSubLbl.text = "\(mode.label.uppercased()) • \(ctScore) - \(tScore)"
            endKillsLbl.text = "\(kills)"
            endHsLbl.text = "\(headshots)"
            endScoreLbl.text = "\(totalScore)"
            menuBestLbl.text = "BEST  \(bestScore)"
        }
    }

    private func startLoop() {
        displayLink?.invalidate()
        let link = CADisplayLink(target: self, selector: #selector(onFrame(_:)))
        link.preferredFramesPerSecond = 60
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    private func groundHeightAt(x: Float, z: Float, currentY: Float) -> Float {
        var h: Float = 0
        for r in ramps {
            if x >= r.minX && x <= r.maxX && z >= r.minZ && z <= r.maxZ {
                let t = clampF((r.maxZ - z) / max(0.01, r.maxZ - r.minZ), 0, 1)
                let ry = lerpF(r.startY, r.endY, t)
                if ry <= currentY + 0.65 { h = max(h, ry) }
            }
        }
        for c in colliders {
            if x > c.minX - 0.3 && x < c.maxX + 0.3 && z > c.minZ - 0.3 && z < c.maxZ + 0.3 {
                if c.maxY <= currentY + 0.55 { h = max(h, c.maxY) }
            }
        }
        return h
    }

    private func resolveXZ(_ x: Float, _ z: Float, _ y: Float, radius: Float = 0.48) -> (Float, Float) {
        var nx = clampF(x, -34.2, 34.2)
        var nz = clampF(z, -34.2, 34.2)
        for c in colliders {
            if y + 1.45 <= c.minY || y >= c.maxY - 0.55 { continue }
            let cx = clampF(nx, c.minX, c.maxX)
            let cz = clampF(nz, c.minZ, c.maxZ)
            let dx = nx - cx, dz = nz - cz
            let distSq = dx * dx + dz * dz
            if distSq < radius * radius {
                if distSq > 0.00001 {
                    let dist = sqrtf(distSq)
                    let push = radius - dist
                    nx += (dx / dist) * push
                    nz += (dz / dist) * push
                } else {
                    let l = abs(nx - c.minX), r = abs(c.maxX - nx)
                    let t = abs(nz - c.minZ), b = abs(c.maxZ - nz)
                    let m = min(min(l, r), min(t, b))
                    if m == l { nx = c.minX - radius }
                    else if m == r { nx = c.maxX + radius }
                    else if m == t { nz = c.minZ - radius }
                    else { nz = c.maxZ + radius }
                }
            }
        }
        return (nx, nz)
    }

    private func shadeAt(x: Float, z: Float) -> Float {
        if x > -35.5 && x < -17.5 && z > 7.2 && z < 21.8 { return 0.85 }
        if x > -10.8 && x < -1.2 && z > 15.0 && z < 20.0 { return 0.45 }
        if x > 17.6 && x < 26.4 && z > 3.5 && z < 8.5 { return 0.45 }
        if x > -26.8 && x < -19.2 && z > -8.2 && z < -3.8 { return 0.45 }
        return 0
    }

    private func zoneLabelAt(x: Float, z: Float) -> String {
        if x > 14 && z < -6 { return "Bombsite A" }
        if x > 16 && z >= -6 { return "A Long" }
        if x < -14 && z < -6 { return "Bombsite B" }
        if x < -16 && z >= -6 { return "B Tunnels" }
        if z > 18 { return "CT Spawn" }
        if z < -18 { return "T Spawn" }
        return "Mid Doors"
    }

    private func segmentHitsAABB(_ a: SCNVector3, _ b: SCNVector3, _ c: ColliderAABB) -> Float? {
        let dir = vecSub(b, a)
        var tMin: Float = 0, tMax: Float = 1
        func axis(_ ao: Float, _ ad: Float, _ lo: Float, _ hi: Float) -> Bool {
            if abs(ad) < 1e-6 { return ao >= lo && ao <= hi }
            var t1 = (lo - ao) / ad, t2 = (hi - ao) / ad
            if t1 > t2 { swap(&t1, &t2) }
            tMin = max(tMin, t1); tMax = min(tMax, t2)
            return tMin <= tMax
        }
        if !axis(a.x, dir.x, c.minX, c.maxX) { return nil }
        if !axis(a.y, dir.y, c.minY, c.maxY) { return nil }
        if !axis(a.z, dir.z, c.minZ, c.maxZ) { return nil }
        return tMin >= 0 && tMin <= 1 ? tMin : nil
    }

    private func hasLineOfSight(_ a: SCNVector3, _ b: SCNVector3) -> Bool {
        for c in colliders {
            if segmentHitsAABB(a, b, c) != nil { return false }
        }
        return true
    }

    @objc private func onFrame(_ link: CADisplayLink) {
        let now = link.timestamp
        if lastFrameTime == 0 { lastFrameTime = now; return }
        let dt = Float(min(0.05, now - lastFrameTime))
        lastFrameTime = now

        if phase == .menu {
            let t = Float(now) * 0.14
            cameraPivot.position = SCNVector3(sinf(t) * 16, 4.2, 22 + cosf(t) * 6)
            cameraPivot.eulerAngles = SCNVector3(0, sinf(t) * 0.35, 0)
            cameraNode.eulerAngles = SCNVector3(-0.08, 0, 0)
            vmRoot.isHidden = true
            return
        }
        vmRoot.isHidden = (zoomStage > 0)

        if phase == .roundEnd {
            roundEndTimer -= dt
            if roundEndTimer <= 0 {
                if ctScore >= 3 { setPhase(.victory) }
                else if tScore >= 3 { setPhase(.defeat) }
                else { roundNum += 1; startRound() }
            }
            return
        }

        if phase != .playing || hudEditing { return }

        // Timers & decay
        timerSeconds = max(0, timerSeconds - dt)
        fireCooldown = max(0, fireCooldown - dt)
        hitMarkerAlpha = max(0, hitMarkerAlpha - dt * 4.5)
        damageFlash = max(0, damageFlash - dt * 2.2)
        headshotBanner = max(0, headshotBanner - dt * 1.1)
        muzzleFlashTimer = max(0, muzzleFlashTimer - dt)
        vmKick = max(0, vmKick - dt * 7.5)
        vmKickPitch = max(0, vmKickPitch - dt * 8.0)
        vmEquipProgress = min(1, vmEquipProgress + dt * 3.8)
        vmSlashTimer = max(0, vmSlashTimer - dt)
        recoilPitch = lerpF(recoilPitch, 0, min(1, dt * 8.5))
        recoilYaw = lerpF(recoilYaw, 0, min(1, dt * 8.5))

        if isReloading {
            reloadTimer -= dt
            if reloadTimer <= 0 { finishReload() }
        }

        // Player movement
        let spec = kWeapons[weaponId]!
        let speed: Float = (isCrouching ? 3.5 : 6.4) * spec.moveSpeedMult
        let mx = Float(moveVector.x), my = Float(moveVector.y)
        let fwdX = -sinf(playerYaw), fwdZ = -cosf(playerYaw)
        let rgtX = cosf(playerYaw), rgtZ = -sinf(playerYaw)
        let wishX = (fwdX * (-my) + rgtX * mx)
        let wishZ = (fwdZ * (-my) + rgtZ * mx)
        let wishLen = sqrtf(wishX * wishX + wishZ * wishZ)
        let moveAmt = min(1.0, wishLen)
        if wishLen > 0.05 {
            let nx = wishX / wishLen * speed * moveAmt * dt
            let nz = wishZ / wishLen * speed * moveAmt * dt
            let res = resolveXZ(playerPos.x + nx, playerPos.z + nz, playerPos.y)
            playerPos.x = res.0; playerPos.z = res.1
            bobPhase += dt * (isCrouching ? 6.5 : 10.2) * moveAmt
            stepAccum += dt * moveAmt
            if isGrounded && stepAccum > (isCrouching ? 0.56 : 0.36) {
                stepAccum = 0; audio.playStep()
            }
        } else {
            bobPhase += dt * 1.4
        }

        playerVelY -= 19.5 * dt
        playerPos.y += playerVelY * dt
        let floorY = groundHeightAt(x: playerPos.x, z: playerPos.z, currentY: playerPos.y)
        if playerPos.y <= floorY {
            playerPos.y = floorY; playerVelY = 0; isGrounded = true
        } else { isGrounded = false }

        let targetEye: Float = isCrouching ? 1.08 : 1.62
        eyeHeight = lerpF(eyeHeight, targetEye, min(1, dt * 10))
        camRoll = lerpF(camRoll, -mx * 0.024, min(1, dt * 9))

        let bobY = (wishLen > 0.05 && isGrounded) ? sinf(bobPhase * 2) * 0.042 * moveAmt : sinf(bobPhase) * 0.008
        cameraPivot.position = SCNVector3(playerPos.x, playerPos.y + eyeHeight + bobY, playerPos.z)
        cameraPivot.eulerAngles = SCNVector3(0, playerYaw + recoilYaw, 0)
        cameraNode.eulerAngles = SCNVector3(clampF(playerPitch + recoilPitch, -1.35, 1.35), 0, camRoll)

        // Viewmodel pose & lighting shade dimming
        let targetVm = (zoomStage > 0) ? spec.adsPos : spec.hipPos
        let dropY = (1 - vmEquipProgress) * -0.14
        let slashRot: Float = vmSlashTimer > 0 ? sinf(vmSlashTimer * 18) * 0.65 : 0
        vmRoot.position = vecMul(SCNVector3(targetVm.x + sinf(bobPhase) * 0.006 * moveAmt, targetVm.y + dropY + abs(cosf(bobPhase)) * 0.008 * moveAmt, targetVm.z + vmKick * 0.045), 0.38)
        vmSwayNode.eulerAngles = SCNVector3(vmKickPitch * 0.16 - slashRot * 0.4, -slashRot * 0.7, 0)
        if let muz = vmMuzzles[weaponId] {
            muz.isHidden = muzzleFlashTimer <= 0
            muz.eulerAngles.z += dt * 28
        }
        let sh = shadeAt(x: playerPos.x, z: playerPos.z)
        vmKeyLight.intensity = CGFloat(lerpF(560, 180, sh))

        spreadVisual = lerpF(spreadVisual, clampF(moveAmt * 0.65 + recoilPitch * 8.0, 0, 1), min(1, dt * 12))

        // Firing & Auto-fire
        var shouldFire = fireHeld && (spec.automatic || fireCooldown <= 0)
        if !shouldFire && hudConfig.autoFire && fireCooldown <= 0 && !isReloading {
            if let hit = raycastEnemies(maxDist: spec.range, spread: 0.004), hit.0 != nil {
                shouldFire = true
            }
        }
        if shouldFire { tryFire() }

        updateEnemies(dt)
        updateFX(dt)

        if timerSeconds <= 0 && mode == .rounds {
            tScore += 1
            roundResultText = "TIME UP • T WIN"
            roundEndTimer = 2.4
            setPhase(.roundEnd)
        }

        if now - lastHudTick >= 0.05 {
            lastHudTick = now
            updateHud()
        }
    }

    // MARK: - Combat, Ballistics & FX

    private func cameraForward() -> SCNVector3 {
        let p = clampF(playerPitch + recoilPitch, -1.35, 1.35)
        let y = playerYaw + recoilYaw
        return vecNorm(SCNVector3(-sinf(y) * cosf(p), sinf(p), -cosf(y) * cosf(p)))
    }

    private func raycastEnemies(maxDist: Float, spread: Float) -> (EnemyEntity?, Bool, SCNVector3, Float)? {
        let origin = SCNVector3(playerPos.x, playerPos.y + eyeHeight, playerPos.z)
        var dir = cameraForward()
        dir.x += Float.random(in: -spread...spread)
        dir.y += Float.random(in: -spread...spread)
        dir.z += Float.random(in: -spread...spread)
        dir = vecNorm(dir)
        let endPt = vecAdd(origin, vecMul(dir, maxDist))

        var wallT: Float = 1.0
        for c in colliders {
            if let t = segmentHitsAABB(origin, endPt, c), t < wallT { wallT = t }
        }
        var bestDist = wallT * maxDist
        var hitEnemy: EnemyEntity?
        var hitHead = false
        var hitPoint = vecAdd(origin, vecMul(dir, bestDist))

        func hitSphere(_ center: SCNVector3, _ r: Float) -> Float? {
            let oc = vecSub(origin, center)
            let b = vecDot(oc, dir)
            let c = vecDot(oc, oc) - r * r
            let disc = b * b - c
            if disc < 0 { return nil }
            let t = -b - sqrtf(disc)
            return t > 0.1 ? t : nil
        }

        for e in enemies where e.alive {
            let headCenter = SCNVector3(e.pos.x, e.pos.y + 1.59, e.pos.z)
            if let t = hitSphere(headCenter, 0.24), t < bestDist {
                bestDist = t; hitEnemy = e; hitHead = true; hitPoint = vecAdd(origin, vecMul(dir, t))
            }
            let bodyBox = ColliderAABB(minX: e.pos.x - 0.34, maxX: e.pos.x + 0.34, minY: e.pos.y, maxY: e.pos.y + 1.46, minZ: e.pos.z - 0.34, maxZ: e.pos.z + 0.34, radar: false, isCrate: false)
            if let frac = segmentHitsAABB(origin, endPt, bodyBox) {
                let d = frac * maxDist
                if d < bestDist {
                    bestDist = d; hitEnemy = e; hitHead = false; hitPoint = vecAdd(origin, vecMul(dir, d))
                }
            }
        }
        return (hitEnemy, hitHead, hitPoint, bestDist)
    }

    private func tryFire() {
        let spec = kWeapons[weaponId]!
        if fireCooldown > 0 || isReloading { return }
        if !spec.isMelee {
            let cur = ammoMap[weaponId] ?? 0
            if cur <= 0 { startReload(); return }
            ammoMap[weaponId] = cur - 1
        }
        fireCooldown = 1.0 / spec.fireRate
        audio.playShot(weaponId)
        UIImpactFeedbackGenerator(style: weaponId == .awp ? .heavy : .light).impactOccurred()

        if spec.isMelee { vmSlashTimer = 0.28 }
        else {
            muzzleFlashTimer = spec.suppressed ? 0.03 : 0.06
            vmKick = 1.0; vmKickPitch = 1.0
            recoilPitch += spec.recoilPitch * (zoomStage > 0 ? 0.5 : 1.0)
            recoilYaw += Float.random(in: -spec.recoilYaw...spec.recoilYaw)
        }

        let spread = spec.baseSpread + Float(hypot(moveVector.x, moveVector.y)) * spec.moveSpread * (zoomStage > 0 ? 0.25 : 1.0)
        if let (hitEnemy, isHS, hitPt, _) = raycastEnemies(maxDist: spec.range, spread: spread) {
            if !spec.isMelee {
                let fwd = cameraForward()
                let origin = vecAdd(SCNVector3(playerPos.x, playerPos.y + eyeHeight, playerPos.z), vecMul(fwd, 0.55))
                spawnTracer(from: origin, to: hitPt, color: UIColor(rgb: 0xffd580))
            }
            spawnImpact(at: hitPt, isBlood: hitEnemy != nil)
            if let e = hitEnemy {
                let dmg = spec.damage * (isHS ? spec.headshotMult : 1.0)
                damageEnemy(e, dmg: dmg, headshot: isHS)
            }
        }
        if !spec.isMelee && (ammoMap[weaponId] ?? 0) == 0 {
            startReload()
        }
        if !spec.automatic { fireHeld = false }
    }

    private func startReload() {
        let spec = kWeapons[weaponId]!
        if spec.isMelee || isReloading { return }
        let cur = ammoMap[weaponId] ?? 0
        let res = reserveMap[weaponId] ?? 0
        if cur >= spec.magSize || res <= 0 { return }
        isReloading = true
        reloadTimer = spec.reloadTime
        zoomStage = 0; scopeView.zoomStage = 0; scopeView.isHidden = true
        cameraNode.camera?.fieldOfView = hudConfig.graphics.fov
        audio.playReload()
    }

    private func finishReload() {
        let spec = kWeapons[weaponId]!
        let cur = ammoMap[weaponId] ?? 0
        let res = reserveMap[weaponId] ?? 0
        let need = spec.magSize - cur
        let take = min(need, res)
        ammoMap[weaponId] = cur + take
        reserveMap[weaponId] = res - take
        isReloading = false
        reloadTimer = 0
    }

    private func damageEnemy(_ e: EnemyEntity, dmg: Float, headshot: Bool) {
        e.hp -= dmg
        e.hitFlashTimer = 0.14
        hitMarkerAlpha = 1.0
        hitMarkerHeadshot = headshot
        audio.playHit(headshot: headshot)
        if headshot { headshotBanner = 1.0 }
        let pct = max(0, e.hp / e.maxHp)
        e.hpFill.scale = SCNVector3(max(0.01, pct), 1, 1)

        if e.hp <= 0 && e.alive {
            e.alive = false
            e.deathTimer = 0
            e.hpBg.isHidden = true
            kills += 1; streak += 1
            if headshot { headshots += 1 }
            cash += headshot ? 450 : 300
            addKillFeed(killer: "YOU", victim: e.name, weapon: weaponId, headshot: headshot, isPlayer: true)

            if mode == .rounds {
                if enemies.allSatisfy({ !$0.alive }) {
                    ctScore += 1
                    roundResultText = "CT WIN • ELIMINATED"
                    roundEndTimer = 2.4
                    setPhase(.roundEnd)
                }
            } else if mode == .deathmatch && kills >= targetKills {
                setPhase(.victory)
            }
        }
    }

    private func addKillFeed(killer: String, victim: String, weapon: WeaponId, headshot: Bool, isPlayer: Bool) {
        let entry = KillFeedEntry(id: nextFeedId, killer: killer, victim: victim, weapon: weapon, headshot: headshot, isPlayerKill: isPlayer, timestamp: CACurrentMediaTime())
        nextFeedId += 1
        killFeed.insert(entry, at: 0)
        if killFeed.count > 4 { killFeed.removeLast() }
        rebuildKillFeed()
    }

    private func spawnTracer(from a: SCNVector3, to b: SCNVector3, color: UIColor) {
        if !hudConfig.graphics.effects { return }
        let d = vecSub(b, a)
        let len = vecLen(d)
        guard len > 0.4 else { return }
        let geo = SCNCylinder(radius: 0.014, height: CGFloat(min(len, 16)))
        geo.materials = [makeBasicMat(color)]
        let node = SCNNode(geometry: geo)
        node.position = vecAdd(a, vecMul(d, 0.5))
        node.look(at: b, up: SCNVector3(0, 1, 0), localFront: SCNVector3(0, 1, 0))
        fxRoot.addChildNode(node)
        tracers.append(TracerFX(node: node, life: 0.06))
    }

    private func spawnImpact(at pt: SCNVector3, isBlood: Bool) {
        let count = hudConfig.graphics.effects ? 6 : 2
        let col = isBlood ? UIColor(rgb: 0xdc2626) : UIColor(rgb: 0xffe4ad)
        for _ in 0..<count {
            let n = boxNode(0.055, 0.055, 0.055, makeBasicMat(col))
            n.position = pt
            fxRoot.addChildNode(n)
            let v = SCNVector3(Float.random(in: -3.2...3.2), Float.random(in: 1.0...4.2), Float.random(in: -3.2...3.2))
            particles.append(ParticleFX(node: n, vel: v, life: 0.32, gravity: 11))
        }
    }

    private func updateEnemies(_ dt: Float) {
        let playerEye = SCNVector3(playerPos.x, playerPos.y + eyeHeight, playerPos.z)
        for e in enemies {
            if !e.alive {
                e.deathTimer += dt
                e.bodyPivot.eulerAngles.x = lerpF(e.bodyPivot.eulerAngles.x, -.pi / 2, min(1, dt * 7))
                e.bodyPivot.position.y = lerpF(e.bodyPivot.position.y, -0.18, min(1, dt * 6))
                if (mode == .deathmatch || mode == .practice) && e.deathTimer > 3.2 {
                    let sp = enemySpawns[Int.random(in: 0..<enemySpawns.count)]
                    e.pos = sp; e.hp = e.maxHp; e.alive = true; e.hpBg.isHidden = false
                    e.hpFill.scale = SCNVector3(1, 1, 1)
                    e.bodyPivot.eulerAngles = SCNVector3(0, 0, 0)
                    e.bodyPivot.position = SCNVector3(0, 0, 0)
                    e.root.position = sp
                }
                continue
            }

            e.flashTimer = max(0, e.flashTimer - dt)
            e.hitFlashTimer = max(0, e.hitFlashTimer - dt)
            e.firingRadarTimer = max(0, e.firingRadarTimer - dt)
            e.fireCooldown -= dt
            e.muzzleFlash.isHidden = e.flashTimer <= 0
            let tMat = e.torsoNode.geometry?.firstMaterial
            tMat?.emission.contents = e.hitFlashTimer > 0 ? UIColor(rgb: 0xff5555) : UIColor.black

            let toPlayer = vecSub(playerEye, SCNVector3(e.pos.x, e.pos.y + 1.45, e.pos.z))
            let dist = vecLen(toPlayer)
            let canSee = mode != .practice && dist < 44 && hasLineOfSight(SCNVector3(e.pos.x, e.pos.y + 1.45, e.pos.z), playerEye)

            if canSee {
                let targetYaw = atan2f(-toPlayer.x, -toPlayer.z)
                e.yaw = targetYaw
                if e.fireCooldown <= 0 {
                    e.fireCooldown = Float.random(in: 0.72...1.35)
                    e.flashTimer = 0.08
                    e.firingRadarTimer = 0.6
                    spawnTracer(from: SCNVector3(e.pos.x, e.pos.y + 1.25, e.pos.z), to: playerEye, color: UIColor(rgb: 0xff8a65))
                    if Float.random(in: 0...1) < clampF(0.45 - dist * 0.006, 0.14, 0.42) {
                        var dmg: Float = Float.random(in: 9...16)
                        if armor > 0 { let absA = min(armor, dmg * 0.45); armor -= absA; dmg -= absA * 0.5 }
                        hp -= dmg
                        damageFlash = 1.0
                        damageAngle = atan2f(toPlayer.x, toPlayer.z) - playerYaw
                        if hp <= 0 {
                            deaths += 1; streak = 0
                            if mode == .rounds {
                                tScore += 1
                                roundResultText = "T WIN • ELIMINATED"
                                roundEndTimer = 2.4
                                setPhase(.roundEnd)
                            } else {
                                hp = 100; armor = 100; playerPos = playerSpawn
                            }
                        }
                    }
                }
            } else {
                let wp = patrolWaypoints[e.waypointIdx % patrolWaypoints.count]
                let d = vecSub(wp, e.pos)
                let len = hypot(d.x, d.z)
                if len < 1.2 {
                    e.waypointIdx = (e.waypointIdx + 1) % patrolWaypoints.count
                } else {
                    let spd: Float = (mode == .practice) ? 1.8 : 2.9
                    e.pos.x += (d.x / len) * spd * dt
                    e.pos.z += (d.z / len) * spd * dt
                    e.pos.y = groundHeightAt(x: e.pos.x, z: e.pos.z, currentY: e.pos.y)
                    e.yaw = atan2f(-d.x, -d.z)
                }
            }

            // Biomechanical hip -> knee gait
            let moving = !canSee
            e.walkCycle += dt * (moving ? 6.8 : 1.5)
            let swing = moving ? sinf(e.walkCycle) * 0.52 : 0
            e.leftHip.eulerAngles.x = swing
            e.rightHip.eulerAngles.x = -swing
            e.leftKnee.eulerAngles.x = max(0, -swing * 0.85)
            e.rightKnee.eulerAngles.x = max(0, swing * 0.85)
            e.root.position = e.pos
            e.root.eulerAngles = SCNVector3(0, e.yaw, 0)
        }
    }

    private func updateFX(_ dt: Float) {
        tracers = tracers.filter { tr in
            tr.life -= dt
            tr.node.opacity = CGFloat(max(0, tr.life / tr.maxLife))
            if tr.life <= 0 { tr.node.removeFromParentNode(); return false }
            return true
        }
        particles = particles.filter { p in
            p.life -= dt
            p.vel.y -= p.gravity * dt
            p.node.position = vecAdd(p.node.position, vecMul(p.vel, dt))
            p.node.opacity = CGFloat(max(0, p.life / p.maxLife))
            if p.life <= 0 { p.node.removeFromParentNode(); return false }
            return true
        }
    }

    // MARK: - HUD & Overlays (1:1 HTML Layout)

    private func glassCard(_ v: UIView, radius: CGFloat = 10, alpha: CGFloat = 0.72) {
        v.backgroundColor = UIColor(rgb: 0x0b1120, alpha: alpha)
        v.layer.cornerRadius = radius
        v.layer.borderWidth = 1
        v.layer.borderColor = UIColor(white: 1, alpha: 0.14).cgColor
        v.clipsToBounds = true
    }

    private func makeTactileBtn(_ btn: UIButton, title: String, sub: String? = nil, size: CGFloat) {
        btn.frame = CGRect(x: 0, y: 0, width: size, height: size)
        btn.backgroundColor = UIColor(rgb: 0x0f172a, alpha: 0.72)
        btn.layer.cornerRadius = size / 2
        btn.layer.borderWidth = 1.5
        btn.layer.borderColor = UIColor(white: 1, alpha: 0.25).cgColor
        btn.setTitle(title, for: .normal)
        btn.setTitleColor(.white, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: sub == nil ? 12 : 11, weight: .bold)
    }

    private func buildUI() {
        damageArcView.frame = view.bounds
        view.addSubview(damageArcView)
        scopeView.frame = view.bounds
        view.addSubview(scopeView)
        crosshairView.frame = view.bounds
        view.addSubview(crosshairView)

        hudContainer.frame = view.bounds
        hudContainer.isUserInteractionEnabled = true
        view.addSubview(hudContainer)

        // Joystick
        joystickView.onChange = { [weak self] v in self?.moveVector = v }
        hudContainer.addSubview(joystickView)
        hudMap[.joystick] = joystickView

        // Radar + Zone & Cash beside it
        radarWrap.frame = CGRect(x: 0, y: 0, width: 210, height: 100)
        radarView.frame = CGRect(x: 0, y: 0, width: 96, height: 96)
        radarView.colliders = colliders
        radarWrap.addSubview(radarView)
        zoneLbl.frame = CGRect(x: 104, y: 18, width: 106, height: 22)
        zoneLbl.font = .systemFont(ofSize: 12, weight: .heavy)
        zoneLbl.textColor = .white
        radarWrap.addSubview(zoneLbl)
        cashLbl.frame = CGRect(x: 104, y: 40, width: 106, height: 24)
        cashLbl.font = .monospacedDigitSystemFont(ofSize: 16, weight: .black)
        cashLbl.textColor = UIColor(rgb: 0x34d399)
        radarWrap.addSubview(cashLbl)
        hudContainer.addSubview(radarWrap)
        hudMap[.radar] = radarWrap

        // Scoreboard CT | Timer / R1/5 | T
        scoreboardWrap.frame = CGRect(x: 0, y: 0, width: 204, height: 44)
        glassCard(scoreboardWrap, radius: 10, alpha: 0.78)
        ctScoreLbl.frame = CGRect(x: 0, y: 0, width: 52, height: 44)
        ctScoreLbl.textAlignment = .center
        ctScoreLbl.font = .monospacedDigitSystemFont(ofSize: 20, weight: .black)
        ctScoreLbl.textColor = UIColor(rgb: 0x38bdf8)
        tScoreLbl.frame = CGRect(x: 152, y: 0, width: 52, height: 44)
        tScoreLbl.textAlignment = .center
        tScoreLbl.font = .monospacedDigitSystemFont(ofSize: 20, weight: .black)
        tScoreLbl.textColor = UIColor(rgb: 0xf59e0b)
        timerLbl.frame = CGRect(x: 52, y: 4, width: 100, height: 22)
        timerLbl.textAlignment = .center
        timerLbl.font = .monospacedDigitSystemFont(ofSize: 15, weight: .bold)
        timerLbl.textColor = .white
        roundLbl.frame = CGRect(x: 52, y: 24, width: 100, height: 16)
        roundLbl.textAlignment = .center
        roundLbl.font = .systemFont(ofSize: 10, weight: .bold)
        roundLbl.textColor = UIColor(rgb: 0x94a3b8)
        scoreboardWrap.addSubview(ctScoreLbl); scoreboardWrap.addSubview(timerLbl)
        scoreboardWrap.addSubview(roundLbl); scoreboardWrap.addSubview(tScoreLbl)
        hudContainer.addSubview(scoreboardWrap)
        hudMap[.scoreboard] = scoreboardWrap

        // Vitals (+ HP | Shield Armor)
        vitalsWrap.frame = CGRect(x: 0, y: 0, width: 168, height: 42)
        glassCard(vitalsWrap, radius: 10, alpha: 0.78)
        hpLbl.frame = CGRect(x: 10, y: 0, width: 74, height: 42)
        hpLbl.font = .monospacedDigitSystemFont(ofSize: 19, weight: .black)
        hpLbl.textColor = UIColor(rgb: 0x4ade80)
        armorLbl.frame = CGRect(x: 86, y: 0, width: 72, height: 42)
        armorLbl.font = .monospacedDigitSystemFont(ofSize: 19, weight: .black)
        armorLbl.textColor = UIColor(rgb: 0x60a5fa)
        vitalsWrap.addSubview(hpLbl); vitalsWrap.addSubview(armorLbl)
        hudContainer.addSubview(vitalsWrap)
        hudMap[.vitals] = vitalsWrap

        // Ammo Pill + Reload Bar + Weapon Strip
        weaponsWrap.frame = CGRect(x: 0, y: 0, width: 320, height: 68)
        ammoLbl.frame = CGRect(x: 90, y: 0, width: 76, height: 24)
        ammoLbl.textAlignment = .right
        ammoLbl.font = .monospacedDigitSystemFont(ofSize: 20, weight: .black)
        ammoLbl.textColor = .white
        reserveLbl.frame = CGRect(x: 170, y: 5, width: 62, height: 18)
        reserveLbl.font = .monospacedDigitSystemFont(ofSize: 13, weight: .bold)
        reserveLbl.textColor = UIColor(rgb: 0x94a3b8)
        reloadBarBg.frame = CGRect(x: 98, y: 25, width: 124, height: 4)
        reloadBarBg.backgroundColor = UIColor(white: 1, alpha: 0.16)
        reloadBarBg.layer.cornerRadius = 2
        reloadBarBg.isHidden = true
        reloadBarFill.frame = CGRect(x: 0, y: 0, width: 0, height: 4)
        reloadBarFill.backgroundColor = UIColor(rgb: 0xf59e0b)
        reloadBarFill.layer.cornerRadius = 2
        reloadBarBg.addSubview(reloadBarFill)
        weaponsWrap.addSubview(ammoLbl); weaponsWrap.addSubview(reserveLbl); weaponsWrap.addSubview(reloadBarBg)

        let strip = UIStackView()
        strip.frame = CGRect(x: 0, y: 34, width: 320, height: 32)
        strip.spacing = 4; strip.distribution = .fillEqually
        for id in kWeaponOrder {
            let b = UIButton(type: .system)
            b.tag = kWeaponOrder.firstIndex(of: id) ?? 0
            b.layer.cornerRadius = 6
            b.layer.borderWidth = 1
            b.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold)
            b.setTitle(kWeapons[id]?.shortName, for: .normal)
            b.addTarget(self, action: #selector(onWeaponTap(_:)), for: .touchUpInside)
            strip.addArrangedSubview(b)
            weaponBtns[id] = b
        }
        weaponsWrap.addSubview(strip)
        hudContainer.addSubview(weaponsWrap)
        hudMap[.weapons] = weaponsWrap

        // Circular Amber Fire Button
        fireBtn.frame = CGRect(x: 0, y: 0, width: 82, height: 82)
        fireBtn.backgroundColor = UIColor(rgb: 0xf59e0b, alpha: 0.85)
        fireBtn.layer.cornerRadius = 41
        fireBtn.layer.borderWidth = 3
        fireBtn.layer.borderColor = UIColor(rgb: 0xfef3c7, alpha: 0.8).cgColor
        fireBtn.setImage(UIImage(systemName: "scope")?.withConfiguration(UIImage.SymbolConfiguration(pointSize: 28, weight: .bold)), for: .normal)
        fireBtn.tintColor = .white
        fireBtn.addTarget(self, action: #selector(onFireDown), for: .touchDown)
        fireBtn.addTarget(self, action: #selector(onFireUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        hudContainer.addSubview(fireBtn)
        hudMap[.fire] = fireBtn

        makeTactileBtn(scopeBtn, title: "ADS", size: 58)
        scopeBtn.addTarget(self, action: #selector(onScopeTap), for: .touchUpInside)
        hudContainer.addSubview(scopeBtn)
        hudMap[.scope] = scopeBtn

        makeTactileBtn(reloadBtn, title: "R", size: 50)
        reloadBtn.addTarget(self, action: #selector(onReloadTap), for: .touchUpInside)
        hudContainer.addSubview(reloadBtn)
        hudMap[.reload] = reloadBtn

        makeTactileBtn(jumpBtn, title: "▲", size: 50)
        jumpBtn.addTarget(self, action: #selector(onJumpTap), for: .touchUpInside)
        hudContainer.addSubview(jumpBtn)
        hudMap[.jump] = jumpBtn

        makeTactileBtn(crouchBtn, title: "▼", size: 50)
        crouchBtn.addTarget(self, action: #selector(onCrouchTap), for: .touchUpInside)
        hudContainer.addSubview(crouchBtn)
        hudMap[.crouch] = crouchBtn

        // Top-right Icon Bar (HUD / Mute / Pause)
        topRightBar.axis = .horizontal; topRightBar.spacing = 8
        topRightBar.translatesAutoresizingMaskIntoConstraints = false
        let hudOpenBtn = UIButton(type: .system)
        hudOpenBtn.setImage(UIImage(systemName: "slider.horizontal.3"), for: .normal)
        hudOpenBtn.tintColor = .white
        glassCard(hudOpenBtn, radius: 8, alpha: 0.72)
        hudOpenBtn.addTarget(self, action: #selector(onOpenHudEditor), for: .touchUpInside)

        muteBtn.setImage(UIImage(systemName: "speaker.wave.2.fill"), for: .normal)
        muteBtn.tintColor = .white
        glassCard(muteBtn, radius: 8, alpha: 0.72)
        muteBtn.addTarget(self, action: #selector(onToggleMute), for: .touchUpInside)

        let pauseBtn = UIButton(type: .system)
        pauseBtn.setImage(UIImage(systemName: "pause.fill"), for: .normal)
        pauseBtn.tintColor = .white
        glassCard(pauseBtn, radius: 8, alpha: 0.72)
        pauseBtn.addTarget(self, action: #selector(onPauseTap), for: .touchUpInside)

        for b in [hudOpenBtn, muteBtn, pauseBtn] {
            b.translatesAutoresizingMaskIntoConstraints = false
            b.widthAnchor.constraint(equalToConstant: 36).isActive = true
            b.heightAnchor.constraint(equalToConstant: 36).isActive = true
            topRightBar.addArrangedSubview(b)
        }
        view.addSubview(topRightBar)
        NSLayoutConstraint.activate([
            topRightBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            topRightBar.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -12),
        ])

        // Kill Feed & Headshot Banner
        killFeedStack.axis = .vertical; killFeedStack.spacing = 4; killFeedStack.alignment = .trailing
        killFeedStack.translatesAutoresizingMaskIntoConstraints = false
        killFeedStack.isUserInteractionEnabled = false
        hudContainer.addSubview(killFeedStack)
        NSLayoutConstraint.activate([
            killFeedStack.topAnchor.constraint(equalTo: topRightBar.bottomAnchor, constant: 8),
            killFeedStack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -12),
        ])

        headshotBannerLbl.text = "HEADSHOT"
        headshotBannerLbl.font = .systemFont(ofSize: 20, weight: .black)
        headshotBannerLbl.textColor = UIColor(rgb: 0xffd166)
        headshotBannerLbl.textAlignment = .center
        headshotBannerLbl.alpha = 0
        headshotBannerLbl.translatesAutoresizingMaskIntoConstraints = false
        hudContainer.addSubview(headshotBannerLbl)
        NSLayoutConstraint.activate([
            headshotBannerLbl.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            headshotBannerLbl.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: -68),
        ])

        buildOverlays()
    }

    private func buildOverlays() {
        // Frameless Bottom-Left Menu Overlay
        menuOverlay.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(menuOverlay)
        NSLayoutConstraint.activate([
            menuOverlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            menuOverlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            menuOverlay.topAnchor.constraint(equalTo: view.topAnchor),
            menuOverlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        let menuStack = UIStackView()
        menuStack.axis = .vertical; menuStack.spacing = 10; menuStack.alignment = .leading
        menuStack.translatesAutoresizingMaskIntoConstraints = false
        menuOverlay.addSubview(menuStack)
        NSLayoutConstraint.activate([
            menuStack.leadingAnchor.constraint(equalTo: menuOverlay.safeAreaLayoutGuide.leadingAnchor, constant: 28),
            menuStack.bottomAnchor.constraint(equalTo: menuOverlay.safeAreaLayoutGuide.bottomAnchor, constant: -24),
        ])

        let subTag = UILabel()
        subTag.text = "DUST ARENA"
        subTag.font = .systemFont(ofSize: 12, weight: .heavy)
        subTag.textColor = UIColor(rgb: 0xf59e0b)
        menuBestLbl.text = "BEST  \(bestScore)"
        menuBestLbl.font = .monospacedDigitSystemFont(ofSize: 11, weight: .bold)
        menuBestLbl.textColor = UIColor(white: 1, alpha: 0.72)
        let topTag = UIStackView(arrangedSubviews: [subTag, menuBestLbl]); topTag.spacing = 14
        menuStack.addArrangedSubview(topTag)

        let title = UILabel()
        title.text = "SANDSTRIKE"
        title.font = .systemFont(ofSize: 44, weight: .black)
        title.textColor = .white
        menuStack.addArrangedSubview(title)

        let modeRow = UIStackView(); modeRow.spacing = 8
        for m in GameMode.allCases {
            let b = UIButton(type: .system)
            b.tag = GameMode.allCases.firstIndex(of: m) ?? 0
            b.setTitle("  \(m.label)  ", for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 12, weight: .bold)
            b.layer.cornerRadius = 8; b.layer.borderWidth = 1
            b.heightAnchor.constraint(equalToConstant: 32).isActive = true
            b.addTarget(self, action: #selector(onModeTap(_:)), for: .touchUpInside)
            modeButtons[m] = b
            modeRow.addArrangedSubview(b)
        }
        menuStack.addArrangedSubview(modeRow)
        refreshModeButtons()

        let ctaRow = UIStackView(); ctaRow.spacing = 10
        let playBtn = UIButton(type: .system)
        playBtn.setTitle("  PLAY  ", for: .normal)
        playBtn.setTitleColor(.black, for: .normal)
        playBtn.titleLabel?.font = .systemFont(ofSize: 15, weight: .black)
        playBtn.backgroundColor = UIColor(rgb: 0xf59e0b)
        playBtn.layer.cornerRadius = 10
        playBtn.widthAnchor.constraint(equalToConstant: 124).isActive = true
        playBtn.heightAnchor.constraint(equalToConstant: 42).isActive = true
        playBtn.addTarget(self, action: #selector(onPlayTap), for: .touchUpInside)

        let hudBtn = UIButton(type: .system)
        hudBtn.setTitle("  HUD  ", for: .normal)
        hudBtn.setTitleColor(.white, for: .normal)
        hudBtn.titleLabel?.font = .systemFont(ofSize: 13, weight: .bold)
        glassCard(hudBtn, radius: 10, alpha: 0.72)
        hudBtn.heightAnchor.constraint(equalToConstant: 42).isActive = true
        hudBtn.addTarget(self, action: #selector(onOpenHudEditor), for: .touchUpInside)

        let gfxBtn = UIButton(type: .system)
        gfxBtn.setTitle("  Graphics  ", for: .normal)
        gfxBtn.setTitleColor(.white, for: .normal)
        gfxBtn.titleLabel?.font = .systemFont(ofSize: 13, weight: .bold)
        glassCard(gfxBtn, radius: 10, alpha: 0.72)
        gfxBtn.heightAnchor.constraint(equalToConstant: 42).isActive = true
        gfxBtn.addTarget(self, action: #selector(onOpenGraphicsEditor), for: .touchUpInside)

        ctaRow.addArrangedSubview(playBtn); ctaRow.addArrangedSubview(hudBtn); ctaRow.addArrangedSubview(gfxBtn)
        menuStack.addArrangedSubview(ctaRow)

        // Round End Banner
        roundEndOverlay.translatesAutoresizingMaskIntoConstraints = false
        roundEndOverlay.backgroundColor = UIColor(white: 0, alpha: 0.25)
        roundEndOverlay.isUserInteractionEnabled = false
        roundEndLbl.font = .systemFont(ofSize: 28, weight: .black)
        roundEndLbl.textColor = .white; roundEndLbl.textAlignment = .center
        roundEndLbl.translatesAutoresizingMaskIntoConstraints = false
        roundEndOverlay.addSubview(roundEndLbl)
        view.addSubview(roundEndOverlay)
        NSLayoutConstraint.activate([
            roundEndOverlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            roundEndOverlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            roundEndOverlay.topAnchor.constraint(equalTo: view.topAnchor),
            roundEndOverlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            roundEndLbl.centerXAnchor.constraint(equalTo: roundEndOverlay.centerXAnchor),
            roundEndLbl.centerYAnchor.constraint(equalTo: roundEndOverlay.centerYAnchor),
        ])

        // Pause Card
        pauseOverlay.translatesAutoresizingMaskIntoConstraints = false
        pauseOverlay.backgroundColor = UIColor(white: 0, alpha: 0.45)
        let pCard = UIView(); glassCard(pCard, radius: 16, alpha: 0.90)
        pCard.translatesAutoresizingMaskIntoConstraints = false
        let pTitle = UILabel(); pTitle.text = "PAUSED"; pTitle.font = .systemFont(ofSize: 24, weight: .black); pTitle.textColor = .white; pTitle.textAlignment = .center
        let rBtn = UIButton(type: .system); rBtn.setTitle("RESUME", for: .normal); rBtn.backgroundColor = UIColor(rgb: 0xf59e0b); rBtn.setTitleColor(.black, for: .normal); rBtn.titleLabel?.font = .systemFont(ofSize: 14, weight: .black); rBtn.layer.cornerRadius = 8; rBtn.addTarget(self, action: #selector(onResumeTap), for: .touchUpInside)
        let mBtn = UIButton(type: .system); mBtn.setTitle("MAIN MENU", for: .normal); mBtn.setTitleColor(.white, for: .normal); mBtn.backgroundColor = UIColor(white: 1, alpha: 0.12); mBtn.layer.cornerRadius = 8; mBtn.addTarget(self, action: #selector(onMenuTap), for: .touchUpInside)
        let pStack = UIStackView(arrangedSubviews: [pTitle, rBtn, mBtn]); pStack.axis = .vertical; pStack.spacing = 12; pStack.translatesAutoresizingMaskIntoConstraints = false
        rBtn.heightAnchor.constraint(equalToConstant: 40).isActive = true
        mBtn.heightAnchor.constraint(equalToConstant: 38).isActive = true
        pCard.addSubview(pStack); pauseOverlay.addSubview(pCard); view.addSubview(pauseOverlay)
        NSLayoutConstraint.activate([
            pauseOverlay.leadingAnchor.constraint(equalTo: view.leadingAnchor), pauseOverlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            pauseOverlay.topAnchor.constraint(equalTo: view.topAnchor), pauseOverlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            pCard.centerXAnchor.constraint(equalTo: pauseOverlay.centerXAnchor), pCard.centerYAnchor.constraint(equalTo: pauseOverlay.centerYAnchor),
            pCard.widthAnchor.constraint(equalToConstant: 240),
            pStack.leadingAnchor.constraint(equalTo: pCard.leadingAnchor, constant: 20), pStack.trailingAnchor.constraint(equalTo: pCard.trailingAnchor, constant: -20),
            pStack.topAnchor.constraint(equalTo: pCard.topAnchor, constant: 20), pStack.bottomAnchor.constraint(equalTo: pCard.bottomAnchor, constant: -20),
        ])

        // End Summary (3 Columns)
        endOverlay.translatesAutoresizingMaskIntoConstraints = false
        endOverlay.backgroundColor = UIColor(white: 0, alpha: 0.55)
        let eCard = UIView(); glassCard(eCard, radius: 16, alpha: 0.92); eCard.translatesAutoresizingMaskIntoConstraints = false
        endTitleLbl.font = .systemFont(ofSize: 30, weight: .black); endTitleLbl.textAlignment = .center
        endSubLbl.font = .systemFont(ofSize: 12, weight: .bold); endSubLbl.textColor = UIColor(rgb: 0x94a3b8); endSubLbl.textAlignment = .center
        func statCol(_ title: String, _ val: UILabel) -> UIStackView {
            let t = UILabel(); t.text = title; t.font = .systemFont(ofSize: 10, weight: .bold); t.textColor = UIColor(rgb: 0x94a3b8); t.textAlignment = .center
            val.font = .monospacedDigitSystemFont(ofSize: 22, weight: .black); val.textColor = .white; val.textAlignment = .center
            let s = UIStackView(arrangedSubviews: [val, t]); s.axis = .vertical; s.spacing = 2; return s
        }
        let cols = UIStackView(arrangedSubviews: [statCol("KILLS", endKillsLbl), statCol("HEADSHOTS", endHsLbl), statCol("SCORE", endScoreLbl)])
        cols.distribution = .fillEqually
        let retryBtn = UIButton(type: .system); retryBtn.setTitle("PLAY AGAIN", for: .normal); retryBtn.backgroundColor = UIColor(rgb: 0xf59e0b); retryBtn.setTitleColor(.black, for: .normal); retryBtn.titleLabel?.font = .systemFont(ofSize: 14, weight: .black); retryBtn.layer.cornerRadius = 8; retryBtn.heightAnchor.constraint(equalToConstant: 40).isActive = true; retryBtn.addTarget(self, action: #selector(onPlayTap), for: .touchUpInside)
        let backMenuBtn = UIButton(type: .system); backMenuBtn.setTitle("MENU", for: .normal); backMenuBtn.setTitleColor(.white, for: .normal); backMenuBtn.backgroundColor = UIColor(white: 1, alpha: 0.12); backMenuBtn.layer.cornerRadius = 8; backMenuBtn.heightAnchor.constraint(equalToConstant: 36).isActive = true; backMenuBtn.addTarget(self, action: #selector(onMenuTap), for: .touchUpInside)
        let eStack = UIStackView(arrangedSubviews: [endTitleLbl, endSubLbl, cols, retryBtn, backMenuBtn])
        eStack.axis = .vertical; eStack.spacing = 12; eStack.translatesAutoresizingMaskIntoConstraints = false
        eCard.addSubview(eStack); endOverlay.addSubview(eCard); view.addSubview(endOverlay)
        NSLayoutConstraint.activate([
            endOverlay.leadingAnchor.constraint(equalTo: view.leadingAnchor), endOverlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            endOverlay.topAnchor.constraint(equalTo: view.topAnchor), endOverlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            eCard.centerXAnchor.constraint(equalTo: endOverlay.centerXAnchor), eCard.centerYAnchor.constraint(equalTo: endOverlay.centerYAnchor),
            eCard.widthAnchor.constraint(equalToConstant: 310),
            eStack.leadingAnchor.constraint(equalTo: eCard.leadingAnchor, constant: 20), eStack.trailingAnchor.constraint(equalTo: eCard.trailingAnchor, constant: -20),
            eStack.topAnchor.constraint(equalTo: eCard.topAnchor, constant: 20), eStack.bottomAnchor.constraint(equalTo: eCard.bottomAnchor, constant: -20),
        ])
    }

    // MARK: - Interactive 3-Tab Editor (HUD Layout / Crosshair & Aim / Graphics)

    private func makeSliderRow(_ lbl: UILabel, _ minV: Float, _ maxV: Float, _ slider: UISlider, _ action: Selector) -> UIView {
        let row = UIStackView(); row.axis = .vertical; row.spacing = 2
        lbl.font = .monospacedDigitSystemFont(ofSize: 11, weight: .bold)
        lbl.textColor = UIColor(white: 1, alpha: 0.9)
        slider.minimumValue = minV; slider.maximumValue = maxV
        slider.tintColor = UIColor(rgb: 0xf59e0b)
        slider.addTarget(self, action: action, for: .valueChanged)
        row.addArrangedSubview(lbl); row.addArrangedSubview(slider)
        return row
    }

    private func buildEditorPanel() {
        editorOverlay.frame = view.bounds
        editorOverlay.translatesAutoresizingMaskIntoConstraints = false
        editorOverlay.backgroundColor = UIColor(white: 0, alpha: 0.10)
        editorOverlay.isHidden = true

        editorGridView.frame = view.bounds
        editorGridView.isUserInteractionEnabled = false
        editorOverlay.addSubview(editorGridView)

        glassCard(editorPanel, radius: 14, alpha: 0.88)
        editorPanel.translatesAutoresizingMaskIntoConstraints = false
        editorOverlay.addSubview(editorPanel)

        let tabBar = UIStackView(); tabBar.spacing = 6; tabBar.distribution = .fillEqually
        tabBar.translatesAutoresizingMaskIntoConstraints = false
        for (i, name) in ["HUD Layout", "Crosshair", "Graphics"].enumerated() {
            let b = UIButton(type: .system)
            b.tag = i; b.setTitle(name, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 11, weight: .bold)
            b.layer.cornerRadius = 7
            b.addTarget(self, action: #selector(onEditorTabTap(_:)), for: .touchUpInside)
            tabBar.addArrangedSubview(b)
            editorTabBtns.append(b)
        }
        let closeBtn = UIButton(type: .system)
        closeBtn.setTitle("Done", for: .normal)
        closeBtn.setTitleColor(.black, for: .normal)
        closeBtn.titleLabel?.font = .systemFont(ofSize: 12, weight: .black)
        closeBtn.backgroundColor = UIColor(rgb: 0xf59e0b)
        closeBtn.layer.cornerRadius = 7
        closeBtn.translatesAutoresizingMaskIntoConstraints = false
        closeBtn.addTarget(self, action: #selector(onCloseEditor), for: .touchUpInside)

        editorPanel.addSubview(tabBar)
        editorPanel.addSubview(closeBtn)

        // Panel 1: HUD Layout
        edSelTitleLbl.font = .systemFont(ofSize: 12, weight: .black); edSelTitleLbl.textColor = UIColor(rgb: 0xf59e0b)
        edVisBtn.setTitle("Shown", for: .normal); edVisBtn.titleLabel?.font = .systemFont(ofSize: 11, weight: .bold)
        edVisBtn.setTitleColor(.white, for: .normal); edVisBtn.backgroundColor = UIColor(white: 1, alpha: 0.14); edVisBtn.layer.cornerRadius = 6
        edVisBtn.addTarget(self, action: #selector(onToggleHudVis), for: .touchUpInside)
        let resetHudBtn = UIButton(type: .system)
        resetHudBtn.setTitle("Reset", for: .normal); resetHudBtn.titleLabel?.font = .systemFont(ofSize: 11, weight: .bold)
        resetHudBtn.setTitleColor(.white, for: .normal); resetHudBtn.backgroundColor = UIColor(rgb: 0xef4444, alpha: 0.6); resetHudBtn.layer.cornerRadius = 6
        resetHudBtn.addTarget(self, action: #selector(onResetHud), for: .touchUpInside)
        let lTop = UIStackView(arrangedSubviews: [edSelTitleLbl, edVisBtn, resetHudBtn]); lTop.spacing = 6; lTop.distribution = .fillEqually
        let lStack = UIStackView(arrangedSubviews: [
            lTop,
            makeSliderRow(edScaleLbl, 0.5, 1.6, edScaleSlider, #selector(onHudSliderChanged)),
            makeSliderRow(edOpacityLbl, 0.25, 1.0, edOpacitySlider, #selector(onHudSliderChanged)),
        ])
        lStack.axis = .vertical; lStack.spacing = 8; lStack.translatesAutoresizingMaskIntoConstraints = false
        editorPanelLayout.addSubview(lStack)

        // Panel 2: Crosshair & Aim
        let cRow = UIStackView(); cRow.spacing = 6; cRow.distribution = .fill
        for (i, hex) in kCrosshairColors.enumerated() {
            let b = UIButton(type: .system); b.tag = i
            b.backgroundColor = UIColor(hex: hex); b.layer.cornerRadius = 11; b.layer.borderColor = UIColor.white.cgColor
            b.widthAnchor.constraint(equalToConstant: 22).isActive = true
            b.heightAnchor.constraint(equalToConstant: 22).isActive = true
            b.addTarget(self, action: #selector(onColorTap(_:)), for: .touchUpInside)
            cRow.addArrangedSubview(b); edColorBtns.append(b)
        }
        edDotBtn.setTitle("Dot", for: .normal); edDotBtn.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); edDotBtn.layer.cornerRadius = 6
        edDotBtn.addTarget(self, action: #selector(onDotToggle), for: .touchUpInside)
        edAutoBtn.setTitle("Auto", for: .normal); edAutoBtn.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); edAutoBtn.layer.cornerRadius = 6
        edAutoBtn.addTarget(self, action: #selector(onAutoToggle), for: .touchUpInside)
        cRow.addArrangedSubview(edDotBtn); cRow.addArrangedSubview(edAutoBtn)
        let chSliders = UIStackView(arrangedSubviews: [
            cRow,
            makeSliderRow(edChSizeLbl, 4, 18, edChSizeSlider, #selector(onCrosshairSlider)),
            makeSliderRow(edChGapLbl, 2, 14, edChGapSlider, #selector(onCrosshairSlider)),
            makeSliderRow(edChThickLbl, 1, 4, edChThickSlider, #selector(onCrosshairSlider)),
            makeSliderRow(edSensLbl, 0.4, 2.4, edSensSlider, #selector(onSensChanged)),
        ])
        chSliders.axis = .vertical; chSliders.spacing = 6; chSliders.translatesAutoresizingMaskIntoConstraints = false
        editorPanelCrosshair.addSubview(chSliders)

        // Panel 3: Graphics
        let pRow = UIStackView(); pRow.spacing = 4; pRow.distribution = .fillEqually
        let pList: [GraphicsPreset] = [.low, .medium, .high, .ultra]
        for (i, pr) in pList.enumerated() {
            let b = UIButton(type: .system); b.tag = i; b.setTitle(pr.rawValue.uppercased(), for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); b.layer.cornerRadius = 6
            b.addTarget(self, action: #selector(onPresetTap(_:)), for: .touchUpInside)
            pRow.addArrangedSubview(b); edPresetBtns.append(b)
        }
        edFxBtn.setTitle("FX", for: .normal); edFxBtn.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); edFxBtn.layer.cornerRadius = 6
        edFxBtn.addTarget(self, action: #selector(onFxToggle), for: .touchUpInside)
        pRow.addArrangedSubview(edFxBtn)

        let sRow = UIStackView(); sRow.spacing = 4; sRow.distribution = .fillEqually
        for (i, t) in ["OFF", "1K", "2K", "4K"].enumerated() {
            let b = UIButton(type: .system); b.tag = i; b.setTitle("SH \(t)", for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); b.layer.cornerRadius = 6
            b.addTarget(self, action: #selector(onShadowTap(_:)), for: .touchUpInside)
            sRow.addArrangedSubview(b); edShadowBtns.append(b)
        }
        let tRow = UIStackView(); tRow.spacing = 4; tRow.distribution = .fillEqually
        for (i, t) in TimeOfDay.allCases.enumerated() {
            let b = UIButton(type: .system); b.tag = i; b.setTitle(t.label, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); b.layer.cornerRadius = 6
            b.addTarget(self, action: #selector(onTodTap(_:)), for: .touchUpInside)
            tRow.addArrangedSubview(b); edTodBtns.append(b)
        }

        let gMain = UIStackView(arrangedSubviews: [
            pRow, sRow, tRow,
            makeSliderRow(edResLbl, 0.5, 1.35, edResSlider, #selector(onGfxSlider)),
            makeSliderRow(edFovLbl, 65, 100, edFovSlider, #selector(onGfxSlider)),
            makeSliderRow(edExpLbl, 0.75, 1.4, edExpSlider, #selector(onGfxSlider)),
            makeSliderRow(edFogLbl, 0, 1.5, edFogSlider, #selector(onGfxSlider)),
            makeSliderRow(edEnvLbl, 0.4, 1.6, edEnvSlider, #selector(onGfxSlider)),
        ])
        gMain.axis = .vertical; gMain.spacing = 5; gMain.translatesAutoresizingMaskIntoConstraints = false
        editorPanelGraphics.addSubview(gMain)

        for p in [editorPanelLayout, editorPanelCrosshair, editorPanelGraphics] {
            p.translatesAutoresizingMaskIntoConstraints = false
            editorPanel.addSubview(p)
        }
        NSLayoutConstraint.activate([
            editorOverlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            editorOverlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            editorOverlay.topAnchor.constraint(equalTo: view.topAnchor),
            editorOverlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            editorPanel.centerXAnchor.constraint(equalTo: editorOverlay.centerXAnchor),
            editorPanel.topAnchor.constraint(equalTo: editorOverlay.safeAreaLayoutGuide.topAnchor, constant: 10),
            editorPanel.widthAnchor.constraint(equalToConstant: 368),

            tabBar.leadingAnchor.constraint(equalTo: editorPanel.leadingAnchor, constant: 10),
            tabBar.topAnchor.constraint(equalTo: editorPanel.topAnchor, constant: 10),
            tabBar.trailingAnchor.constraint(equalTo: closeBtn.leadingAnchor, constant: -8),
            tabBar.heightAnchor.constraint(equalToConstant: 30),

            closeBtn.trailingAnchor.constraint(equalTo: editorPanel.trailingAnchor, constant: -10),
            closeBtn.topAnchor.constraint(equalTo: editorPanel.topAnchor, constant: 10),
            closeBtn.widthAnchor.constraint(equalToConstant: 58),
            closeBtn.heightAnchor.constraint(equalToConstant: 30),

            editorPanelLayout.leadingAnchor.constraint(equalTo: editorPanel.leadingAnchor, constant: 12),
            editorPanelLayout.trailingAnchor.constraint(equalTo: editorPanel.trailingAnchor, constant: -12),
            editorPanelLayout.topAnchor.constraint(equalTo: tabBar.bottomAnchor, constant: 10),
            editorPanelLayout.bottomAnchor.constraint(equalTo: editorPanel.bottomAnchor, constant: -12),

            lStack.leadingAnchor.constraint(equalTo: editorPanelLayout.leadingAnchor),
            lStack.trailingAnchor.constraint(equalTo: editorPanelLayout.trailingAnchor),
            lStack.topAnchor.constraint(equalTo: editorPanelLayout.topAnchor),
            lStack.bottomAnchor.constraint(equalTo: editorPanelLayout.bottomAnchor),

            editorPanelCrosshair.leadingAnchor.constraint(equalTo: editorPanel.leadingAnchor, constant: 12),
            editorPanelCrosshair.trailingAnchor.constraint(equalTo: editorPanel.trailingAnchor, constant: -12),
            editorPanelCrosshair.topAnchor.constraint(equalTo: tabBar.bottomAnchor, constant: 10),
            editorPanelCrosshair.bottomAnchor.constraint(equalTo: editorPanel.bottomAnchor, constant: -12),

            chSliders.leadingAnchor.constraint(equalTo: editorPanelCrosshair.leadingAnchor),
            chSliders.trailingAnchor.constraint(equalTo: editorPanelCrosshair.trailingAnchor),
            chSliders.topAnchor.constraint(equalTo: editorPanelCrosshair.topAnchor),
            chSliders.bottomAnchor.constraint(equalTo: editorPanelCrosshair.bottomAnchor),

            editorPanelGraphics.leadingAnchor.constraint(equalTo: editorPanel.leadingAnchor, constant: 12),
            editorPanelGraphics.trailingAnchor.constraint(equalTo: editorPanel.trailingAnchor, constant: -12),
            editorPanelGraphics.topAnchor.constraint(equalTo: tabBar.bottomAnchor, constant: 10),
            editorPanelGraphics.bottomAnchor.constraint(equalTo: editorPanel.bottomAnchor, constant: -12),

            gMain.leadingAnchor.constraint(equalTo: editorPanelGraphics.leadingAnchor),
            gMain.trailingAnchor.constraint(equalTo: editorPanelGraphics.trailingAnchor),
            gMain.topAnchor.constraint(equalTo: editorPanelGraphics.topAnchor),
            gMain.bottomAnchor.constraint(equalTo: editorPanelGraphics.bottomAnchor),
        ])
        view.addSubview(editorOverlay)
    }

    private func applyHudLayout() {
        let w = view.bounds.width, h = view.bounds.height
        guard w > 10 && h > 10 else { return }
        for (id, v) in hudMap {
            let l = hudConfig.el(id)
            v.center = CGPoint(x: w * (l.x / 100.0), y: h * (l.y / 100.0))
            v.transform = CGAffineTransform(scaleX: l.scale, y: l.scale)
            v.alpha = l.visible ? l.opacity : (hudEditing ? 0.25 : 0.0)
            v.isHidden = !l.visible && !hudEditing
            v.layer.borderWidth = (hudEditing && id == selectedHudId) ? 2.2 : (id == .fire ? 3 : (id == .joystick ? 1.8 : (id == .scoreboard || id == .vitals || id == .radar ? 0 : 1.2)))
            if hudEditing && id == selectedHudId { v.layer.borderColor = UIColor(rgb: 0xf59e0b).cgColor }
        }
        crosshairView.config = hudConfig.crosshair
        crosshairView.setNeedsDisplay()
    }

    private func refreshEditorUI() {
        for (i, b) in editorTabBtns.enumerated() {
            b.backgroundColor = (i == editorTab) ? UIColor(rgb: 0xf59e0b) : UIColor(white: 1, alpha: 0.12)
            b.setTitleColor((i == editorTab) ? .black : .white, for: .normal)
        }
        editorPanelLayout.isHidden = (editorTab != 0)
        editorPanelCrosshair.isHidden = (editorTab != 1)
        editorPanelGraphics.isHidden = (editorTab != 2)

        let sel = hudConfig.el(selectedHudId)
        edSelTitleLbl.text = selectedHudId.label
        edVisBtn.setTitle(sel.visible ? "Shown" : "Hidden", for: .normal)
        edScaleSlider.value = Float(sel.scale); edScaleLbl.text = String(format: "Size  %.0f%%", sel.scale * 100)
        edOpacitySlider.value = Float(sel.opacity); edOpacityLbl.text = String(format: "Opacity  %.0f%%", sel.opacity * 100)

        for (i, b) in edColorBtns.enumerated() { b.layer.borderWidth = (kCrosshairColors[i] == hudConfig.crosshair.color) ? 2.5 : 0 }
        edDotBtn.backgroundColor = hudConfig.crosshair.dot ? UIColor(rgb: 0xf59e0b) : UIColor(white: 1, alpha: 0.14)
        edDotBtn.setTitleColor(hudConfig.crosshair.dot ? .black : .white, for: .normal)
        edAutoBtn.backgroundColor = hudConfig.autoFire ? UIColor(rgb: 0xf59e0b) : UIColor(white: 1, alpha: 0.14)
        edAutoBtn.setTitleColor(hudConfig.autoFire ? .black : .white, for: .normal)
        edChSizeSlider.value = Float(hudConfig.crosshair.size); edChSizeLbl.text = String(format: "Size  %.0f", hudConfig.crosshair.size)
        edChGapSlider.value = Float(hudConfig.crosshair.gap); edChGapLbl.text = String(format: "Gap  %.0f", hudConfig.crosshair.gap)
        edChThickSlider.value = Float(hudConfig.crosshair.thickness); edChThickLbl.text = String(format: "Width  %.1f", hudConfig.crosshair.thickness)
        edSensSlider.value = Float(hudConfig.sensitivity); edSensLbl.text = String(format: "Sens  %.2f", hudConfig.sensitivity)

        let g = hudConfig.graphics
        let pList: [GraphicsPreset] = [.low, .medium, .high, .ultra]
        for (i, b) in edPresetBtns.enumerated() {
            let act = (g.preset == pList[i])
            b.backgroundColor = act ? UIColor(rgb: 0xf59e0b) : UIColor(white: 1, alpha: 0.12)
            b.setTitleColor(act ? .black : .white, for: .normal)
        }
        edFxBtn.backgroundColor = g.effects ? UIColor(rgb: 0x34d399) : UIColor(white: 1, alpha: 0.12)
        edFxBtn.setTitleColor(g.effects ? .black : .white, for: .normal)
        let sList = ShadowQuality.allCases
        for (i, b) in edShadowBtns.enumerated() {
            let act = (g.shadows == sList[i])
            b.backgroundColor = act ? UIColor(rgb: 0x38bdf8) : UIColor(white: 1, alpha: 0.12)
            b.setTitleColor(act ? .black : .white, for: .normal)
        }
        let tList = TimeOfDay.allCases
        for (i, b) in edTodBtns.enumerated() {
            let act = (g.timeOfDay == tList[i])
            b.backgroundColor = act ? UIColor(rgb: 0xf59e0b) : UIColor(white: 1, alpha: 0.12)
            b.setTitleColor(act ? .black : .white, for: .normal)
        }
        edResSlider.value = Float(g.resolutionScale); edResLbl.text = String(format: "Res  %.0f%%", g.resolutionScale * 100)
        edFovSlider.value = Float(g.fov); edFovLbl.text = String(format: "FOV  %.0f°", g.fov)
        edExpSlider.value = Float(g.exposure); edExpLbl.text = String(format: "Exp  %.2f", g.exposure)
        edFogSlider.value = Float(g.fogDensity); edFogLbl.text = String(format: "Fog  %.2f", g.fogDensity)
        edEnvSlider.value = Float(g.envIntensity); edEnvLbl.text = String(format: "Refl  %.2f", g.envIntensity)
    }

    private func updateHud() {
        ctScoreLbl.text = "\(ctScore)"
        tScoreLbl.text = "\(tScore)"
        let m = Int(timerSeconds) / 60, s = Int(timerSeconds) % 60
        timerLbl.text = String(format: "%d:%02d", m, s)
        roundLbl.text = (mode == .rounds) ? "R\(roundNum)/\(maxRounds)" : "\(kills)/\(targetKills)"
        hpLbl.text = "+\(Int(max(0, ceilf(hp))))"
        armorLbl.text = "⛨\(Int(max(0, ceilf(armor))))"
        zoneLbl.text = zoneLabelAt(x: playerPos.x, z: playerPos.z)
        cashLbl.text = "$\(cash)"
        roundEndLbl.text = roundResultText

        let spec = kWeapons[weaponId]!
        if spec.isMelee { ammoLbl.text = "∞"; reserveLbl.text = "" }
        else { ammoLbl.text = "\(ammoMap[weaponId] ?? 0)"; reserveLbl.text = "/ \(reserveMap[weaponId] ?? 0)" }
        reloadBarBg.isHidden = !isReloading
        if isReloading && spec.reloadTime > 0 {
            let p = clampF(1 - reloadTimer / spec.reloadTime, 0, 1)
            reloadBarFill.frame.size.width = 124 * CGFloat(p)
        }
        for (id, b) in weaponBtns {
            let act = (id == weaponId)
            b.backgroundColor = act ? UIColor(rgb: 0xf59e0b, alpha: 0.9) : UIColor(rgb: 0x0b1120, alpha: 0.72)
            b.setTitleColor(act ? .black : .white, for: .normal)
            b.layer.borderColor = act ? UIColor(rgb: 0xfef3c7).cgColor : UIColor(white: 1, alpha: 0.16).cgColor
        }
        radarView.playerX = playerPos.x; radarView.playerZ = playerPos.z; radarView.playerYaw = playerYaw
        radarView.blips = enemies.map { ($0.pos.x, $0.pos.z, $0.alive, $0.firingRadarTimer > 0) }
        radarView.setNeedsDisplay()

        crosshairView.spreadVisual = CGFloat(spreadVisual)
        crosshairView.hitMarkerAlpha = CGFloat(hitMarkerAlpha)
        crosshairView.hitMarkerHeadshot = hitMarkerHeadshot
        crosshairView.isHidden = (phase != .playing && phase != .roundEnd) || zoomStage > 0
        crosshairView.setNeedsDisplay()

        damageArcView.flash = CGFloat(damageFlash)
        damageArcView.angle = CGFloat(damageAngle)
        damageArcView.setNeedsDisplay()

        headshotBannerLbl.alpha = CGFloat(min(1, headshotBanner * 1.4))
        crouchBtn.backgroundColor = isCrouching ? UIColor(rgb: 0xf59e0b, alpha: 0.85) : UIColor(rgb: 0x0f172a, alpha: 0.72)
        scopeBtn.backgroundColor = (zoomStage > 0) ? UIColor(rgb: 0x38bdf8, alpha: 0.85) : UIColor(rgb: 0x0f172a, alpha: 0.72)

        let now = CACurrentMediaTime()
        if killFeed.contains(where: { now - $0.timestamp > 5.0 }) {
            killFeed.removeAll { now - $0.timestamp > 5.0 }
            rebuildKillFeed()
        }
    }

    private func rebuildKillFeed() {
        for v in killFeedStack.arrangedSubviews { killFeedStack.removeArrangedSubview(v); v.removeFromSuperview() }
        for e in killFeed {
            let l = UILabel()
            l.text = "  \(e.killer)  [\(kWeapons[e.weapon]?.shortName ?? "")]\(e.headshot ? " ⌖" : "")  \(e.victim)  "
            l.font = .systemFont(ofSize: 10, weight: .bold)
            l.textColor = e.isPlayerKill ? UIColor(rgb: 0xfef08a) : .white
            l.backgroundColor = UIColor(rgb: 0x0f172a, alpha: 0.75)
            l.layer.cornerRadius = 4; l.clipsToBounds = true
            killFeedStack.addArrangedSubview(l)
        }
    }

    private func refreshModeButtons() {
        for (m, b) in modeButtons {
            let act = (m == mode)
            b.backgroundColor = act ? UIColor(rgb: 0xf59e0b, alpha: 0.92) : UIColor(rgb: 0x0b1120, alpha: 0.65)
            b.setTitleColor(act ? .black : .white, for: .normal)
            b.layer.borderColor = act ? UIColor(rgb: 0xfef3c7).cgColor : UIColor(white: 1, alpha: 0.25).cgColor
        }
    }

    // MARK: - Touch Controls & Actions

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if hudEditing {
            guard let t = touches.first else { return }
            let pt = t.location(in: view)
            if editorPanel.frame.contains(pt) { return }
            for (id, v) in hudMap {
                if v.frame.insetBy(dx: -8, dy: -8).contains(pt) {
                    selectedHudId = id; dragHudId = id
                    applyHudLayout(); refreshEditorUI()
                    return
                }
            }
            return
        }
        guard phase == .playing else { return }
        for t in touches {
            let pt = t.location(in: view)
            if joystickTouch == nil && joystickView.frame.insetBy(dx: -24, dy: -24).contains(pt) {
                joystickTouch = t
                joystickView.updateWithTouchPoint(t.location(in: joystickView))
            } else if lookTouch == nil && pt.x > view.bounds.width * 0.28 {
                lookTouch = t; lastLookPoint = pt
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if hudEditing, let id = dragHudId, let t = touches.first {
            let pt = t.location(in: view)
            var el = hudConfig.el(id)
            el.x = clampCG((pt.x / max(1, view.bounds.width)) * 100, 5, 95)
            el.y = clampCG((pt.y / max(1, view.bounds.height)) * 100, 5, 95)
            hudConfig.setEl(id, el)
            applyHudLayout()
            return
        }
        for t in touches {
            if t == joystickTouch {
                joystickView.updateWithTouchPoint(t.location(in: joystickView))
            } else if t == lookTouch {
                let pt = t.location(in: view)
                let dx = Float(pt.x - lastLookPoint.x), dy = Float(pt.y - lastLookPoint.y)
                lastLookPoint = pt
                let sens = Float(hudConfig.sensitivity) * 0.0052 * (zoomStage == 2 ? 0.32 : (zoomStage == 1 ? 0.56 : 1.0))
                playerYaw -= dx * sens
                playerPitch = clampF(playerPitch - dy * sens, -1.28, 1.28)
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if hudEditing {
            if dragHudId != nil { dragHudId = nil; hudConfig.save() }
            return
        }
        for t in touches {
            if t == joystickTouch { joystickTouch = nil; joystickView.reset() }
            if t == lookTouch { lookTouch = nil }
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchesEnded(touches, with: event)
    }

    @objc private func onPlayTap() { startMatch() }
    @objc private func onModeTap(_ b: UIButton) { mode = GameMode.allCases[b.tag]; refreshModeButtons() }
    @objc private func onPauseTap() { if phase == .playing { setPhase(.paused) } }
    @objc private func onResumeTap() { setPhase(.playing) }
    @objc private func onMenuTap() { setPhase(.menu) }
    @objc private func onWeaponTap(_ b: UIButton) { selectWeapon(kWeaponOrder[b.tag]) }
    @objc private func onFireDown() { fireHeld = true; if phase == .playing { tryFire() } }
    @objc private func onFireUp() { fireHeld = false }
    @objc private func onReloadTap() { if phase == .playing { startReload() } }
    @objc private func onJumpTap() { if phase == .playing && isGrounded { playerVelY = 7.4; isGrounded = false } }
    @objc private func onCrouchTap() { isCrouching.toggle() }

    @objc private func onScopeTap() {
        let spec = kWeapons[weaponId]!
        if spec.isMelee { return }
        if spec.hasScope {
            zoomStage = (zoomStage + 1) % 3
            scopeView.zoomStage = zoomStage
            scopeView.isHidden = (zoomStage == 0)
            scopeView.setNeedsDisplay()
            cameraNode.camera?.fieldOfView = (zoomStage == 2) ? spec.zoomFov2 : ((zoomStage == 1) ? spec.zoomFov : hudConfig.graphics.fov)
        } else {
            zoomStage = (zoomStage == 0) ? 1 : 0
            scopeView.isHidden = true
            cameraNode.camera?.fieldOfView = (zoomStage == 1) ? spec.zoomFov : hudConfig.graphics.fov
        }
    }

    @objc private func onToggleMute() {
        audio.muted.toggle()
        muteBtn.setImage(UIImage(systemName: audio.muted ? "speaker.slash.fill" : "speaker.wave.2.fill"), for: .normal)
    }

    @objc private func onOpenHudEditor() { openEditor(tab: 0) }
    @objc private func onOpenGraphicsEditor() { openEditor(tab: 2) }

    private func openEditor(tab: Int) {
        if !hudEditing { prevPhaseBeforeEditor = phase }
        hudEditing = true
        editorTab = tab
        editorOverlay.isHidden = false
        hudContainer.isHidden = false
        menuOverlay.isHidden = true
        pauseOverlay.isHidden = true
        applyHudLayout()
        refreshEditorUI()
    }

    @objc private func onCloseEditor() {
        hudEditing = false
        editorOverlay.isHidden = true
        hudConfig.save()
        applyHudLayout()
        setPhase(prevPhaseBeforeEditor)
    }

    @objc private func onEditorTabTap(_ b: UIButton) { editorTab = b.tag; refreshEditorUI() }

    @objc private func onToggleHudVis() {
        var el = hudConfig.el(selectedHudId)
        el.visible.toggle()
        hudConfig.setEl(selectedHudId, el)
        applyHudLayout(); refreshEditorUI()
    }

    @objc private func onHudSliderChanged() {
        var el = hudConfig.el(selectedHudId)
        el.scale = CGFloat(edScaleSlider.value)
        el.opacity = CGFloat(edOpacitySlider.value)
        hudConfig.setEl(selectedHudId, el)
        applyHudLayout(); refreshEditorUI()
    }

    @objc private func onResetHud() {
        hudConfig = HudConfig.makeDefault()
        applyGraphicsConfig(hudConfig.graphics)
        applyHudLayout(); refreshEditorUI(); hudConfig.save()
    }

    @objc private func onColorTap(_ b: UIButton) {
        hudConfig.crosshair.color = kCrosshairColors[b.tag]
        applyHudLayout(); refreshEditorUI()
    }

    @objc private func onDotToggle() { hudConfig.crosshair.dot.toggle(); applyHudLayout(); refreshEditorUI() }
    @objc private func onAutoToggle() { hudConfig.autoFire.toggle(); refreshEditorUI() }

    @objc private func onCrosshairSlider() {
        hudConfig.crosshair.size = CGFloat(edChSizeSlider.value)
        hudConfig.crosshair.gap = CGFloat(edChGapSlider.value)
        hudConfig.crosshair.thickness = CGFloat(edChThickSlider.value)
        applyHudLayout(); refreshEditorUI()
    }

    @objc private func onSensChanged() { hudConfig.sensitivity = CGFloat(edSensSlider.value); refreshEditorUI() }

    @objc private func onPresetTap(_ b: UIButton) {
        let list: [GraphicsPreset] = [.low, .medium, .high, .ultra]
        if let g = kGraphicsPresets[list[b.tag]] {
            hudConfig.graphics = g
            applyGraphicsConfig(g); refreshEditorUI(); hudConfig.save()
        }
    }

    @objc private func onFxToggle() {
        hudConfig.graphics.effects.toggle()
        hudConfig.graphics.preset = .custom
        applyGraphicsConfig(hudConfig.graphics); refreshEditorUI(); hudConfig.save()
    }

    @objc private func onShadowTap(_ b: UIButton) {
        hudConfig.graphics.shadows = ShadowQuality.allCases[b.tag]
        hudConfig.graphics.preset = .custom
        applyGraphicsConfig(hudConfig.graphics); refreshEditorUI(); hudConfig.save()
    }

    @objc private func onTodTap(_ b: UIButton) {
        hudConfig.graphics.timeOfDay = TimeOfDay.allCases[b.tag]
        hudConfig.graphics.preset = .custom
        applyGraphicsConfig(hudConfig.graphics); refreshEditorUI(); hudConfig.save()
    }

    @objc private func onGfxSlider() {
        var g = hudConfig.graphics
        g.preset = .custom
        g.resolutionScale = CGFloat(edResSlider.value)
        g.fov = CGFloat(edFovSlider.value)
        g.exposure = CGFloat(edExpSlider.value)
        g.fogDensity = CGFloat(edFogSlider.value)
        g.envIntensity = CGFloat(edEnvSlider.value)
        hudConfig.graphics = g
        applyGraphicsConfig(g); refreshEditorUI(); hudConfig.save()
    }
}
