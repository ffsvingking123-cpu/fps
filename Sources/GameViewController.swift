import UIKit
import SceneKit
import AVFoundation

// MARK: - Math & Color Helpers

private extension UIColor {
    convenience init(hex: Int, alpha: CGFloat = 1.0) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: alpha
        )
    }
}

private func clampF(_ v: Float, _ lo: Float, _ hi: Float) -> Float {
    return max(lo, min(hi, v))
}

private func lerpF(_ a: Float, _ b: Float, _ t: Float) -> Float {
    return a + (b - a) * t
}

private func dampF(_ current: Float, _ target: Float, _ lambda: Float, _ dt: Float) -> Float {
    return lerpF(current, target, 1.0 - exp(-lambda * dt))
}

private func dampAngle(_ current: Float, _ target: Float, _ lambda: Float, _ dt: Float) -> Float {
    var diff = (target - current).truncatingRemainder(dividingBy: Float.pi * 2)
    if diff > Float.pi { diff -= Float.pi * 2 }
    if diff < -Float.pi { diff += Float.pi * 2 }
    return current + diff * (1.0 - exp(-lambda * dt))
}

private func v3Len(_ a: SCNVector3) -> Float {
    return sqrt(a.x * a.x + a.y * a.y + a.z * a.z)
}

private func v3Add(_ a: SCNVector3, _ b: SCNVector3) -> SCNVector3 {
    return SCNVector3(a.x + b.x, a.y + b.y, a.z + b.z)
}

private func v3Sub(_ a: SCNVector3, _ b: SCNVector3) -> SCNVector3 {
    return SCNVector3(a.x - b.x, a.y - b.y, a.z - b.z)
}

private func v3Mul(_ a: SCNVector3, _ s: Float) -> SCNVector3 {
    return SCNVector3(a.x * s, a.y * s, a.z * s)
}

private func v3Norm(_ a: SCNVector3) -> SCNVector3 {
    let l = max(0.0001, v3Len(a))
    return SCNVector3(a.x / l, a.y / l, a.z / l)
}

private let kCategoryWall = 1 << 1
private let kCategoryEnemyHit = 1 << 2
private let kPlayerRadius: Float = 0.48
private let kPlayerStandEye: Float = 1.66
private let kPlayerCrouchEye: Float = 1.12
private let kHudStorageKey = "sandstrike_ios_hud_config_v1"
private let kBestScoreKey = "sandstrike_ios_best_score_v1"

// MARK: - Data Types

enum WeaponId: String, CaseIterable, Codable {
    case ak47, m4a1s, awp, deagle, knife
}

enum GameMode: String {
    case rounds, deathmatch, practice
}

enum GamePhase {
    case menu, playing, paused, roundEnd, victory, defeat
}

enum TimeOfDay: String, Codable, CaseIterable {
    case midday, afternoon, golden
    var label: String {
        switch self {
        case .midday: return "NOON"
        case .afternoon: return "AFTERNOON"
        case .golden: return "GOLDEN"
        }
    }
}

enum ShadowQuality: String, Codable, CaseIterable {
    case off, low, high, ultra
    var label: String { rawValue.uppercased() }
    var mapSize: Int {
        switch self {
        case .off: return 0
        case .low: return 1024
        case .high: return 2048
        case .ultra: return 4096
        }
    }
}

enum GraphicsPreset: String, Codable, CaseIterable {
    case low, medium, high, ultra, custom
    var label: String { rawValue.uppercased() }
}

struct WeaponSpec {
    let id: WeaponId
    let name: String
    let shortName: String
    let isMelee: Bool
    let damage: Float
    let headshotMult: Float
    let fireRate: Float
    let automatic: Bool
    let magSize: Int
    let reserveAmmo: Int
    let reloadTime: Float
    let baseSpread: Float
    let moveSpread: Float
    let recoilPitch: Float
    let recoilYaw: Float
    let range: Float
    let moveSpeedMult: Float
    let zoomFov: CGFloat?
    let zoomFov2: CGFloat?
    let hasScope: Bool
    let suppressed: Bool
    let hipPos: SCNVector3
    let adsPos: SCNVector3
}

private let kWeapons: [WeaponId: WeaponSpec] = [
    .ak47: WeaponSpec(
        id: .ak47, name: "AK-47", shortName: "AK-47", isMelee: false,
        damage: 36, headshotMult: 4.0, fireRate: 10.0, automatic: true,
        magSize: 30, reserveAmmo: 90, reloadTime: 2.2,
        baseSpread: 0.004, moveSpread: 0.048, recoilPitch: 0.022, recoilYaw: 0.011,
        range: 120, moveSpeedMult: 0.94, zoomFov: 56, zoomFov2: nil,
        hasScope: false, suppressed: false,
        hipPos: SCNVector3(0.22, -0.21, -0.44), adsPos: SCNVector3(0.0, -0.142, -0.32)
    ),
    .m4a1s: WeaponSpec(
        id: .m4a1s, name: "M4A1-S", shortName: "M4A1-S", isMelee: false,
        damage: 33, headshotMult: 3.1, fireRate: 10.5, automatic: true,
        magSize: 25, reserveAmmo: 75, reloadTime: 2.0,
        baseSpread: 0.0025, moveSpread: 0.036, recoilPitch: 0.014, recoilYaw: 0.007,
        range: 120, moveSpeedMult: 0.96, zoomFov: 52, zoomFov2: nil,
        hasScope: false, suppressed: true,
        hipPos: SCNVector3(0.21, -0.21, -0.43), adsPos: SCNVector3(0.0, -0.155, -0.31)
    ),
    .awp: WeaponSpec(
        id: .awp, name: "AWP", shortName: "AWP", isMelee: false,
        damage: 115, headshotMult: 4.0, fireRate: 0.72, automatic: false,
        magSize: 5, reserveAmmo: 25, reloadTime: 2.8,
        baseSpread: 0.0005, moveSpread: 0.09, recoilPitch: 0.072, recoilYaw: 0.015,
        range: 180, moveSpeedMult: 0.84, zoomFov: 34, zoomFov2: 14,
        hasScope: true, suppressed: false,
        hipPos: SCNVector3(0.23, -0.22, -0.46), adsPos: SCNVector3(0.0, -0.16, -0.24)
    ),
    .deagle: WeaponSpec(
        id: .deagle, name: "Desert Eagle", shortName: "DEAGLE", isMelee: false,
        damage: 54, headshotMult: 3.8, fireRate: 3.5, automatic: false,
        magSize: 7, reserveAmmo: 35, reloadTime: 1.75,
        baseSpread: 0.005, moveSpread: 0.04, recoilPitch: 0.045, recoilYaw: 0.016,
        range: 95, moveSpeedMult: 1.0, zoomFov: 60, zoomFov2: nil,
        hasScope: false, suppressed: false,
        hipPos: SCNVector3(0.20, -0.19, -0.38), adsPos: SCNVector3(0.0, -0.118, -0.30)
    ),
    .knife: WeaponSpec(
        id: .knife, name: "Karambit", shortName: "KNIFE", isMelee: true,
        damage: 65, headshotMult: 1.8, fireRate: 1.8, automatic: false,
        magSize: 0, reserveAmmo: 0, reloadTime: 0,
        baseSpread: 0, moveSpread: 0, recoilPitch: 0, recoilYaw: 0,
        range: 3.2, moveSpeedMult: 1.12, zoomFov: nil, zoomFov2: nil,
        hasScope: false, suppressed: false,
        hipPos: SCNVector3(0.22, -0.22, -0.34), adsPos: SCNVector3(0.16, -0.20, -0.32)
    ),
]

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
    var colorHex: Int
    var size: CGFloat
    var gap: CGFloat
    var thickness: CGFloat
    var dot: Bool
    var dynamic: Bool
}

struct GraphicsConfig: Codable {
    var preset: GraphicsPreset
    var shadows: ShadowQuality
    var fov: CGFloat
    var exposure: CGFloat
    var fogDensity: CGFloat
    var envIntensity: CGFloat
    var effects: Bool
    var timeOfDay: TimeOfDay

    static func forPreset(_ preset: GraphicsPreset) -> GraphicsConfig {
        switch preset {
        case .low:
            return GraphicsConfig(preset: .low, shadows: .off, fov: 75, exposure: 0.95, fogDensity: 0.85, envIntensity: 0.65, effects: false, timeOfDay: .midday)
        case .medium:
            return GraphicsConfig(preset: .medium, shadows: .low, fov: 78, exposure: 1.0, fogDensity: 0.6, envIntensity: 0.95, effects: true, timeOfDay: .afternoon)
        case .high, .custom:
            return GraphicsConfig(preset: .high, shadows: .high, fov: 80, exposure: 1.02, fogDensity: 0.48, envIntensity: 1.15, effects: true, timeOfDay: .afternoon)
        case .ultra:
            return GraphicsConfig(preset: .ultra, shadows: .ultra, fov: 82, exposure: 1.05, fogDensity: 0.38, envIntensity: 1.35, effects: true, timeOfDay: .golden)
        }
    }
}

struct HudConfig: Codable {
    var layout: [String: HudElementLayout]
    var crosshair: CrosshairConfig
    var sensitivity: Float
    var autoFire: Bool
    var graphics: GraphicsConfig

    static func makeDefault() -> HudConfig {
        let layout: [String: HudElementLayout] = [
            HudElementId.joystick.rawValue: HudElementLayout(x: 13, y: 74, scale: 1.0, opacity: 0.9, visible: true),
            HudElementId.fire.rawValue: HudElementLayout(x: 88, y: 76, scale: 1.05, opacity: 0.95, visible: true),
            HudElementId.scope.rawValue: HudElementLayout(x: 75, y: 79, scale: 1.0, opacity: 0.92, visible: true),
            HudElementId.reload.rawValue: HudElementLayout(x: 83, y: 54, scale: 0.92, opacity: 0.9, visible: true),
            HudElementId.jump.rawValue: HudElementLayout(x: 92, y: 54, scale: 0.92, opacity: 0.9, visible: true),
            HudElementId.crouch.rawValue: HudElementLayout(x: 74, y: 56, scale: 0.92, opacity: 0.9, visible: true),
            HudElementId.radar.rawValue: HudElementLayout(x: 9, y: 18, scale: 0.95, opacity: 0.95, visible: true),
            HudElementId.scoreboard.rawValue: HudElementLayout(x: 50, y: 9, scale: 0.95, opacity: 0.95, visible: true),
            HudElementId.vitals.rawValue: HudElementLayout(x: 15, y: 91, scale: 0.95, opacity: 0.95, visible: true),
            HudElementId.weapons.rawValue: HudElementLayout(x: 52, y: 90, scale: 0.95, opacity: 0.95, visible: true),
        ]
        return HudConfig(
            layout: layout,
            crosshair: CrosshairConfig(colorHex: 0x5EEAD4, size: 8, gap: 5, thickness: 2, dot: true, dynamic: true),
            sensitivity: 1.0,
            autoFire: false,
            graphics: .forPreset(.high)
        )
    }

    static func load() -> HudConfig {
        guard let data = UserDefaults.standard.data(forKey: kHudStorageKey),
              let cfg = try? JSONDecoder().decode(HudConfig.self, from: data) else {
            return makeDefault()
        }
        return cfg
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: kHudStorageKey)
        }
    }
}

struct ColliderAABB {
    let minX, maxX, minY, maxY, minZ, maxZ: Float
    let radar: Bool
}

struct RampSurface {
    let minX, maxX, minZ, maxZ, startY, endY: Float
    let axisX: Bool
}

struct KillFeedEntry {
    let id: Int
    let killer: String
    let victim: String
    let weapon: String
    let headshot: Bool
    let isPlayerKill: Bool
    let timestamp: Float
}

struct RadarBlip {
    let x: Float
    let z: Float
    let active: Bool
    let firing: Bool
}

struct HudSnapshot {
    let phase: GamePhase
    let mode: GameMode
    let hp: Int
    let armor: Int
    let cash: Int
    let weaponId: WeaponId
    let ammo: Int
    let reserve: Int
    let isReloading: Bool
    let reloadProgress: Float
    let zoomStage: Int
    let isCrouching: Bool
    let kills: Int
    let deaths: Int
    let headshots: Int
    let round: Int
    let maxRounds: Int
    let ctScore: Int
    let tScore: Int
    let enemiesAlive: Int
    let targetKills: Int
    let timerSeconds: Int
    let spreadVisual: Float
    let hitMarkerAlpha: Float
    let hitMarkerHeadshot: Bool
    let damageFlash: Float
    let damageAngle: Float
    let headshotBanner: Float
    let roundResultText: String
    let playerX: Float
    let playerZ: Float
    let playerYaw: Float
    let blips: [RadarBlip]
    let killFeed: [KillFeedEntry]
    let muted: Bool
    let bestScore: Int
    let zoneLabel: String
}

// MARK: - Procedural Sound Engine (AVAudioEngine)

final class NativeSoundEngine {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let sampleRate: Double = 44100
    var muted = false
    private var format: AVAudioFormat?

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)
        guard let fmt = format else { return }
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: fmt)
        try? engine.start()
        player.play()
    }

    private func playBuffer(_ buf: AVAudioPCMBuffer?) {
        guard !muted, let buf = buf else { return }
        if !engine.isRunning { try? engine.start() }
        if !player.isPlaying { player.play() }
        player.scheduleBuffer(buf, at: nil, options: [], completionHandler: nil)
    }

    private func makeBuffer(duration: Double, generator: (Int, Double) -> Float) -> AVAudioPCMBuffer? {
        guard let fmt = format else { return nil }
        let count = max(1, Int(sampleRate * duration))
        guard let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(count)),
              let ch = buf.floatChannelData?[0] else { return nil }
        buf.frameLength = AVAudioFrameCount(count)
        for i in 0..<count {
            let t = Double(i) / sampleRate
            ch[i] = max(-0.98, min(0.98, generator(i, t)))
        }
        return buf
    }

    func playGunshot(_ weapon: WeaponId, distance: Float = 0) {
        let atten = max(0.08, 1.0 / (1.0 + distance * 0.055))
        switch weapon {
        case .knife:
            playBuffer(makeBuffer(duration: 0.14) { _, t in
                let env = Float(exp(-t * 28.0)) * 0.25 * atten
                return Float.random(in: -1...1) * env * Float(sin(t * 2400.0))
            })
        case .ak47:
            var lp: Float = 0
            playBuffer(makeBuffer(duration: 0.22) { _, t in
                let n = Float.random(in: -1...1)
                lp += (n - lp) * Float(max(0.06, 0.55 - t * 2.2))
                let punch = sin(Float(t * 2 * Double.pi * (160 - t * 480))) * Float(exp(-t * 36.0)) * 0.55
                let env = Float(exp(-t * 22.0)) * 0.85
                return (lp * env + punch) * atten
            })
        case .m4a1s:
            var lp: Float = 0
            playBuffer(makeBuffer(duration: 0.12) { _, t in
                let n = Float.random(in: -1...1)
                lp += (n - lp) * 0.26
                let thump = sin(Float(t * 2 * Double.pi * (240 - t * 900))) * Float(exp(-t * 50.0)) * 0.35
                return (lp * Float(exp(-t * 38.0)) * 0.55 + thump) * atten
            })
        case .awp:
            var lp: Float = 0
            playBuffer(makeBuffer(duration: 0.60) { _, t in
                let n = Float.random(in: -1...1)
                lp += (n - lp) * Float(max(0.04, 0.65 - t * 0.9))
                let boom = sin(Float(t * 2 * Double.pi * (135 - t * 180))) * Float(exp(-t * 14.0)) * 0.72
                let env = Float(exp(-t * 7.5)) * 0.95
                return (lp * env + boom) * atten
            })
        case .deagle:
            var lp: Float = 0
            playBuffer(makeBuffer(duration: 0.28) { _, t in
                let n = Float.random(in: -1...1)
                lp += (n - lp) * Float(max(0.06, 0.58 - t * 1.8))
                let snap = sin(Float(t * 2 * Double.pi * (205 - t * 600))) * Float(exp(-t * 28.0)) * 0.5
                return (lp * Float(exp(-t * 18.0)) * 0.92 + snap) * atten
            })
        }
    }

    func playHit(headshot: Bool) {
        if headshot {
            playBuffer(makeBuffer(duration: 0.16) { _, t in
                let s1 = sin(Float(t * 2 * Double.pi * (1980 - t * 4200)))
                let s2 = sin(Float(t * 2 * Double.pi * (3420 - t * 7000)))
                return (s1 * 0.6 + s2 * 0.4) * Float(exp(-t * 26.0)) * 0.42
            })
        } else {
            playClick(freq: 680, vol: 0.22)
        }
    }

    func playClick(freq: Double = 1500, vol: Float = 0.16) {
        playBuffer(makeBuffer(duration: 0.055) { _, t in
            sin(Float(t * 2 * Double.pi * freq)) * Float(exp(-t * 75.0)) * vol
        })
    }

    func playReload() {
        playClick(freq: 460, vol: 0.22)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { [weak self] in self?.playClick(freq: 780, vol: 0.24) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { [weak self] in self?.playClick(freq: 1240, vol: 0.22) }
    }

    func playFootstep() {
        var lp: Float = 0
        let cut = Float.random(in: 0.08...0.14)
        playBuffer(makeBuffer(duration: 0.075) { _, t in
            lp += (Float.random(in: -1...1) - lp) * cut
            return lp * Float(exp(-t * 48.0)) * 0.16
        })
    }

    func playDamage() {
        playBuffer(makeBuffer(duration: 0.17) { _, t in
            sin(Float(t * 2 * Double.pi * (115 - t * 400))) * Float(exp(-t * 22.0)) * 0.5
        })
    }

    func playRoundChime(win: Bool) {
        let notes: [Double] = win ? [440, 554.37, 659.25] : [311.13, 277.18, 220]
        for (idx, f) in notes.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(idx) * 0.12) { [weak self] in
                self?.playBuffer(self?.makeBuffer(duration: 0.42) { _, t in
                    sin(Float(t * 2 * Double.pi * f)) * Float(exp(-t * 6.5)) * 0.18
                })
            }
        }
    }
}

// MARK: - Procedural Textures & Normal Maps

final class ProceduralTextures {
    let sandDiffuse: UIImage
    let sandNormal: UIImage
    let wallDiffuse: UIImage
    let wallNormal: UIImage
    let crateDiffuse: UIImage
    let crateNormal: UIImage
    let doorDiffuse: UIImage
    let bombsiteA: UIImage
    let bombsiteB: UIImage
    let muzzleFlash: UIImage
    let aoRadial: UIImage
    let aoBox: UIImage
    let camoFabric: UIImage
    let shemagh: UIImage

    init() {
        let sand = ProceduralTextures.makeTile(size: 256) { ctx, s in
            ctx.setFillColor(UIColor(hex: 0xC9A875).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
            for _ in 0..<2600 {
                let x = CGFloat.random(in: 0...s)
                let y = CGFloat.random(in: 0...s)
                let r = CGFloat.random(in: 1...3.5)
                let tone = CGFloat.random(in: 0.65...1.08)
                ctx.setFillColor(UIColor(red: 0.78 * tone, green: 0.65 * tone, blue: 0.46 * tone, alpha: 0.25).cgColor)
                ctx.fillEllipse(in: CGRect(x: x, y: y, width: r, height: r))
            }
            ctx.setStrokeColor(UIColor(hex: 0x8F7248, alpha: 0.26).cgColor)
            ctx.setLineWidth(2)
            for row in 0..<8 {
                let y = CGFloat(row) * s / 8
                ctx.move(to: CGPoint(x: 0, y: y))
                ctx.addLine(to: CGPoint(x: s, y: y))
                let offset = (row % 2 == 0) ? 0 : s / 8
                for col in 0..<4 {
                    let x = CGFloat(col) * s / 4 + offset
                    ctx.move(to: CGPoint(x: x, y: y))
                    ctx.addLine(to: CGPoint(x: x, y: y + s / 8))
                }
            }
            ctx.strokePath()
        }
        sandDiffuse = sand
        sandNormal = ProceduralTextures.makeNormalMap(from: sand, strength: 1.8)

        let wall = ProceduralTextures.makeTile(size: 256) { ctx, s in
            ctx.setFillColor(UIColor(hex: 0xD2B588).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
            let rows = 8
            let bh = s / CGFloat(rows)
            for r in 0..<rows {
                let y = CGFloat(r) * bh
                let off = (r % 2 == 0) ? 0 : s / 8
                for c in -1..<5 {
                    let x = CGFloat(c) * (s / 4) + off
                    let shade = CGFloat.random(in: 0.90...1.08)
                    ctx.setFillColor(UIColor(red: 0.80 * shade, green: 0.68 * shade, blue: 0.50 * shade, alpha: 1).cgColor)
                    ctx.fill(CGRect(x: x + 2, y: y + 2, width: s / 4 - 4, height: bh - 4))
                }
            }
            ctx.setStrokeColor(UIColor(hex: 0x8A6E47, alpha: 0.45).cgColor)
            ctx.setLineWidth(3)
            for r in 0...rows {
                let y = CGFloat(r) * bh
                ctx.move(to: CGPoint(x: 0, y: y))
                ctx.addLine(to: CGPoint(x: s, y: y))
            }
            ctx.strokePath()
        }
        wallDiffuse = wall
        wallNormal = ProceduralTextures.makeNormalMap(from: wall, strength: 2.6)

        let crate = ProceduralTextures.makeTile(size: 256) { ctx, s in
            ctx.setFillColor(UIColor(hex: 0x9C7242).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
            for i in 0..<8 {
                let y = CGFloat(i) * s / 8
                let shade = CGFloat.random(in: 0.88...1.08)
                ctx.setFillColor(UIColor(red: 0.62 * shade, green: 0.45 * shade, blue: 0.25 * shade, alpha: 1).cgColor)
                ctx.fill(CGRect(x: 0, y: y + 1, width: s, height: s / 8 - 2))
            }
            ctx.setStrokeColor(UIColor(hex: 0x5A3E20).cgColor)
            ctx.setLineWidth(20)
            ctx.stroke(CGRect(x: 10, y: 10, width: s - 20, height: s - 20))
            ctx.setLineWidth(14)
            ctx.move(to: CGPoint(x: 18, y: 18))
            ctx.addLine(to: CGPoint(x: s - 18, y: s - 18))
            ctx.strokePath()
        }
        crateDiffuse = crate
        crateNormal = ProceduralTextures.makeNormalMap(from: crate, strength: 2.4)

        doorDiffuse = ProceduralTextures.makeTile(size: 256) { ctx, s in
            ctx.setFillColor(UIColor(hex: 0x6A543E).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
            ctx.setStrokeColor(UIColor(hex: 0x3D2E20).cgColor)
            ctx.setLineWidth(14)
            ctx.stroke(CGRect(x: 8, y: 8, width: s - 16, height: s - 16))
            ctx.setLineWidth(8)
            for p in 1..<4 {
                let x = CGFloat(p) * s / 4
                ctx.move(to: CGPoint(x: x, y: 0))
                ctx.addLine(to: CGPoint(x: x, y: s))
            }
            ctx.strokePath()
        }

        bombsiteA = ProceduralTextures.makeSiteDecal(letter: "A")
        bombsiteB = ProceduralTextures.makeSiteDecal(letter: "B")

        muzzleFlash = ProceduralTextures.makeTile(size: 128) { ctx, s in
            let colors = [
                UIColor(hex: 0xFFFFFF, alpha: 1.0).cgColor,
                UIColor(hex: 0xFFD266, alpha: 0.92).cgColor,
                UIColor(hex: 0xFF7B1A, alpha: 0.45).cgColor,
                UIColor(hex: 0xFF5500, alpha: 0.0).cgColor,
            ] as CFArray
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.25, 0.6, 1]) {
                ctx.drawRadialGradient(g, startCenter: CGPoint(x: s/2, y: s/2), startRadius: 2, endCenter: CGPoint(x: s/2, y: s/2), endRadius: s/2, options: [])
            }
        }

        aoRadial = ProceduralTextures.makeTile(size: 128) { ctx, s in
            let colors = [
                UIColor(white: 0.03, alpha: 0.62).cgColor,
                UIColor(white: 0.03, alpha: 0.25).cgColor,
                UIColor(white: 0.03, alpha: 0.0).cgColor,
            ] as CFArray
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.55, 1]) {
                ctx.drawRadialGradient(g, startCenter: CGPoint(x: s/2, y: s/2), startRadius: 4, endCenter: CGPoint(x: s/2, y: s/2), endRadius: s/2, options: [])
            }
        }

        aoBox = ProceduralTextures.makeTile(size: 128) { ctx, s in
            ctx.setFillColor(UIColor(white: 0.02, alpha: 0.56).cgColor)
            ctx.fill(CGRect(x: 22, y: 22, width: s - 44, height: s - 44))
            for i in 0..<18 {
                let inset = CGFloat(22 - i)
                let a = CGFloat(18 - i) / 18.0 * 0.045
                ctx.setStrokeColor(UIColor(white: 0.02, alpha: a).cgColor)
                ctx.setLineWidth(2.4)
                ctx.stroke(CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2))
            }
        }

        camoFabric = ProceduralTextures.makeTile(size: 128) { ctx, s in
            ctx.setFillColor(UIColor(hex: 0x5C5B4F).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
            let colors = [0x45463A, 0x706A57, 0x3A3D32, 0x827559]
            for _ in 0..<90 {
                ctx.setFillColor(UIColor(hex: colors.randomElement()!, alpha: 0.72).cgColor)
                ctx.fillEllipse(in: CGRect(x: CGFloat.random(in: -10...s), y: CGFloat.random(in: -10...s), width: CGFloat.random(in: 14...36), height: CGFloat.random(in: 10...26)))
            }
        }

        shemagh = ProceduralTextures.makeTile(size: 128) { ctx, s in
            ctx.setFillColor(UIColor(hex: 0xECE4D4).cgColor)
            ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
            ctx.setStrokeColor(UIColor(hex: 0xA82424).cgColor)
            ctx.setLineWidth(4)
            let step: CGFloat = 16
            var p: CGFloat = 0
            while p <= s {
                ctx.move(to: CGPoint(x: p, y: 0)); ctx.addLine(to: CGPoint(x: p, y: s))
                ctx.move(to: CGPoint(x: 0, y: p)); ctx.addLine(to: CGPoint(x: s, y: p))
                p += step
            }
            ctx.strokePath()
        }
    }

    static func makeSkyEnvironment(tod: TimeOfDay) -> UIImage {
        let w: CGFloat = 512, h: CGFloat = 256
        let colors: [CGColor]
        switch tod {
        case .midday:
            colors = [UIColor(hex: 0x3B82D8).cgColor, UIColor(hex: 0xA6CCF5).cgColor, UIColor(hex: 0xF0DFC2).cgColor, UIColor(hex: 0x997952).cgColor]
        case .afternoon:
            colors = [UIColor(hex: 0x2F6EC2).cgColor, UIColor(hex: 0x8EB9E6).cgColor, UIColor(hex: 0xEED0A2).cgColor, UIColor(hex: 0x7A5736).cgColor]
        case .golden:
            colors = [UIColor(hex: 0x2A4B88).cgColor, UIColor(hex: 0x8B7BA2).cgColor, UIColor(hex: 0xF5A45C).cgColor, UIColor(hex: 0x5E3B22).cgColor]
        }
        return UIGraphicsImageRenderer(size: CGSize(width: w, height: h)).image { ctx in
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0.0, 0.42, 0.56, 1.0]) {
                ctx.cgContext.drawLinearGradient(grad, start: .zero, end: CGPoint(x: 0, y: h), options: [])
            }
        }
    }

    private static func makeTile(size: Int, draw: (CGContext, CGFloat) -> Void) -> UIImage {
        let s = CGFloat(size)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: s, height: s), format: format).image { ctx in
            draw(ctx.cgContext, s)
        }
    }

    private static func makeSiteDecal(letter: String) -> UIImage {
        makeTile(size: 256) { ctx, s in
            ctx.setStrokeColor(UIColor(hex: 0xC43B28, alpha: 0.92).cgColor)
            ctx.setLineWidth(16)
            ctx.strokeEllipse(in: CGRect(x: 20, y: 20, width: s - 40, height: s - 40))
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 148, weight: .black),
                .foregroundColor: UIColor(hex: 0xC43B28, alpha: 0.95),
            ]
            let sz = (letter as NSString).size(withAttributes: attrs)
            (letter as NSString).draw(at: CGPoint(x: (s - sz.width) / 2, y: (s - sz.height) / 2 - 4), withAttributes: attrs)
        }
    }

    private static func makeNormalMap(from img: UIImage, strength: Float) -> UIImage {
        guard let cg = img.cgImage else { return img }
        let w = cg.width, h = cg.height
        var src = [UInt8](repeating: 0, count: w * h * 4)
        var dst = [UInt8](repeating: 0, count: w * h * 4)
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let inCtx = CGContext(data: &src, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return img
        }
        inCtx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        func luma(_ x: Int, _ y: Int) -> Float {
            let xx = ((x % w) + w) % w
            let yy = ((y % h) + h) % h
            let i = (yy * w + xx) * 4
            return (0.299 * Float(src[i]) + 0.587 * Float(src[i + 1]) + 0.114 * Float(src[i + 2])) / 255.0
        }
        for y in 0..<h {
            for x in 0..<w {
                let dx = (luma(x + 1, y) - luma(x - 1, y)) * strength
                let dy = (luma(x, y + 1) - luma(x, y - 1)) * strength
                var nx = -dx, ny = -dy, nz: Float = 1.0
                let len = sqrt(nx * nx + ny * ny + nz * nz)
                nx /= len; ny /= len; nz /= len
                let i = (y * w + x) * 4
                dst[i] = UInt8(max(0, min(255, Int((nx * 0.5 + 0.5) * 255))))
                dst[i + 1] = UInt8(max(0, min(255, Int((ny * 0.5 + 0.5) * 255))))
                dst[i + 2] = UInt8(max(0, min(255, Int((nz * 0.5 + 0.5) * 255))))
                dst[i + 3] = 255
            }
        }
        guard let outCtx = CGContext(data: &dst, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let outCG = outCtx.makeImage() else { return img }
        return UIImage(cgImage: outCG)
    }
}

// MARK: - Enemy Rig & Viewmodel Wrappers

final class EnemyState {
    let id: Int
    let name: String
    let root = SCNNode()
    let hips = SCNNode()
    let torso = SCNNode()
    let head = SCNNode()
    let leftArm = SCNNode()
    let rightArm = SCNNode()
    let leftLeg = SCNNode()
    let rightLeg = SCNNode()
    let leftKnee = SCNNode()
    let rightKnee = SCNNode()
    let leftFoot = SCNNode()
    let rightFoot = SCNNode()
    let gunMuzzle = SCNNode()
    let muzzleSprite = SCNNode()
    let contactShadow = SCNNode()
    var tintMaterials: [SCNMaterial] = []

    var pos: SCNVector3
    var yaw: Float = Float.pi
    var hp: Float = 100
    var alive = true
    var deathTimer: Float = 0
    var patrolIdx: Int
    var strafeDir: Float = 1
    var strafeTimer: Float = 2
    var fireCooldown: Float = 1.0
    var flashTimer: Float = 0
    var hitFlashTimer: Float = 0
    var animPhase: Float
    var gaitBlend: Float = 0
    var strafeBlend: Float = 0
    var recoilKick: Float = 0
    var deathTwist: Float
    var seenPlayer = false
    var lastFireTime: Float = -99

    init(id: Int, name: String, spawn: SCNVector3, patrolIdx: Int) {
        self.id = id
        self.name = name
        self.pos = spawn
        self.patrolIdx = patrolIdx
        self.strafeDir = Bool.random() ? 1 : -1
        self.strafeTimer = Float.random(in: 1.5...3.5)
        self.fireCooldown = Float.random(in: 0.7...1.6)
        self.animPhase = Float.random(in: 0...(Float.pi * 2))
        self.deathTwist = (Bool.random() ? 1 : -1) * Float.random(in: 0.25...0.55)
    }
}

final class WeaponViewmodel {
    let root = SCNNode()
    let muzzleFlash = SCNNode()
    let boltNode = SCNNode()
    let magNode = SCNNode()
    var magBaseY: Float = -0.05
}

// MARK: - Circular Rotating Radar View

final class RadarView: UIView {
    var playerX: Float = 0
    var playerZ: Float = 27
    var playerYaw: Float = 0
    var radarSize: Float = 74
    var walls: [ColliderAABB] = []
    var blips: [RadarBlip] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(hex: 0x0B1218, alpha: 0.80)
        layer.borderWidth = 1.5
        layer.borderColor = UIColor(hex: 0x5EEAD4, alpha: 0.55).cgColor
        clipsToBounds = true
        isUserInteractionEnabled = false
    }
    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = min(bounds.width, bounds.height) * 0.5
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let cx = rect.width * 0.5
        let cy = rect.height * 0.5
        let scale = rect.width / CGFloat(radarSize * 0.82)

        // Concentric grid rings
        ctx.setStrokeColor(UIColor(hex: 0x5EEAD4, alpha: 0.14).cgColor)
        ctx.setLineWidth(0.75)
        for f: CGFloat in [0.3, 0.6, 0.9] {
            let r = cx * f
            ctx.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        }

        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: CGFloat(playerYaw))

        // Map geometry rotated around player facing
        ctx.setFillColor(UIColor(hex: 0xC8B088, alpha: 0.45).cgColor)
        for w in walls where w.radar {
            let x = CGFloat(w.minX - playerX) * scale
            let y = CGFloat(w.minZ - playerZ) * scale
            let bw = CGFloat(w.maxX - w.minX) * scale
            let bh = CGFloat(w.maxZ - w.minZ) * scale
            ctx.fill(CGRect(x: x, y: y, width: bw, height: bh))
        }

        // Enemy blips
        for b in blips where b.active {
            let bx = CGFloat(b.x - playerX) * scale
            let by = CGFloat(b.z - playerZ) * scale
            ctx.setFillColor((b.firing ? UIColor(hex: 0xFF3B30) : UIColor(hex: 0xFB923C)).cgColor)
            let r: CGFloat = b.firing ? 4.5 : 3.5
            ctx.fillEllipse(in: CGRect(x: bx - r, y: by - r, width: r * 2, height: r * 2))
        }
        ctx.restoreGState()

        // Player FOV cone
        ctx.setFillColor(UIColor(hex: 0x5EEAD4, alpha: 0.18).cgColor)
        ctx.move(to: CGPoint(x: cx, y: cy))
        ctx.addLine(to: CGPoint(x: cx - 18, y: cy - 32))
        ctx.addLine(to: CGPoint(x: cx + 18, y: cy - 32))
        ctx.closePath()
        ctx.fillPath()

        // Player arrow
        ctx.setFillColor(UIColor(hex: 0x5EEAD4).cgColor)
        ctx.move(to: CGPoint(x: cx, y: cy - 5.5))
        ctx.addLine(to: CGPoint(x: cx - 4.5, y: cy + 4.5))
        ctx.addLine(to: CGPoint(x: cx + 4.5, y: cy + 4.5))
        ctx.closePath()
        ctx.fillPath()
    }
}

// MARK: - Damage Arc Overlay

final class DamageArcView: UIView {
    var intensity: CGFloat = 0
    var angle: CGFloat = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isUserInteractionEnabled = false
    }
    required init?(coder: NSCoder) { fatalError() }

    override func draw(_ rect: CGRect) {
        guard intensity > 0.02, let ctx = UIGraphicsGetCurrentContext() else { return }
        let cx = rect.width * 0.5, cy = rect.height * 0.5
        let r: CGFloat = min(cx, cy) * 0.34
        ctx.saveGState()
        ctx.translateBy(x: cx, y: cy)
        ctx.rotate(by: angle)
        ctx.setStrokeColor(UIColor(hex: 0xEF4444, alpha: intensity * 0.9).cgColor)
        ctx.setLineWidth(6)
        ctx.addArc(center: .zero, radius: r, startAngle: -.pi * 0.65, endAngle: -.pi * 0.35, clockwise: false)
        ctx.strokePath()
        ctx.restoreGState()
    }
}

// MARK: - Main Game View Controller

final class GameViewController: UIViewController, SCNSceneRendererDelegate {

    // SceneKit core
    private let scnView = SCNView()
    private let scene = SCNScene()
    private let cameraPivot = SCNNode()
    private let cameraNode = SCNNode()
    private let cam = SCNCamera()
    private let sunNode = SCNNode()
    private let sunLight = SCNLight()
    private let ambientNode = SCNNode()
    private let ambientLight = SCNLight()
    private let rimNode = SCNNode()
    private let rimLight = SCNLight()
    private let vmKeyNode = SCNNode()
    private let vmKeyLight = SCNLight()
    private let muzzleLightNode = SCNNode()
    private let muzzleLight = SCNLight()
    private let vmRoot = SCNNode()

    private let tex = ProceduralTextures()
    private let sound = NativeSoundEngine()

    private var colliders: [ColliderAABB] = []
    private var ramps: [RampSurface] = []
    private var enemySpawns: [SCNVector3] = []
    private var patrolWaypoints: [SCNVector3] = []
    private var viewmodels: [WeaponId: WeaponViewmodel] = [:]
    private var enemies: [EnemyState] = []
    private var tracers: [(node: SCNNode, life: Float, maxLife: Float)] = []
    private var particles: [(node: SCNNode, vel: SCNVector3, life: Float, maxLife: Float)] = []
    private var dustNode: SCNNode?

    // Config & lock for main↔render thread safety
    private let stateLock = NSLock()
    private var hudConfig = HudConfig.load()
    private var currentTimeOfDay: TimeOfDay?
    private var sunDir = v3Norm(SCNVector3(0.5, 0.5, 0.4))
    private var sunBaseIntensity: CGFloat = 1350
    private var sunBaseColor = UIColor(hex: 0xFFE0AC)
    private var shadeFactor: Float = 0

    // Player & simulation state
    private var phase: GamePhase = .menu
    private var mode: GameMode = .rounds
    private var playerPos = SCNVector3(0, 0, 27)
    private var playerVel = SCNVector3(0, 0, 0)
    private var yaw: Float = 0
    private var pitch: Float = 0
    private var grounded = true
    private var wasGrounded = true
    private var isCrouching = false
    private var currentEyeH: Float = kPlayerStandEye
    private var moveInput = CGPoint.zero
    private var stepAccum: Float = 0
    private var lastStepIdx = 0
    private var landingDip: Float = 0
    private var camRoll: Float = 0

    private var weaponId: WeaponId = .ak47
    private var ammoByWeapon: [WeaponId: Int] = [:]
    private var reserveByWeapon: [WeaponId: Int] = [:]
    private var isFiring = false
    private var fireCooldown: Float = 0
    private var isReloading = false
    private var reloadTimer: Float = 0
    private var zoomStage = 0
    private var vmRecoilZ: Float = 0
    private var vmRecoilPitch: Float = 0
    private var vmFlashTimer: Float = 0
    private var knifeSlashTimer: Float = 0
    private var recoilAccum: Float = 0
    private var switchAnim: Float = 0
    private var currentFov: CGFloat = 80
    private var swayX: Float = 0
    private var swayY: Float = 0
    private var muzzleLightTimer: Float = 0

    // Stats
    private var hp = 100
    private var armor = 100
    private var cash = 3200
    private var kills = 0
    private var deaths = 0
    private var headshots = 0
    private var round = 1
    private let maxRounds = 5
    private var ctScore = 0
    private var tScore = 0
    private let targetKills = 20
    private var timerSeconds: Float = 115
    private var roundEndDelay: Float = 0
    private var roundResultText = ""
    private var bestScore = UserDefaults.standard.integer(forKey: kBestScoreKey)
    private var hitMarkerAlpha: Float = 0
    private var hitMarkerHeadshot = false
    private var damageFlash: Float = 0
    private var damageAngle: Float = 0
    private var headshotBanner: Float = 0
    private var killFeed: [KillFeedEntry] = []
    private var nextKillId = 1
    private var nextEnemyId = 1
    private var elapsed: Float = 0
    private var lastUpdateTime: TimeInterval = 0
    private var lastSnapTime: TimeInterval = 0

    // Input touches
    private var lookTouch: UITouch?
    private var stickTouch: UITouch?
    private var stickOrigin = CGPoint.zero
    private var hudEditing = false
    private var selectedEditId: HudElementId = .fire
    private var editDragStartCenter = CGPoint.zero
    private var editDragStartTouch = CGPoint.zero

    // UI overlays
    private let hudContainer = UIView()
    private var hudViews: [HudElementId: UIView] = [:]
    private let stickBase = UIView()
    private let stickKnob = UIView()
    private let fireBtn = UIButton(type: .system)
    private let scopeBtn = UIButton(type: .system)
    private let reloadBtn = UIButton(type: .system)
    private let jumpBtn = UIButton(type: .system)
    private let crouchBtn = UIButton(type: .system)
    private let radarView = RadarView()
    private let scoreLabel = UILabel()
    private let timerLabel = UILabel()
    private let zoneLabel = UILabel()
    private let hpLabel = UILabel()
    private let armorLabel = UILabel()
    private let ammoLabel = UILabel()
    private let cashLabel = UILabel()
    private let reloadBar = UIProgressView(progressViewStyle: .default)
    private let weaponsStack = UIStackView()
    private var weaponButtons: [WeaponId: UIButton] = [:]

    private let crosshairView = UIView()
    private var crossBars: [UIView] = []
    private let crossDot = UIView()
    private let hitMarkerView = UIView()
    private let scopeOverlay = UIView()
    private let damageFlashView = UIView()
    private let damageArc = DamageArcView()
    private let headshotLabel = UILabel()
    private let killFeedLabel = UILabel()
    private let topRightBar = UIStackView()
    private let menuOverlay = UIView()
    private let endOverlay = UIView()
    private let endTitle = UILabel()
    private let endStats = UILabel()
    private let settingsOverlay = UIView()
    private let hudEditorBar = UIView()

    private let botNames = ["VIPER", "NOMAD", "JACKAL", "COBRA", "FALCON", "SCORPION", "DUNE", "RAIDER"]

    // MARK: - Lifecycle

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        resetAmmo()
        setupSceneView()
        setupLighting()
        buildDustMap()
        buildAllViewmodels()
        buildDustMotes()
        spawnInitialEnemies(count: 5)
        applyGraphicsConfig(hudConfig.graphics)
        buildUI()
        applyHudLayout()
        updateOverlayVisibility()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        applyHudLayout()
    }

    private func resetAmmo() {
        for wid in WeaponId.allCases {
            if let s = kWeapons[wid] {
                ammoByWeapon[wid] = s.magSize
                reserveByWeapon[wid] = s.reserveAmmo
            }
        }
    }

    // MARK: - SceneKit Setup

    private func setupSceneView() {
        scnView.frame = view.bounds
        scnView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        scnView.scene = scene
        scnView.delegate = self
        scnView.isPlaying = true
        scnView.preferredFramesPerSecond = 60
        scnView.autoenablesDefaultLighting = false
        scnView.allowsCameraControl = false
        scnView.isMultipleTouchEnabled = true
        scnView.backgroundColor = UIColor(hex: 0xD8BE96)
        view.addSubview(scnView)

        cam.zNear = 0.05
        cam.zFar = 280
        cam.fieldOfView = hudConfig.graphics.fov
        cam.wantsHDR = true
        cam.wantsExposureAdaptation = false
        cameraNode.camera = cam
        cameraPivot.addChildNode(cameraNode)
        scene.rootNode.addChildNode(cameraPivot)

        // Viewmodel scaled down to fit inside player collision radius (zero wall clipping + clean depth!)
        vmRoot.scale = SCNVector3(0.38, 0.38, 0.38)
        cameraNode.addChildNode(vmRoot)
    }

    private func setupLighting() {
        sunLight.type = .directional
        sunLight.castsShadow = true
        sunLight.shadowMode = .forward
        sunLight.shadowSampleCount = 4
        sunLight.shadowRadius = 2.4
        sunLight.shadowBias = 0.004
        sunLight.shadowColor = UIColor(white: 0.03, alpha: 0.48)
        sunLight.automaticallyAdjustsShadowProjection = false
        sunLight.orthographicScale = 26
        sunLight.zNear = 2
        sunLight.zFar = 115
        sunNode.light = sunLight
        scene.rootNode.addChildNode(sunNode)

        ambientLight.type = .ambient
        ambientNode.light = ambientLight
        scene.rootNode.addChildNode(ambientNode)

        rimLight.type = .directional
        rimNode.light = rimLight
        scene.rootNode.addChildNode(rimNode)

        vmKeyLight.type = .omni
        vmKeyLight.attenuationStartDistance = 0.1
        vmKeyLight.attenuationEndDistance = 1.6
        vmKeyNode.light = vmKeyLight
        vmKeyNode.position = SCNVector3(0.25, 0.35, 0.15)
        cameraNode.addChildNode(vmKeyNode)

        muzzleLight.type = .omni
        muzzleLight.color = UIColor(hex: 0xFFB55C)
        muzzleLight.intensity = 0
        muzzleLight.attenuationStartDistance = 0.5
        muzzleLight.attenuationEndDistance = 12
        muzzleLightNode.light = muzzleLight
        scene.rootNode.addChildNode(muzzleLightNode)
    }

    private func applyTimeOfDay(_ tod: TimeOfDay) {
        if currentTimeOfDay == tod { return }
        currentTimeOfDay = tod

        let elevDeg: Float
        let azimDeg: Float
        let sunHex: Int
        let sunInt: CGFloat
        let ambHex: Int
        let ambInt: CGFloat
        let rimHex: Int
        let rimInt: CGFloat
        let fogHex: Int

        switch tod {
        case .midday:
            elevDeg = 54; azimDeg = 36; sunHex = 0xFFF8EB; sunInt = 1350
            ambHex = 0x7EB4F0; ambInt = 340; rimHex = 0xAAD0F7; rimInt = 220; fogHex = 0xDCCBB0
        case .afternoon:
            elevDeg = 30; azimDeg = 56; sunHex = 0xFFE0AC; sunInt = 1480
            ambHex = 0x6AA4E8; ambInt = 285; rimHex = 0x9AC3F2; rimInt = 210; fogHex = 0xD8BE96
        case .golden:
            elevDeg = 13; azimDeg = 72; sunHex = 0xFFA657; sunInt = 1650
            ambHex = 0x567DC2; ambInt = 230; rimHex = 0x7C9AD8; rimInt = 240; fogHex = 0xD8A87E
        }

        let phi = (90 - elevDeg) * Float.pi / 180
        let theta = azimDeg * Float.pi / 180
        sunDir = v3Norm(SCNVector3(sin(phi) * sin(theta), cos(phi), sin(phi) * cos(theta)))

        sunBaseColor = UIColor(hex: sunHex)
        sunBaseIntensity = sunInt
        sunLight.color = sunBaseColor
        sunLight.intensity = sunBaseIntensity
        ambientLight.color = UIColor(hex: ambHex)
        ambientLight.intensity = ambInt
        rimLight.color = UIColor(hex: rimHex)
        rimLight.intensity = rimInt
        rimNode.position = SCNVector3(-sunDir.x * 36, max(12, -sunDir.y * 18 + 16), -sunDir.z * 36)
        rimNode.look(at: SCNVector3(0, 0, 0))

        let skyImg = ProceduralTextures.makeSkyEnvironment(tod: tod)
        scene.background.contents = skyImg
        scene.lightingEnvironment.contents = skyImg
        scene.fogColor = UIColor(hex: fogHex)
        updateShadowFocus(force: true)
    }

    private func updateShadowFocus(force: Bool = false) {
        let fx = phase == .menu ? 0 : playerPos.x
        let fz = phase == .menu ? 0 : playerPos.z
        let mapSize = max(1, Int(sunLight.shadowMapSize.width))
        let texel = Float(52.0) / Float(mapSize)
        let sx = (fx / texel).rounded() * texel
        let sz = (fz / texel).rounded() * texel
        let target = SCNVector3(sx, 0, sz)
        sunNode.position = v3Add(target, v3Mul(sunDir, 56))
        sunNode.look(at: target)
    }

    private func applyGraphicsConfig(_ cfg: GraphicsConfig) {
        hudConfig.graphics = cfg
        applyTimeOfDay(cfg.timeOfDay)
        scnView.antialiasingMode = (cfg.preset == .low) ? .none : .multisampling4X
        cam.exposureOffset = (cfg.exposure - 1.0) * 1.6
        scene.lightingEnvironment.intensity = cfg.envIntensity
        scene.fogStartDistance = CGFloat(max(24, 95 - cfg.fogDensity * 42))
        scene.fogEndDistance = CGFloat(max(65, 220 - cfg.fogDensity * 65))
        scene.fogDensityExponent = 1.25
        dustNode?.isHidden = !cfg.effects

        if cfg.shadows == .off {
            sunLight.castsShadow = false
        } else {
            sunLight.castsShadow = true
            let ms = CGFloat(cfg.shadows.mapSize)
            sunLight.shadowMapSize = CGSize(width: ms, height: ms)
        }
        updateShadowFocus(force: true)
    }

    // MARK: - Dust II Map Construction

    private func makePBR(diffuse: Any, normal: UIImage? = nil, rough: Float = 0.85, metal: Float = 0.02, repeatScale: Float = 1) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = diffuse
        if repeatScale > 1 {
            m.diffuse.wrapS = .repeat; m.diffuse.wrapT = .repeat
            m.diffuse.contentsTransform = SCNMatrix4MakeScale(repeatScale, repeatScale, 1)
        }
        if let n = normal {
            m.normal.contents = n
            if repeatScale > 1 {
                m.normal.wrapS = .repeat; m.normal.wrapT = .repeat
                m.normal.contentsTransform = SCNMatrix4MakeScale(repeatScale, repeatScale, 1)
            }
        }
        m.roughness.contents = rough
        m.metalness.contents = metal
        return m
    }

    private func addAoBox(_ x: Float, _ y: Float, _ z: Float, _ w: Float, _ d: Float, pad: Float = 1.1) {
        let geo = SCNPlane(width: CGFloat(w + pad), height: CGFloat(d + pad))
        let mat = SCNMaterial()
        mat.diffuse.contents = tex.aoBox
        mat.lightingModel = .constant
        mat.writesToDepthBuffer = false
        mat.transparency = 0.72
        geo.materials = [mat]
        let n = SCNNode(geometry: geo)
        n.eulerAngles.x = -Float.pi / 2
        n.position = SCNVector3(x, y + 0.015, z)
        scene.rootNode.addChildNode(n)
    }

    private func addAoRadial(_ x: Float, _ y: Float, _ z: Float, radius: Float) {
        let geo = SCNPlane(width: CGFloat(radius * 2), height: CGFloat(radius * 2))
        let mat = SCNMaterial()
        mat.diffuse.contents = tex.aoRadial
        mat.lightingModel = .constant
        mat.writesToDepthBuffer = false
        mat.transparency = 0.78
        geo.materials = [mat]
        let n = SCNNode(geometry: geo)
        n.eulerAngles.x = -Float.pi / 2
        n.position = SCNVector3(x, y + 0.018, z)
        scene.rootNode.addChildNode(n)
    }

    private func addBox(_ x: Float, _ y: Float, _ z: Float, _ w: Float, _ h: Float, _ d: Float, mat: SCNMaterial, radar: Bool = true, aoPad: Float = 1.35) -> SCNNode {
        let geo = SCNBox(width: CGFloat(w), height: CGFloat(h), length: CGFloat(d), chamferRadius: 0.02)
        geo.materials = [mat]
        let n = SCNNode(geometry: geo)
        n.position = SCNVector3(x, y + h / 2, z)
        n.castsShadow = true
        n.categoryBitMask = kCategoryWall
        scene.rootNode.addChildNode(n)
        colliders.append(ColliderAABB(minX: x - w/2, maxX: x + w/2, minY: y, maxY: y + h, minZ: z - d/2, maxZ: z + d/2, radar: radar))
        if y == 0 || aoPad > 0 {
            addAoBox(x, y, z, w, d, pad: aoPad)
        }
        return n
    }

    private func addArchWall(x: Float, z: Float, width: Float, height: Float, depth: Float, archW: Float, springY: Float, mat: SCNMaterial, trim: SCNMaterial) {
        let hw = CGFloat(width / 2), ahw = CGFloat(archW / 2), sy = CGFloat(springY), h = CGFloat(height)
        let path = UIBezierPath()
        path.move(to: CGPoint(x: -hw, y: 0))
        path.addLine(to: CGPoint(x: -ahw, y: 0))
        path.addLine(to: CGPoint(x: -ahw, y: sy))
        for i in 0...20 {
            let a = CGFloat.pi * (1.0 - CGFloat(i) / 20.0)
            path.addLine(to: CGPoint(x: cos(a) * ahw, y: sy + sin(a) * ahw))
        }
        path.addLine(to: CGPoint(x: ahw, y: 0))
        path.addLine(to: CGPoint(x: hw, y: 0))
        path.addLine(to: CGPoint(x: hw, y: h))
        path.addLine(to: CGPoint(x: -hw, y: h))
        path.close()
        let shape = SCNShape(path: path, extrusionDepth: CGFloat(depth))
        shape.chamferRadius = 0.06
        shape.materials = [mat]
        let n = SCNNode(geometry: shape)
        n.position = SCNVector3(x, 0, z)
        n.castsShadow = true
        scene.rootNode.addChildNode(n)

        let cap = SCNBox(width: CGFloat(width + 0.3), height: 0.4, length: CGFloat(depth + 0.3), chamferRadius: 0.04)
        cap.materials = [trim]
        let capN = SCNNode(geometry: cap)
        capN.position = SCNVector3(x, height + 0.2, z)
        scene.rootNode.addChildNode(capN)
    }

    private func buildDustMap() {
        let groundMat = makePBR(diffuse: tex.sandDiffuse, normal: tex.sandNormal, rough: 0.92, metal: 0.02, repeatScale: 10)
        let wallMat = makePBR(diffuse: tex.wallDiffuse, normal: tex.wallNormal, rough: 0.88, metal: 0.02, repeatScale: 3)
        let trimMat = makePBR(diffuse: UIColor(hex: 0xA67C52), normal: tex.wallNormal, rough: 0.82, metal: 0.04)
        let crateMat = makePBR(diffuse: tex.crateDiffuse, normal: tex.crateNormal, rough: 0.84, metal: 0.04)
        let doorMat = makePBR(diffuse: tex.doorDiffuse, rough: 0.56, metal: 0.42)
        let duneMat = makePBR(diffuse: UIColor(hex: 0xC9A36F), rough: 0.96, metal: 0)
        let domeMat = makePBR(diffuse: UIColor(hex: 0xDFCAA3), rough: 0.85, metal: 0.02)

        // Outer desert + main courtyard
        let outerGeo = SCNPlane(width: 280, height: 280); outerGeo.materials = [duneMat]
        let outer = SCNNode(geometry: outerGeo); outer.eulerAngles.x = -Float.pi / 2; outer.position.y = -0.05
        scene.rootNode.addChildNode(outer)

        let floorGeo = SCNPlane(width: 76, height: 76); floorGeo.materials = [groundMat]
        let floor = SCNNode(geometry: floorGeo); floor.eulerAngles.x = -Float.pi / 2; floor.categoryBitMask = kCategoryWall
        scene.rootNode.addChildNode(floor)

        // Perimeter walls + caps
        let wh: Float = 6.2
        let perim: [(Float, Float, Float, Float)] = [(0, -36, 74, 2.2), (0, 36, 74, 2.2), (-36, 0, 2.2, 74), (36, 0, 2.2, 74)]
        for (px, pz, pw, pd) in perim {
            _ = addBox(px, 0, pz, pw, wh, pd, mat: wallMat, radar: true, aoPad: 1.6)
            let cg = SCNBox(width: CGFloat(pw + 0.35), height: 0.45, length: CGFloat(pd + 0.35), chamferRadius: 0.05)
            cg.materials = [trimMat]
            let cn = SCNNode(geometry: cg); cn.position = SCNVector3(px, wh + 0.22, pz)
            scene.rootNode.addChildNode(cn)
        }

        // Distant desert dunes & town domes
        let dunes: [(Float, Float, CGFloat, CGFloat)] = [(-68, -64, 34, 16), (0, -82, 46, 20), (72, -62, 38, 18), (-80, 10, 36, 15), (82, 8, 40, 16)]
        for (dx, dz, dr, dh) in dunes {
            let sg = SCNSphere(radius: dr); sg.materials = [duneMat]
            let sn = SCNNode(geometry: sg); sn.scale = SCNVector3(1.25, Float(dh / dr), 0.9); sn.position = SCNVector3(dx, -2, dz)
            scene.rootNode.addChildNode(sn)
        }
        let domes: [(Float, Float, Float, Float, Float)] = [(-46, -24, 12, 10.5, 14), (47, -22, 13, 11.5, 15), (-20, -47, 15, 10, 12), (22, -46, 14, 11, 12)]
        for (bx, bz, bw, bh, bd) in domes {
            let bg = SCNBox(width: CGFloat(bw), height: CGFloat(bh), length: CGFloat(bd), chamferRadius: 0); bg.materials = [wallMat]
            let bn = SCNNode(geometry: bg); bn.position = SCNVector3(bx, bh / 2, bz); scene.rootNode.addChildNode(bn)
            let dg = SCNSphere(radius: CGFloat(min(bw, bd) * 0.36)); dg.materials = [domeMat]
            let dn = SCNNode(geometry: dg); dn.position = SCNVector3(bx, bh, bz); scene.rootNode.addChildNode(dn)
        }

        // Mid vaulted arch + angled double doors
        addArchWall(x: 0, z: -2, width: 14, height: 6.2, depth: 2.0, archW: 9.2, springY: 3.0, mat: wallMat, trim: trimMat)
        _ = addBox(-11.5, 0, -2, 11, 5.4, 1.8, mat: wallMat)
        _ = addBox(11.5, 0, -2, 11, 5.4, 1.8, mat: wallMat)
        let doorL = addBox(-3.6, 0, -1.6, 3.5, 3.9, 0.45, mat: doorMat, aoPad: 0.6); doorL.eulerAngles.y = 0.2
        let doorR = addBox(3.4, 0, -2.3, 3.5, 3.9, 0.45, mat: doorMat, aoPad: 0.6); doorR.eulerAngles.y = -0.22

        // Mid crates
        _ = addBox(-5.2, 0, 8.5, 2.4, 1.65, 2.4, mat: crateMat, radar: false, aoPad: 0.9)
        _ = addBox(4.8, 0, 12.0, 2.1, 1.5, 2.1, mat: crateMat, radar: false, aoPad: 0.9)
        _ = addBox(0.0, 0, -12.5, 2.3, 1.6, 2.3, mat: crateMat, radar: false, aoPad: 0.9)

        // Bombsite A platform, ramp, decal & crates
        _ = addBox(22.5, 0, -16.5, 16, 1.35, 16, mat: trimMat, radar: false, aoPad: 1.6)
        ramps.append(RampSurface(minX: 16.5, maxX: 22.5, minZ: -8.5, maxZ: -3.5, startY: 0, endY: 1.35, axisX: false))
        let rampG = SCNBox(width: 6, height: 1.35, length: 5.2, chamferRadius: 0); rampG.materials = [trimMat]
        let rampN = SCNNode(geometry: rampG); rampN.position = SCNVector3(19.5, 0.2, -6.0); rampN.eulerAngles.x = atan2(1.35, 5.0)
        scene.rootNode.addChildNode(rampN)
        let dAG = SCNPlane(width: 5.6, height: 5.6); let dAM = SCNMaterial(); dAM.diffuse.contents = tex.bombsiteA; dAM.lightingModel = .constant; dAM.writesToDepthBuffer = false; dAG.materials = [dAM]
        let dAN = SCNNode(geometry: dAG); dAN.eulerAngles.x = -Float.pi / 2; dAN.position = SCNVector3(22.5, 1.37, -16.5); scene.rootNode.addChildNode(dAN)
        _ = addBox(26, 1.35, -18, 2.2, 2.0, 2.2, mat: crateMat, radar: false, aoPad: 0.7)
        _ = addBox(26, 3.35, -18, 2.0, 1.85, 2.0, mat: crateMat, radar: false, aoPad: 0)
        _ = addBox(23.5, 1.35, -19.2, 2.2, 1.9, 2.2, mat: crateMat, radar: false, aoPad: 0.7)
        _ = addBox(18.5, 1.35, -14.5, 2.1, 1.5, 2.1, mat: crateMat, radar: false, aoPad: 0.7)
        _ = addBox(17.5, 0, 12, 2.0, 5.2, 16, mat: wallMat)
        _ = addBox(25, 0, 21, 9, 4.8, 2.0, mat: wallMat)

        // Bombsite B decal, crates, pillar & roofed B-Tunnel
        let dBG = SCNPlane(width: 5.6, height: 5.6); let dBM = SCNMaterial(); dBM.diffuse.contents = tex.bombsiteB; dBM.lightingModel = .constant; dBM.writesToDepthBuffer = false; dBG.materials = [dBM]
        let dBN = SCNNode(geometry: dBG); dBN.eulerAngles.x = -Float.pi / 2; dBN.position = SCNVector3(-22, 0.03, -17); scene.rootNode.addChildNode(dBN)
        _ = addBox(-24, 0, -18, 2.4, 2.1, 2.4, mat: crateMat, radar: false, aoPad: 0.9)
        _ = addBox(-24, 2.1, -18, 2.0, 1.9, 2.0, mat: crateMat, radar: false, aoPad: 0)
        _ = addBox(-19.5, 0, -13.5, 2.2, 1.75, 2.2, mat: crateMat, radar: false, aoPad: 0.9)
        _ = addBox(-28.5, 0, -10.5, 2.2, 2.1, 2.2, mat: crateMat, radar: false, aoPad: 0.9)
        let pilG = SCNCylinder(radius: 1.35, height: 5.4); pilG.materials = [wallMat]
        let pilN = SCNNode(geometry: pilG); pilN.position = SCNVector3(-15.5, 2.7, -24.5); pilN.castsShadow = true; pilN.categoryBitMask = kCategoryWall
        scene.rootNode.addChildNode(pilN); addAoRadial(-15.5, 0, -24.5, radius: 2.2)
        colliders.append(ColliderAABB(minX: -16.9, maxX: -14.1, minY: 0, maxY: 5.4, minZ: -25.9, maxZ: -23.1, radar: true))

        addArchWall(x: -26.5, z: 4.5, width: 12, height: 5.8, depth: 2.0, archW: 6.2, springY: 2.6, mat: wallMat, trim: trimMat)
        _ = addBox(-17.5, 0, 13, 2.0, 5.2, 17, mat: wallMat)
        _ = addBox(-26, 0, 4.5, 8.5, 4.8, 2.0, mat: wallMat)
        let roofG = SCNBox(width: 17.5, height: 1.2, length: 14, chamferRadius: 0); roofG.materials = [wallMat]
        let roofN = SCNNode(geometry: roofG); roofN.position = SCNVector3(-26.5, 5.0, 14.5); roofN.castsShadow = true; scene.rootNode.addChildNode(roofN)
        let bShadeG = SCNPlane(width: 17.0, height: 14.0); let bShadeM = SCNMaterial(); bShadeM.diffuse.contents = UIColor(hex: 0x161210, alpha: 0.36); bShadeM.lightingModel = .constant; bShadeM.writesToDepthBuffer = false; bShadeG.materials = [bShadeM]
        let bShadeN = SCNNode(geometry: bShadeG); bShadeN.eulerAngles.x = -Float.pi / 2; bShadeN.position = SCNVector3(-26.5, 0.014, 14.5); scene.rootNode.addChildNode(bShadeN)

        // CT Spawn arch & side walls
        addArchWall(x: 0, z: 22.8, width: 16, height: 5.2, depth: 2.0, archW: 10.5, springY: 2.5, mat: wallMat, trim: trimMat)
        _ = addBox(-8, 0, 25, 2.2, 4.6, 6.5, mat: wallMat)
        _ = addBox(8, 0, 25, 2.2, 4.6, 6.5, mat: wallMat)

        // Sun-shade awnings
        let awBlue = makePBR(diffuse: UIColor(hex: 0x3B6380), rough: 0.92); awBlue.isDoubleSided = true
        let awRed = makePBR(diffuse: UIColor(hex: 0x9B4534), rough: 0.92); awRed.isDoubleSided = true
        for (ax, ay, az, aw, ad, mat) in [(-6, 4.8, 17.5, 9.5, 4.8, awBlue), (22, 4.9, 6, 8.5, 5.0, awRed), (-23, 4.6, -6, 7.5, 4.2, awBlue)] {
            let g = SCNPlane(width: CGFloat(aw), height: CGFloat(ad)); g.materials = [mat]
            let n = SCNNode(geometry: g); n.eulerAngles.x = -Float.pi / 2; n.position = SCNVector3(Float(ax), Float(ay), Float(az)); n.castsShadow = true
            scene.rootNode.addChildNode(n)
        }

        // Ribbed industrial barrels
        for (bx, bz, hex) in [(-11.0, 20.5, 0x3B6682), (-10.0, 19.6, 0x9B4534), (13.5, 1.2, 0x9B4534), (29.0, -11.0, 0x3B6682), (-31.0, -22.0, 0x9B4534), (6.5, -24.0, 0x3B6682)] {
            let bm = makePBR(diffuse: UIColor(hex: hex), rough: 0.48, metal: 0.52)
            let cg = SCNCylinder(radius: 0.42, height: 1.22); cg.materials = [bm]
            let cn = SCNNode(geometry: cg); cn.position = SCNVector3(Float(bx), 0.61, Float(bz)); cn.castsShadow = true; cn.categoryBitMask = kCategoryWall
            scene.rootNode.addChildNode(cn); addAoRadial(Float(bx), 0, Float(bz), radius: 0.85)
            colliders.append(ColliderAABB(minX: Float(bx) - 0.52, maxX: Float(bx) + 0.52, minY: 0, maxY: 1.25, minZ: Float(bz) - 0.52, maxZ: Float(bz) + 0.52, radar: false))
        }

        // Date palms around arena corners
        let trunkMat = makePBR(diffuse: UIColor(hex: 0x765336), rough: 0.94)
        let leafMat = makePBR(diffuse: UIColor(hex: 0x4E7338), rough: 0.84); leafMat.isDoubleSided = true
        for (px, pz) in [(-32, 31), (32, 30), (32, -31), (-32, -30), (12, -30)] {
            let pNode = SCNNode(); pNode.position = SCNVector3(Float(px), 0, Float(pz))
            let tg = SCNCylinder(radius: 0.34, height: 7.4); tg.materials = [trunkMat]
            let tn = SCNNode(geometry: tg); tn.position.y = 3.7; tn.castsShadow = true; pNode.addChildNode(tn)
            for i in 0..<7 {
                let lg = SCNBox(width: 0.85, height: 0.08, length: 3.8, chamferRadius: 0.04); lg.materials = [leafMat]
                let ln = SCNNode(geometry: lg)
                let pivot = SCNNode(); pivot.position.y = 7.3; pivot.eulerAngles.y = Float(i) * Float.pi * 2 / 7
                ln.position.z = 1.75; ln.eulerAngles.x = 0.42; pivot.addChildNode(ln); pNode.addChildNode(pivot)
            }
            scene.rootNode.addChildNode(pNode); addAoRadial(Float(px), 0, Float(pz), radius: 1.15)
        }

        enemySpawns = [
            SCNVector3(0, 0, -25), SCNVector3(-22, 0, -26), SCNVector3(24, 1.35, -23), SCNVector3(-27, 0, -6),
            SCNVector3(26, 0, 8), SCNVector3(-12, 0, -14), SCNVector3(11, 0, -17), SCNVector3(28, 0, 28)
        ]
        patrolWaypoints = [
            SCNVector3(0, 0, -18), SCNVector3(-8, 0, -8), SCNVector3(8, 0, -8), SCNVector3(0, 0, 5),
            SCNVector3(-20, 0, -10), SCNVector3(-25, 0, -22), SCNVector3(21, 0, 3), SCNVector3(22, 1.35, -16),
            SCNVector3(12, 0, 15), SCNVector3(-12, 0, 16)
        ]
    }

    private func buildDustMotes() {
        let holder = SCNNode()
        let g = SCNSphere(radius: 0.06)
        let m = SCNMaterial(); m.diffuse.contents = UIColor(hex: 0xFFE8BA, alpha: 0.42); m.lightingModel = .constant; m.writesToDepthBuffer = false
        g.materials = [m]
        for _ in 0..<45 {
            let n = SCNNode(geometry: g)
            n.position = SCNVector3(Float.random(in: -28...28), Float.random(in: 1.2...6.8), Float.random(in: -28...28))
            holder.addChildNode(n)
        }
        dustNode = holder
        scene.rootNode.addChildNode(holder)
    }

    private func shadeAt(_ x: Float, _ z: Float) -> Float {
        if x > -35.5 && x < -17.5 && z > 7.2 && z < 21.8 { return 0.85 }
        if x > -10.8 && x < -1.2 && z > 15.0 && z < 20.0 { return 0.45 }
        if x > 17.6 && x < 26.4 && z > 3.5 && z < 8.5 { return 0.45 }
        if x > -26.8 && x < -19.2 && z > -8.2 && z < -3.8 { return 0.45 }
        return 0
    }

    private func zoneLabelAt(_ x: Float, _ z: Float) -> String {
        if x > 14 && z < -6 { return "Bombsite A" }
        if x > 16 && z >= -6 { return "A Long" }
        if x < -14 && z < -6 { return "Bombsite B" }
        if x < -16 && z >= -6 { return "B Tunnels" }
        if z > 18 { return "CT Spawn" }
        if z < -18 { return "T Spawn" }
        return "Mid Doors"
    }

    // MARK: - Weapon Viewmodels

    private func buildAllViewmodels() {
        let steel = makePBR(diffuse: UIColor(hex: 0x384049), rough: 0.28, metal: 0.88)
        let darkSteel = makePBR(diffuse: UIColor(hex: 0x1A1E24), rough: 0.36, metal: 0.86)
        let chrome = makePBR(diffuse: UIColor(hex: 0xDFE4EA), rough: 0.14, metal: 0.96)
        let walnut = makePBR(diffuse: UIColor(hex: 0x9F5D30), rough: 0.50, metal: 0.05)
        let olive = makePBR(diffuse: UIColor(hex: 0x4C5A3F), rough: 0.64, metal: 0.08)
        let gold = makePBR(diffuse: UIColor(hex: 0xD18A32), rough: 0.16, metal: 0.95)
        let gloveMat = makePBR(diffuse: UIColor(hex: 0x22252B), rough: 0.72, metal: 0.1)
        let sleeveMat = makePBR(diffuse: tex.camoFabric, rough: 0.88)

        for wid in WeaponId.allCases {
            let vm = WeaponViewmodel()
            func addPart(_ geo: SCNGeometry, mat: SCNMaterial, pos: SCNVector3, rot: SCNVector3 = SCNVector3Zero, parent: SCNNode? = nil) {
                geo.materials = [mat]
                let n = SCNNode(geometry: geo); n.position = pos; n.eulerAngles = rot
                (parent ?? vm.root).addChildNode(n)
            }

            // Sculpted tactical forearms & gloves
            let lArm = SCNCapsule(capRadius: 0.032, height: 0.30)
            addPart(lArm, mat: sleeveMat, pos: SCNVector3(-0.06, -0.09, -0.02), rot: SCNVector3(Float.pi / 2 + 0.18, 0.24, 0))
            addPart(SCNSphere(radius: 0.036), mat: gloveMat, pos: SCNVector3(-0.015, -0.05, -0.14))
            let rArm = SCNCapsule(capRadius: 0.034, height: 0.28)
            addPart(rArm, mat: sleeveMat, pos: SCNVector3(0.05, -0.12, 0.16), rot: SCNVector3(Float.pi / 2 + 0.12, -0.12, 0))
            addPart(SCNSphere(radius: 0.038), mat: gloveMat, pos: SCNVector3(0.0, -0.065, 0.06))

            let flashG = SCNPlane(width: 0.24, height: 0.24)
            let flashM = SCNMaterial(); flashM.diffuse.contents = tex.muzzleFlash; flashM.lightingModel = .constant; flashM.blendMode = .add; flashM.writesToDepthBuffer = false; flashG.materials = [flashM]
            vm.muzzleFlash.geometry = flashG; vm.muzzleFlash.opacity = 0; vm.root.addChildNode(vm.muzzleFlash)
            vm.root.addChildNode(vm.boltNode); vm.root.addChildNode(vm.magNode)

            switch wid {
            case .ak47:
                addPart(SCNBox(width: 0.046, height: 0.068, length: 0.36, chamferRadius: 0.008), mat: darkSteel, pos: SCNVector3(0, 0.0, 0.0))
                addPart(SCNCylinder(radius: 0.025, height: 0.30), mat: steel, pos: SCNVector3(0, 0.028, 0.0), rot: SCNVector3(Float.pi / 2, 0, 0))
                addPart(SCNBox(width: 0.042, height: 0.072, length: 0.24, chamferRadius: 0.012), mat: walnut, pos: SCNVector3(0, -0.012, 0.27), rot: SCNVector3(-0.08, 0, 0))
                addPart(SCNBox(width: 0.044, height: 0.056, length: 0.22, chamferRadius: 0.012), mat: walnut, pos: SCNVector3(0, -0.004, -0.24))
                addPart(SCNCylinder(radius: 0.012, height: 0.42), mat: steel, pos: SCNVector3(0, 0.012, -0.34), rot: SCNVector3(Float.pi / 2, 0, 0))
                addPart(SCNBox(width: 0.032, height: 0.14, length: 0.058, chamferRadius: 0.006), mat: walnut, pos: SCNVector3(0, -0.068, -0.08), rot: SCNVector3(-0.28, 0, 0), parent: vm.magNode)
                addPart(SCNBox(width: 0.016, height: 0.018, length: 0.08, chamferRadius: 0.003), mat: chrome, pos: SCNVector3(0.028, 0.015, -0.04), parent: vm.boltNode)
                vm.muzzleFlash.position = SCNVector3(0, 0.012, -0.58); vm.magBaseY = 0
            case .m4a1s:
                addPart(SCNBox(width: 0.044, height: 0.07, length: 0.34, chamferRadius: 0.008), mat: darkSteel, pos: SCNVector3(0, 0.0, 0.0))
                addPart(SCNBox(width: 0.038, height: 0.058, length: 0.24, chamferRadius: 0.010), mat: darkSteel, pos: SCNVector3(0, -0.008, 0.26))
                addPart(SCNCylinder(radius: 0.020, height: 0.30), mat: steel, pos: SCNVector3(0, 0.012, -0.26), rot: SCNVector3(Float.pi / 2, 0, 0))
                addPart(SCNCylinder(radius: 0.021, height: 0.26), mat: darkSteel, pos: SCNVector3(0, 0.012, -0.52), rot: SCNVector3(Float.pi / 2, 0, 0))
                addPart(SCNBox(width: 0.026, height: 0.125, length: 0.052, chamferRadius: 0.005), mat: steel, pos: SCNVector3(0, -0.08, -0.06), parent: vm.magNode)
                addPart(SCNBox(width: 0.018, height: 0.018, length: 0.06, chamferRadius: 0.003), mat: chrome, pos: SCNVector3(0.026, 0.014, -0.02), parent: vm.boltNode)
                vm.muzzleFlash.position = SCNVector3(0, 0.012, -0.68); vm.magBaseY = 0
            case .awp:
                addPart(SCNBox(width: 0.052, height: 0.075, length: 0.56, chamferRadius: 0.012), mat: olive, pos: SCNVector3(0, -0.01, -0.02))
                addPart(SCNBox(width: 0.048, height: 0.085, length: 0.28, chamferRadius: 0.014), mat: olive, pos: SCNVector3(0, -0.018, 0.30))
                addPart(SCNCylinder(radius: 0.013, height: 0.62), mat: steel, pos: SCNVector3(0, 0.018, -0.52), rot: SCNVector3(Float.pi / 2, 0, 0))
                addPart(SCNCylinder(radius: 0.024, height: 0.34), mat: darkSteel, pos: SCNVector3(0, 0.075, -0.06), rot: SCNVector3(Float.pi / 2, 0, 0))
                addPart(SCNCylinder(radius: 0.030, height: 0.06), mat: darkSteel, pos: SCNVector3(0, 0.075, -0.22), rot: SCNVector3(Float.pi / 2, 0, 0))
                addPart(SCNBox(width: 0.030, height: 0.08, length: 0.07, chamferRadius: 0.005), mat: darkSteel, pos: SCNVector3(0, -0.062, -0.06), parent: vm.magNode)
                addPart(SCNSphere(radius: 0.014), mat: chrome, pos: SCNVector3(0.042, 0.012, 0.06), parent: vm.boltNode)
                vm.muzzleFlash.position = SCNVector3(0, 0.018, -0.86); vm.magBaseY = 0
            case .deagle:
                addPart(SCNBox(width: 0.038, height: 0.048, length: 0.25, chamferRadius: 0.006), mat: chrome, pos: SCNVector3(0, 0.028, -0.06), parent: vm.boltNode)
                addPart(SCNBox(width: 0.036, height: 0.036, length: 0.22, chamferRadius: 0.006), mat: steel, pos: SCNVector3(0, -0.004, -0.05))
                addPart(SCNBox(width: 0.034, height: 0.11, length: 0.056, chamferRadius: 0.008), mat: darkSteel, pos: SCNVector3(0, -0.06, 0.04), rot: SCNVector3(-0.22, 0, 0), parent: vm.magNode)
                vm.muzzleFlash.position = SCNVector3(0, 0.028, -0.24); vm.magBaseY = 0
            case .knife:
                addPart(SCNCylinder(radius: 0.016, height: 0.14), mat: darkSteel, pos: SCNVector3(0, 0, -0.06), rot: SCNVector3(Float.pi / 2 + 0.15, 0, 0))
                addPart(SCNTorus(ringRadius: 0.024, pipeRadius: 0.007), mat: gold, pos: SCNVector3(0, -0.01, 0.015), rot: SCNVector3(0, Float.pi / 2, 0))
                let bp = UIBezierPath()
                bp.move(to: CGPoint(x: 0, y: 0))
                bp.addQuadCurve(to: CGPoint(x: 0.14, y: -0.08), controlPoint: CGPoint(x: 0.09, y: 0.02))
                bp.addQuadCurve(to: CGPoint(x: 0, y: -0.028), controlPoint: CGPoint(x: 0.08, y: -0.04))
                bp.close()
                let bg = SCNShape(path: bp, extrusionDepth: 0.006); bg.chamferRadius = 0.002; bg.materials = [gold]
                let bn = SCNNode(geometry: bg); bn.position = SCNVector3(0, 0.01, -0.12); bn.eulerAngles = SCNVector3(0, Float.pi / 2, 0)
                vm.root.addChildNode(bn)
            }

            if let spec = kWeapons[wid] { vm.root.position = spec.hipPos }
            vm.root.isHidden = (wid != weaponId)
            vmRoot.addChildNode(vm.root)
            viewmodels[wid] = vm
        }
    }

    // MARK: - Enemy Archetypes (Dust II Lookalikes) + Hip→Knee→Ankle Rig

    private func buildEnemySoldier(slotIdx: Int, id: Int) -> EnemyState {
        let e = EnemyState(id: id, name: botNames[(id - 1) % botNames.count], spawn: enemySpawns[slotIdx % enemySpawns.count], patrolIdx: (slotIdx * 2) % patrolWaypoints.count)
        let arch = slotIdx % 3 // 0: Elite Crew, 1: Phoenix Connexion, 2: Desert Guerrilla

        let shirtColor: Int = arch == 0 ? 0x6F674D : arch == 1 ? 0x2F3338 : 0x8F7652
        let pantsColor: Int = arch == 0 ? 0x4E4638 : arch == 1 ? 0x22252B : 0x4A463B
        let vestColor: Int = arch == 0 ? 0x474E3D : arch == 1 ? 0xC28B2C : 0x5B4F3B

        let shirtMat = makePBR(diffuse: UIColor(hex: shirtColor), rough: 0.88)
        let pantsMat = makePBR(diffuse: UIColor(hex: pantsColor), rough: 0.90)
        let vestMat = makePBR(diffuse: UIColor(hex: vestColor), rough: 0.78)
        let skinMat = makePBR(diffuse: UIColor(hex: 0xC69372), rough: 0.65)
        let bootMat = makePBR(diffuse: UIColor(hex: 0x2A231E), rough: 0.78)
        let darkMat = makePBR(diffuse: UIColor(hex: 0x1B1F25), rough: 0.42, metal: 0.78)
        e.tintMaterials = [shirtMat, pantsMat, vestMat]

        func hitTag(_ node: SCNNode, zone: String) {
            node.name = "enemy:\(id):\(zone)"
            node.categoryBitMask = kCategoryEnemyHit
        }

        // Contact shadow under feet
        let csG = SCNPlane(width: 1.05, height: 1.05)
        let csM = SCNMaterial(); csM.diffuse.contents = tex.aoRadial; csM.lightingModel = .constant; csM.writesToDepthBuffer = false; csM.transparency = 0.72
        csG.materials = [csM]; e.contactShadow.geometry = csG; e.contactShadow.eulerAngles.x = -Float.pi / 2; e.contactShadow.position.y = 0.02
        e.root.addChildNode(e.contactShadow)

        // Pelvis / hips at y = 0.94
        e.hips.position = SCNVector3(0, 0.94, 0)
        let pelG = SCNCapsule(capRadius: 0.14, height: 0.28); pelG.materials = [pantsMat]
        let pelN = SCNNode(geometry: pelG); pelN.eulerAngles.z = Float.pi / 2; hitTag(pelN, zone: "chest"); e.hips.addChildNode(pelN)
        e.root.addChildNode(e.hips)

        // Torso
        e.torso.position = SCNVector3(0, 0.08, 0)
        let chestG = SCNBox(width: 0.38, height: 0.48, length: 0.22, chamferRadius: 0.07); chestG.materials = [shirtMat]
        let chestN = SCNNode(geometry: chestG); chestN.position.y = 0.24; chestN.castsShadow = true; hitTag(chestN, zone: "chest"); e.torso.addChildNode(chestN)
        let vestG = SCNBox(width: 0.40, height: 0.36, length: 0.25, chamferRadius: 0.06); vestG.materials = [vestMat]
        let vestN = SCNNode(geometry: vestG); vestN.position.y = 0.26; vestN.castsShadow = true; hitTag(vestN, zone: "chest"); e.torso.addChildNode(vestN)
        e.hips.addChildNode(e.torso)

        // Head with archetype accessories
        e.head.position = SCNVector3(0, 0.56, 0)
        let headG = SCNSphere(radius: 0.125); headG.materials = [arch == 1 ? darkMat : skinMat]
        let headN = SCNNode(geometry: headG); headN.position.y = 0.08; headN.castsShadow = true; hitTag(headN, zone: "head"); e.head.addChildNode(headN)
        if arch == 0 {
            let wrapG = SCNSphere(radius: 0.136); let wm = makePBR(diffuse: tex.shemagh, rough: 0.92); wrapG.materials = [wm]
            let wn = SCNNode(geometry: wrapG); wn.position = SCNVector3(0, 0.125, -0.02); wn.eulerAngles.x = -0.22; e.head.addChildNode(wn)
            let agalG = SCNTorus(ringRadius: 0.122, pipeRadius: 0.014); agalG.materials = [darkMat]
            let an = SCNNode(geometry: agalG); an.position = SCNVector3(0, 0.175, -0.02); an.eulerAngles.x = -0.22; e.head.addChildNode(an)
            let shadeG = SCNBox(width: 0.15, height: 0.042, length: 0.02, chamferRadius: 0.01); shadeG.materials = [darkMat]
            let sn = SCNNode(geometry: shadeG); sn.position = SCNVector3(0, 0.085, 0.118); e.head.addChildNode(sn)
        } else if arch == 2 {
            let bandG = SCNTorus(ringRadius: 0.126, pipeRadius: 0.018); bandG.materials = [makePBR(diffuse: UIColor(hex: 0xA82424), rough: 0.85)]
            let bn = SCNNode(geometry: bandG); bn.position = SCNVector3(0, 0.12, 0); e.head.addChildNode(bn)
        }
        e.torso.addChildNode(e.head)

        // Arms & AK rifle pointing +Z
        e.leftArm.position = SCNVector3(-0.23, 0.42, 0.04)
        e.rightArm.position = SCNVector3(0.23, 0.42, 0.04)
        let armG = SCNCapsule(capRadius: 0.056, height: 0.44); armG.materials = [shirtMat]
        let lArmN = SCNNode(geometry: armG); lArmN.position = SCNVector3(0.08, -0.10, 0.22); lArmN.eulerAngles = SCNVector3(Float.pi / 2 - 0.15, 0.35, 0); hitTag(lArmN, zone: "limb"); e.leftArm.addChildNode(lArmN)
        let rArmN = SCNNode(geometry: armG); rArmN.position = SCNVector3(-0.04, -0.10, 0.18); rArmN.eulerAngles = SCNVector3(Float.pi / 2 - 0.1, -0.1, 0); hitTag(rArmN, zone: "limb"); e.rightArm.addChildNode(rArmN)
        let gunG = SCNBox(width: 0.05, height: 0.09, length: 0.68, chamferRadius: 0.01); gunG.materials = [darkMat]
        let gunN = SCNNode(geometry: gunG); gunN.position = SCNVector3(-0.02, -0.09, 0.40); gunN.castsShadow = true; e.rightArm.addChildNode(gunN)
        e.gunMuzzle.position = SCNVector3(-0.02, -0.08, 0.78); e.rightArm.addChildNode(e.gunMuzzle)
        let mfg = SCNPlane(width: 0.32, height: 0.32); let mfm = SCNMaterial(); mfm.diffuse.contents = tex.muzzleFlash; mfm.lightingModel = .constant; mfm.blendMode = .add; mfm.writesToDepthBuffer = false; mfg.materials = [mfm]
        e.muzzleSprite.geometry = mfg; e.muzzleSprite.opacity = 0; e.gunMuzzle.addChildNode(e.muzzleSprite)
        e.torso.addChildNode(e.leftArm); e.torso.addChildNode(e.rightArm)

        // Hierarchical hip → knee → ankle legs
        func buildLeg(hip: SCNNode, knee: SCNNode, foot: SCNNode, xOffset: Float) {
            hip.position = SCNVector3(xOffset, -0.02, 0)
            let thighG = SCNCapsule(capRadius: 0.082, height: 0.46); thighG.materials = [pantsMat]
            let thighN = SCNNode(geometry: thighG); thighN.position.y = -0.22; thighN.castsShadow = true; hitTag(thighN, zone: "limb"); hip.addChildNode(thighN)
            knee.position = SCNVector3(0, -0.44, 0)
            let shinG = SCNCapsule(capRadius: 0.068, height: 0.44); shinG.materials = [pantsMat]
            let shinN = SCNNode(geometry: shinG); shinN.position.y = -0.20; shinN.castsShadow = true; hitTag(shinN, zone: "limb"); knee.addChildNode(shinN)
            foot.position = SCNVector3(0, -0.42, 0)
            let bootG = SCNBox(width: 0.12, height: 0.10, length: 0.24, chamferRadius: 0.03); bootG.materials = [bootMat]
            let bootN = SCNNode(geometry: bootG); bootN.position = SCNVector3(0, -0.02, 0.05); bootN.castsShadow = true; foot.addChildNode(bootN)
            knee.addChildNode(foot); hip.addChildNode(knee); e.hips.addChildNode(hip)
        }
        buildLeg(hip: e.leftLeg, knee: e.leftKnee, foot: e.leftFoot, xOffset: -0.115)
        buildLeg(hip: e.rightLeg, knee: e.rightKnee, foot: e.rightFoot, xOffset: 0.115)

        e.root.position = e.pos
        scene.rootNode.addChildNode(e.root)
        return e
    }

    private func spawnInitialEnemies(count: Int) {
        for i in 0..<count {
            let id = nextEnemyId; nextEnemyId += 1
            enemies.append(buildEnemySoldier(slotIdx: i, id: id))
        }
    }

    private func clearEnemies() {
        for e in enemies { e.root.removeFromParentNode() }
        enemies.removeAll()
    }

    // MARK: - Collision & Raycast

    private func groundHeightAt(_ x: Float, _ z: Float, _ currentY: Float) -> Float {
        var gy: Float = 0
        for r in ramps where x >= r.minX && x <= r.maxX && z >= r.minZ && z <= r.maxZ {
            let t = r.axisX ? clampF((x - r.minX) / (r.maxX - r.minX), 0, 1) : clampF((r.maxZ - z) / (r.maxZ - r.minZ), 0, 1)
            gy = max(gy, lerpF(r.startY, r.endY, t))
        }
        for c in colliders where x + kPlayerRadius > c.minX && x - kPlayerRadius < c.maxX && z + kPlayerRadius > c.minZ && z - kPlayerRadius < c.maxZ {
            if currentY + 0.5 >= c.maxY && c.maxY <= 2.2 { gy = max(gy, c.maxY) }
        }
        return gy
    }

    private func resolveHorizontal(_ pos: inout SCNVector3, radius: Float) {
        for c in colliders {
            if pos.y + 1.7 <= c.minY || pos.y + 0.55 >= c.maxY { continue }
            if pos.x + radius > c.minX && pos.x - radius < c.maxX && pos.z + radius > c.minZ && pos.z - radius < c.maxZ {
                let pL = pos.x + radius - c.minX, pR = c.maxX - (pos.x - radius)
                let pB = pos.z + radius - c.minZ, pF = c.maxZ - (pos.z - radius)
                let m = min(min(pL, pR), min(pB, pF))
                if m == pL { pos.x = c.minX - radius }
                else if m == pR { pos.x = c.maxX + radius }
                else if m == pB { pos.z = c.minZ - radius }
                else { pos.z = c.maxZ + radius }
            }
        }
        pos.x = clampF(pos.x, -34.2, 34.2)
        pos.z = clampF(pos.z, -34.2, 34.2)
    }

    private func hasLineOfSight(from: SCNVector3, to: SCNVector3) -> Bool {
        let hits = scene.rootNode.hitTestWithSegment(from: from, to: to, options: [
            SCNHitTestOption.categoryBitMask.rawValue: kCategoryWall,
            SCNHitTestOption.searchMode.rawValue: SCNHitTestSearchMode.closest.rawValue,
        ])
        return hits.isEmpty
    }

    // MARK: - Shooting & FX

    private func forwardVector(yaw: Float, pitch: Float) -> SCNVector3 {
        let cp = cos(pitch)
        return v3Norm(SCNVector3(-sin(yaw) * cp, sin(pitch), -cos(yaw) * cp))
    }

    private func tryFire() {
        guard phase == .playing, !isReloading, fireCooldown <= 0, let spec = kWeapons[weaponId] else { return }
        if !spec.isMelee {
            if (ammoByWeapon[weaponId] ?? 0) <= 0 {
                sound.playClick(freq: 1900, vol: 0.14)
                fireCooldown = 0.25
                triggerReload()
                return
            }
            ammoByWeapon[weaponId] = max(0, (ammoByWeapon[weaponId] ?? 0) - 1)
        }
        fireCooldown = 1.0 / spec.fireRate
        sound.playGunshot(weaponId)

        if spec.isMelee {
            knifeSlashTimer = 0.28
        } else {
            vmRecoilZ = weaponId == .awp ? 0.14 : weaponId == .deagle ? 0.08 : 0.05
            vmRecoilPitch = weaponId == .awp ? 0.18 : weaponId == .deagle ? 0.14 : 0.065
            vmFlashTimer = spec.suppressed ? 0.045 : 0.065
            if let vm = viewmodels[weaponId] {
                vm.muzzleFlash.opacity = spec.suppressed ? 0.5 : 0.95
                vm.muzzleFlash.eulerAngles.z = Float.random(in: 0...(Float.pi * 2))
            }
            if hudConfig.graphics.effects && !spec.suppressed {
                let d = forwardVector(yaw: yaw, pitch: pitch)
                muzzleLightNode.position = v3Add(SCNVector3(playerPos.x, playerPos.y + currentEyeH - 0.1, playerPos.z), v3Mul(d, 0.9))
                muzzleLight.intensity = 900
                muzzleLightTimer = 0.055
            }
        }

        let speed = hypot(playerVel.x, playerVel.z)
        let spread = (spec.baseSpread + (speed > 0.6 ? spec.moveSpread * (speed / 6.2) : 0) + recoilAccum * 0.18)
            * (isCrouching ? 0.65 : 1.0) * (zoomStage > 0 ? 0.18 : 1.0)
        let dir = forwardVector(yaw: yaw + Float.random(in: -spread...spread), pitch: pitch + Float.random(in: -spread...spread))
        let origin = SCNVector3(playerPos.x, playerPos.y + currentEyeH, playerPos.z)
        let farEnd = v3Add(origin, v3Mul(dir, spec.range))

        let wallHits = scene.rootNode.hitTestWithSegment(from: origin, to: farEnd, options: [
            SCNHitTestOption.categoryBitMask.rawValue: kCategoryWall,
            SCNHitTestOption.searchMode.rawValue: SCNHitTestSearchMode.closest.rawValue,
        ])
        let wallDist = wallHits.first.map { v3Len(v3Sub($0.worldCoordinates, origin)) } ?? spec.range
        var hitPoint = wallHits.first?.worldCoordinates ?? farEnd

        let enemyHits = scene.rootNode.hitTestWithSegment(from: origin, to: farEnd, options: [
            SCNHitTestOption.categoryBitMask.rawValue: kCategoryEnemyHit,
            SCNHitTestOption.searchMode.rawValue: SCNHitTestSearchMode.closest.rawValue,
            SCNHitTestOption.ignoreHiddenNodes.rawValue: true,
        ])
        var hitEnemy = false
        if let eh = enemyHits.first, v3Len(v3Sub(eh.worldCoordinates, origin)) < wallDist,
           let parts = eh.node.name?.split(separator: ":"), parts.count == 3, let eId = Int(parts[1]),
           let enemy = enemies.first(where: { $0.id == eId && $0.alive }) {
            hitEnemy = true
            hitPoint = eh.worldCoordinates
            let zone = String(parts[2])
            let isHS = (zone == "head")
            let mult: Float = isHS ? spec.headshotMult : (zone == "chest" ? 1.0 : 0.75)
            applyDamageToEnemy(enemy, dmg: spec.damage * mult, headshot: isHS, point: hitPoint)
        }

        if !hitEnemy && !wallHits.isEmpty && !spec.isMelee {
            spawnParticles(at: hitPoint, color: UIColor(hex: 0xDAC194), count: 5, speed: 3.0)
        }

        if !spec.isMelee {
            let mStart = v3Add(origin, v3Mul(dir, 0.7))
            spawnTracer(from: mStart, to: hitPoint, color: spec.suppressed ? 0xFFE9A8 : 0xFFCC66, life: 0.08)
            pitch = clampF(pitch + spec.recoilPitch * Float.random(in: 0.7...1.15), -1.35, 1.35)
            yaw += Float.random(in: -spec.recoilYaw...spec.recoilYaw)
            recoilAccum = min(0.45, recoilAccum + spec.recoilPitch * 2.2)
        }
        if spec.hasScope && zoomStage > 0 { zoomStage = 0 }
    }

    private func applyDamageToEnemy(_ e: EnemyState, dmg: Float, headshot: Bool, point: SCNVector3) {
        e.hp -= dmg
        e.hitFlashTimer = 0.12
        hitMarkerAlpha = 1.0
        hitMarkerHeadshot = headshot
        sound.playHit(headshot: headshot)
        spawnParticles(at: point, color: UIColor(hex: headshot ? 0xFFD24C : 0xC82B2B), count: headshot ? 10 : 5, speed: headshot ? 4.8 : 3.4)

        if e.hp <= 0 {
            e.alive = false
            e.deathTimer = 0
            e.contactShadow.isHidden = true
            kills += 1
            if headshot { headshots += 1; headshotBanner = 1.1 }
            cash = min(16000, cash + (headshot ? 450 : 300))
            let sc = kills * 100 + headshots * 50
            if sc > bestScore { bestScore = sc; UserDefaults.standard.set(bestScore, forKey: kBestScoreKey) }

            killFeed.insert(KillFeedEntry(id: nextKillId, killer: "YOU", victim: e.name, weapon: kWeapons[weaponId]?.shortName ?? "", headshot: headshot, isPlayerKill: true, timestamp: elapsed), at: 0)
            nextKillId += 1
            if killFeed.count > 5 { killFeed.removeLast() }

            if mode == .deathmatch && kills >= targetKills {
                phase = .victory; sound.playRoundChime(win: true)
            } else if mode == .rounds && enemies.filter({ $0.alive }).isEmpty {
                ctScore += 1; cash = min(16000, cash + 2000); sound.playRoundChime(win: true)
                if ctScore >= 3 || round >= maxRounds {
                    phase = ctScore >= tScore ? .victory : .defeat
                } else {
                    phase = .roundEnd; roundEndDelay = 2.6; roundResultText = "ROUND \(round) WON"
                }
            }
        }
    }

    private func spawnTracer(from: SCNVector3, to: SCNVector3, color: Int, life: Float) {
        let len = max(0.05, v3Len(v3Sub(to, from)))
        let g = SCNBox(width: 0.018, height: 0.018, length: CGFloat(len), chamferRadius: 0)
        let m = SCNMaterial(); m.diffuse.contents = UIColor(hex: color, alpha: 0.85); m.lightingModel = .constant; g.materials = [m]
        let n = SCNNode(geometry: g)
        n.position = v3Mul(v3Add(from, to), 0.5)
        n.look(at: to, up: SCNVector3(0, 1, 0), localFront: SCNVector3(0, 0, -1))
        scene.rootNode.addChildNode(n)
        tracers.append((n, 0, life))
    }

    private func spawnParticles(at origin: SCNVector3, color: UIColor, count: Int, speed: Float) {
        let g = SCNBox(width: 0.075, height: 0.075, length: 0.075, chamferRadius: 0)
        let m = SCNMaterial(); m.diffuse.contents = color; m.lightingModel = .constant; g.materials = [m]
        for _ in 0..<count {
            let n = SCNNode(geometry: g); n.position = origin
            scene.rootNode.addChildNode(n)
            particles.append((n, SCNVector3(Float.random(in: -speed...speed), Float.random(in: 1.0...(speed * 1.1)), Float.random(in: -speed...speed)), 0, Float.random(in: 0.25...0.48)))
        }
    }

    // MARK: - Game Loop (SCNSceneRendererDelegate)

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        if lastUpdateTime == 0 { lastUpdateTime = time; return }
        let dt = Float(min(0.05, max(0.001, time - lastUpdateTime)))
        lastUpdateTime = time

        stateLock.lock()
        stepSimulation(dt)
        let shouldEmit = (time - lastSnapTime) >= 0.045
        let snap = shouldEmit ? buildSnapshot() : nil
        if shouldEmit { lastSnapTime = time }
        stateLock.unlock()

        if let s = snap {
            DispatchQueue.main.async { [weak self] in
                self?.renderHUD(s)
            }
        }
    }

    private func stepSimulation(_ dt: Float) {
        elapsed += dt
        hitMarkerAlpha = max(0, hitMarkerAlpha - dt * 4.5)
        damageFlash = max(0, damageFlash - dt * 2.2)
        headshotBanner = max(0, headshotBanner - dt * 1.1)
        recoilAccum = max(0, recoilAccum - dt * 1.4)

        if phase == .menu {
            let a = elapsed * 0.16
            cameraPivot.position = SCNVector3(sin(a) * 21, 8.2 + sin(elapsed * 0.35) * 0.8, 12 + cos(a) * 18)
            cameraPivot.eulerAngles = SCNVector3Zero
            cameraNode.eulerAngles = SCNVector3Zero
            cameraPivot.look(at: SCNVector3(0, 2.2, -8))
            vmRoot.isHidden = true
            updateEnemies(dt, canAttack: false)
            updateEffects(dt)
            return
        }
        vmRoot.isHidden = false

        if phase == .roundEnd {
            roundEndDelay -= dt
            updateEffects(dt)
            if roundEndDelay <= 0 {
                round += 1; phase = .playing; resetPlayerAndWeapons(refillAll: true)
                clearEnemies(); spawnInitialEnemies(count: 5); timerSeconds = 115
            }
            return
        }
        if phase != .playing { updateEffects(dt); return }

        if mode != .practice {
            timerSeconds = max(0, timerSeconds - dt)
            if timerSeconds <= 0 {
                if mode == .deathmatch { phase = kills >= targetKills ? .victory : .defeat }
                else { tScore += 1; phase = ctScore >= tScore ? .victory : .defeat }
                sound.playRoundChime(win: phase == .victory)
                return
            }
        }

        guard let spec = kWeapons[weaponId] else { return }
        let mx = Float(moveInput.x), my = Float(moveInput.y)
        let maxSpeed = 6.2 * spec.moveSpeedMult * (isCrouching ? 0.56 : 1.0) * (zoomStage > 0 ? 0.68 : 1.0)
        let wishX = -sin(yaw) * my + cos(yaw) * mx
        let wishZ = -cos(yaw) * my - sin(yaw) * mx
        playerVel.x = dampF(playerVel.x, wishX * maxSpeed, 14, dt)
        playerVel.z = dampF(playerVel.z, wishZ * maxSpeed, 14, dt)
        playerVel.y -= 19.5 * dt

        playerPos.x += playerVel.x * dt
        playerPos.z += playerVel.z * dt
        resolveHorizontal(&playerPos, radius: kPlayerRadius)

        let gy = groundHeightAt(playerPos.x, playerPos.z, playerPos.y)
        let prevVy = playerVel.y
        playerPos.y += playerVel.y * dt
        if playerPos.y <= gy {
            if !wasGrounded && prevVy < -3.2 {
                landingDip = min(0.22, abs(prevVy) * 0.02); sound.playFootstep()
            }
            playerPos.y = gy; playerVel.y = 0; grounded = true
        } else { grounded = false }
        wasGrounded = grounded
        landingDip = dampF(landingDip, 0, 12, dt)
        currentEyeH = dampF(currentEyeH, isCrouching ? kPlayerCrouchEye : kPlayerStandEye, 14, dt)

        // Figure-8 head bob & exact footstep crossing
        let hSpeed = hypot(playerVel.x, playerVel.z)
        var bobY: Float = 0, bobX: Float = 0
        if grounded && hSpeed > 0.55 {
            let norm = min(1.2, hSpeed / 6.2)
            stepAccum += dt * hSpeed * (isCrouching ? 1.05 : 1.55)
            bobY = sin(stepAccum * Float.pi) * 0.038 * norm
            bobX = cos(stepAccum * Float.pi * 0.5) * 0.022 * norm
            let sIdx = Int((stepAccum + 0.5).rounded(.down))
            if sIdx != lastStepIdx { lastStepIdx = sIdx; sound.playFootstep() }
        } else {
            bobY = sin(elapsed * 1.9) * 0.004
            bobX = cos(elapsed * 0.95) * 0.003
        }
        camRoll = dampF(camRoll, -mx * (zoomStage > 0 ? 0.004 : 0.018), 10, dt)

        cameraPivot.position = SCNVector3(playerPos.x, playerPos.y + currentEyeH + bobY - landingDip, playerPos.z)
        cameraPivot.eulerAngles = SCNVector3(0, yaw, 0)
        cameraNode.eulerAngles = SCNVector3(pitch, 0, camRoll)

        let targetFov: CGFloat = (zoomStage == 2 && spec.zoomFov2 != nil) ? spec.zoomFov2! : (zoomStage == 1 && spec.zoomFov != nil) ? spec.zoomFov! : hudConfig.graphics.fov
        currentFov = CGFloat(dampF(Float(currentFov), Float(targetFov), 14, dt))
        cam.fieldOfView = currentFov

        fireCooldown = max(0, fireCooldown - dt)
        if isFiring && spec.automatic && !isReloading && fireCooldown <= 0 {
            tryFire()
        } else if hudConfig.autoFire && !isReloading && fireCooldown <= 0 && !spec.isMelee {
            let d = forwardVector(yaw: yaw, pitch: pitch)
            let o = SCNVector3(playerPos.x, playerPos.y + currentEyeH, playerPos.z)
            let far = v3Add(o, v3Mul(d, spec.range))
            let wH = scene.rootNode.hitTestWithSegment(from: o, to: far, options: [SCNHitTestOption.categoryBitMask.rawValue: kCategoryWall, SCNHitTestOption.searchMode.rawValue: SCNHitTestSearchMode.closest.rawValue])
            let wD = wH.first.map { v3Len(v3Sub($0.worldCoordinates, o)) } ?? spec.range
            let eH = scene.rootNode.hitTestWithSegment(from: o, to: far, options: [SCNHitTestOption.categoryBitMask.rawValue: kCategoryEnemyHit, SCNHitTestOption.searchMode.rawValue: SCNHitTestSearchMode.closest.rawValue, SCNHitTestOption.ignoreHiddenNodes.rawValue: true])
            if let hit = eH.first, v3Len(v3Sub(hit.worldCoordinates, o)) < wD { tryFire() }
        }

        if isReloading {
            reloadTimer -= dt
            if reloadTimer <= 0 {
                let need = spec.magSize - (ammoByWeapon[weaponId] ?? 0)
                let load = min(need, reserveByWeapon[weaponId] ?? 0)
                ammoByWeapon[weaponId] = (ammoByWeapon[weaponId] ?? 0) + load
                reserveByWeapon[weaponId] = (reserveByWeapon[weaponId] ?? 0) - load
                isReloading = false
            }
        }

        updateShadowFocus()
        updateViewmodel(dt, spec: spec, bobX: bobX, bobY: bobY)
        updateEnemies(dt, canAttack: mode != .practice)
        updateEffects(dt)
    }

    private func updateViewmodel(_ dt: Float, spec: WeaponSpec, bobX: Float, bobY: Float) {
        guard let vm = viewmodels[weaponId] else { return }
        vm.root.isHidden = (spec.hasScope && zoomStage > 0)

        // Shade-aware dynamic weapon lighting inside B-Tunnel & under awnings
        shadeFactor = dampF(shadeFactor, shadeAt(playerPos.x, playerPos.z), 6, dt)
        vmKeyLight.intensity = sunBaseIntensity * CGFloat(0.28 - shadeFactor * 0.18)
        vmKeyLight.color = shadeFactor > 0.3 ? UIColor(hex: 0x8FB4E0) : sunBaseColor

        vmRecoilZ = dampF(vmRecoilZ, 0, 18, dt)
        vmRecoilPitch = dampF(vmRecoilPitch, 0, 16, dt)
        swayX = dampF(swayX, 0, 12, dt)
        swayY = dampF(swayY, 0, 12, dt)
        switchAnim = dampF(switchAnim, 0, 11, dt)
        if vmFlashTimer > 0 {
            vmFlashTimer -= dt
            if vmFlashTimer <= 0 { vm.muzzleFlash.opacity = 0 }
        }

        let target = zoomStage > 0 ? spec.adsPos : spec.hipPos
        let rProg = isReloading ? (1.0 - reloadTimer / max(0.1, spec.reloadTime)) : 0
        let rDip = isReloading ? sin(rProg * Float.pi) * 0.14 : 0
        let rTilt = isReloading ? sin(rProg * Float.pi) * 0.45 : 0

        vm.root.position = SCNVector3(
            dampF(vm.root.position.x, target.x + bobX * 0.62 + swayX, 16, dt),
            dampF(vm.root.position.y, target.y + bobY * 0.52 + swayY - rDip - switchAnim * 0.22 - landingDip * 0.55, 16, dt),
            dampF(vm.root.position.z, target.z + vmRecoilZ, 22, dt)
        )
        var sRY: Float = 0, sRZ: Float = 0
        if knifeSlashTimer > 0 {
            knifeSlashTimer = max(0, knifeSlashTimer - dt)
            let t = 1 - knifeSlashTimer / 0.28
            sRY = sin(t * Float.pi) * 1.15; sRZ = -sin(t * Float.pi) * 0.55
        }
        vm.root.eulerAngles = SCNVector3(
            vmRecoilPitch + rTilt * 0.35 - switchAnim * 0.45 + landingDip * 0.4,
            sRY - rTilt * 0.25 + bobX * 0.45,
            sRZ - rTilt * 0.55 + camRoll * 1.8
        )
        vm.boltNode.position.z = vmRecoilZ * 1.1
        vm.magNode.position.y = vm.magBaseY - rDip * 1.3
    }

    private func updateEnemies(_ dt: Float, canAttack: Bool) {
        let pEye = SCNVector3(playerPos.x, playerPos.y + currentEyeH, playerPos.z)
        for e in enemies {
            if !e.alive {
                e.deathTimer += dt
                let t = min(1, e.deathTimer * 2.9)
                let eased = 1 - pow(1 - t, 3)
                let kB = sin(min(1, e.deathTimer * 4.5) * Float.pi * 0.5)
                e.hips.eulerAngles = SCNVector3(-eased * (Float.pi / 2 - 0.08), eased * e.deathTwist, 0)
                e.hips.position.y = lerpF(0.94, 0.16, eased)
                e.leftLeg.eulerAngles.x = -kB * 0.35; e.rightLeg.eulerAngles.x = -kB * 0.15
                e.leftKnee.eulerAngles.x = kB * 1.15; e.rightKnee.eulerAngles.x = kB * 0.85
                e.torso.eulerAngles.x = eased * 0.22; e.head.eulerAngles.x = -eased * 0.25
                e.muzzleSprite.opacity = 0

                if (mode == .deathmatch || mode == .practice) && e.deathTimer > 2.4 {
                    e.pos = enemySpawns.randomElement() ?? SCNVector3(0, 0, -25)
                    e.hp = 100; e.alive = true; e.deathTimer = 0; e.gaitBlend = 0; e.strafeBlend = 0; e.recoilKick = 0
                    e.hips.eulerAngles = SCNVector3Zero; e.hips.position.y = 0.94
                    e.leftLeg.eulerAngles = SCNVector3Zero; e.rightLeg.eulerAngles = SCNVector3Zero
                    e.leftKnee.eulerAngles = SCNVector3Zero; e.rightKnee.eulerAngles = SCNVector3Zero
                    e.leftFoot.eulerAngles = SCNVector3Zero; e.rightFoot.eulerAngles = SCNVector3Zero
                    e.torso.eulerAngles = SCNVector3Zero; e.head.eulerAngles = SCNVector3Zero
                    e.contactShadow.isHidden = false; e.root.position = e.pos
                }
                continue
            }

            if e.hitFlashTimer > 0 {
                e.hitFlashTimer -= dt
                let em = e.hitFlashTimer > 0 ? UIColor(hex: 0x552211) : UIColor.black
                for m in e.tintMaterials { m.emission.contents = em }
            }
            if e.flashTimer > 0 {
                e.flashTimer -= dt; if e.flashTimer <= 0 { e.muzzleSprite.opacity = 0 }
            }
            e.recoilKick = dampF(e.recoilKick, 0, 14, dt)

            let eEye = SCNVector3(e.pos.x, e.pos.y + 1.55, e.pos.z)
            let dx = pEye.x - e.pos.x, dz = pEye.z - e.pos.z
            let dist = hypot(dx, dz)
            let canSee = phase == .playing && dist < 46 && hasLineOfSight(from: eEye, to: pEye)
            e.seenPlayer = canSee

            var speed: Float = 0, localFwd: Float = 0, localSide: Float = 0
            if canSee && canAttack {
                e.yaw = dampAngle(e.yaw, atan2(dx, dz), 8.5, dt)
                e.strafeTimer -= dt
                if e.strafeTimer <= 0 { e.strafeTimer = Float.random(in: 1.1...2.5); e.strafeDir *= -1 }
                let moveAmt: Float = dist > 16 ? 2.5 : 0
                let sideAmt: Float = e.strafeDir * 2.2
                e.pos.x += (sin(e.yaw) * moveAmt + cos(e.yaw) * sideAmt) * dt
                e.pos.z += (cos(e.yaw) * moveAmt - sin(e.yaw) * sideAmt) * dt
                speed = hypot(moveAmt, sideAmt)
                localFwd = speed > 0.01 ? moveAmt / speed : 0
                localSide = speed > 0.01 ? sideAmt / speed : 0

                e.fireCooldown -= dt
                if e.fireCooldown <= 0 {
                    fireEnemyShot(e, playerEye: pEye, dist: dist)
                    e.lastFireTime = elapsed; e.recoilKick = 1.0
                    let sf = 1.0 + Float(round - 1) * 0.08
                    e.fireCooldown = max(0.45, Float.random(in: 0.95...1.8) / sf)
                }
            } else {
                let wp = patrolWaypoints[e.patrolIdx % patrolWaypoints.count]
                let wx = wp.x - e.pos.x, wz = wp.z - e.pos.z
                let wDist = hypot(wx, wz)
                if wDist < 1.8 { e.patrolIdx = (e.patrolIdx + 1) % patrolWaypoints.count }
                else {
                    e.yaw = dampAngle(e.yaw, atan2(wx, wz), 5.5, dt)
                    let ps: Float = mode == .practice ? 1.9 : 2.85
                    e.pos.x += (wx / wDist) * ps * dt; e.pos.z += (wz / wDist) * ps * dt
                    speed = ps; localFwd = 1
                }
            }

            resolveHorizontal(&e.pos, radius: 0.45)
            e.pos.y = groundHeightAt(e.pos.x, e.pos.z, e.pos.y)
            e.root.position = e.pos
            e.root.eulerAngles.y = e.yaw

            // Realistic biomechanical gait cycle
            let moving: Float = speed > 0.25 ? 1 : 0
            e.gaitBlend = dampF(e.gaitBlend, moving, 7.5, dt)
            e.strafeBlend = dampF(e.strafeBlend, localSide, 6.5, dt)
            e.animPhase += dt * (speed > 0.25 ? 2.55 * speed : 1.7)
            let p = e.animPhase, g = e.gaitBlend
            let fw = clampF(abs(localFwd) + (1 - abs(e.strafeBlend)) * 0.4, 0, 1)
            let sw = abs(e.strafeBlend)
            let sinL = sin(p), sinR = sin(p + Float.pi), cosL = cos(p), cosR = cos(p + Float.pi)
            let amp = 0.56 * fw + 0.22 * sw
            e.leftLeg.eulerAngles = SCNVector3((-sinL * amp - 0.04) * g - 0.05 * (1 - g), 0, max(0, sinL * 0.22) * e.strafeBlend * g)
            e.rightLeg.eulerAngles = SCNVector3((-sinR * amp - 0.04) * g + 0.04 * (1 - g), 0, min(0, sinR * 0.22) * e.strafeBlend * g)
            let lKnee = max(0, pow(max(0, cosL), 1.35) * 0.88 + max(0, -sinL) * 0.22 + 0.08) * g
            let rKnee = max(0, pow(max(0, cosR), 1.35) * 0.88 + max(0, -sinR) * 0.22 + 0.08) * g
            e.leftKnee.eulerAngles.x = lKnee + 0.09 * (1 - g)
            e.rightKnee.eulerAngles.x = rKnee + 0.06 * (1 - g)
            e.leftFoot.eulerAngles.x = (-max(0, sinL) * 0.26 + max(0, -sinL) * 0.34 - lKnee * 0.16) * g
            e.rightFoot.eulerAngles.x = (-max(0, sinR) * 0.26 + max(0, -sinR) * 0.34 - rKnee * 0.16) * g
            e.hips.position.y = 0.94 + (canSee ? -0.05 : 0) - abs(cos(p)) * 0.036 * g + sin(elapsed * 2.1 + Float(e.id)) * 0.008 * (1 - g)
            e.hips.eulerAngles = SCNVector3(0, sinL * 0.12 * g * fw, sinL * 0.045 * g)
            let lean = (0.11 * fw + 0.06 * sw) * g + (canSee ? 0.08 : 0.02) + (e.hitFlashTimer > 0 ? -0.2 : 0) - e.recoilKick * 0.09
            e.torso.eulerAngles = SCNVector3(lean, -sinL * 0.15 * g * fw, -sinL * 0.03 * g + e.strafeBlend * 0.07 * g)
            e.head.eulerAngles = SCNVector3(-e.torso.eulerAngles.x * 0.55, -e.torso.eulerAngles.y * 0.72, -e.torso.eulerAngles.z * 0.5)
            let armBob = sin(p * 2) * 0.035 * g + sin(elapsed * 2.1 + Float(e.id)) * 0.012
            e.rightArm.eulerAngles.x = armBob - e.recoilKick * 0.14
            e.leftArm.eulerAngles.x = armBob * 0.9 - e.recoilKick * 0.12
        }
    }

    private func fireEnemyShot(_ e: EnemyState, playerEye: SCNVector3, dist: Float) {
        let mPos = e.gunMuzzle.worldPosition
        e.muzzleSprite.opacity = 0.95; e.muzzleSprite.eulerAngles.z = Float.random(in: 0...(Float.pi * 2)); e.flashTimer = 0.07
        sound.playGunshot(.ak47, distance: dist)
        let hitChance = clampF(0.42 - dist * 0.006 + Float(round - 1) * 0.04, 0.12, 0.55)
        let hit = Float.random(in: 0...1) < hitChance
        var endPt = playerEye
        if !hit { endPt = v3Add(endPt, SCNVector3(Float.random(in: -1.2...1.2), Float.random(in: -0.7...0.7), Float.random(in: -1.2...1.2))) }
        spawnTracer(from: mPos, to: endPt, color: 0xFFB347, life: 0.09)
        if hit && phase == .playing {
            let raw = Int.random(in: 9...14)
            let absorb = armor > 0 ? min(armor, Int((Double(raw) * 0.45).rounded(.up))) : 0
            armor -= absorb; hp = max(0, hp - (raw - absorb))
            damageFlash = 0.95
            let toShooter = atan2(e.pos.x - playerPos.x, e.pos.z - playerPos.z)
            damageAngle = -(toShooter - (yaw + Float.pi))
            sound.playDamage()
            if hp <= 0 {
                deaths += 1
                killFeed.insert(KillFeedEntry(id: nextKillId, killer: e.name, victim: "YOU", weapon: "AK-47", headshot: false, isPlayerKill: false, timestamp: elapsed), at: 0)
                nextKillId += 1
                if mode == .deathmatch { resetPlayerAndWeapons(refillAll: false); hp = 100; armor = 100 }
                else {
                    tScore += 1; sound.playRoundChime(win: false)
                    if tScore >= 3 || round >= maxRounds { phase = .defeat }
                    else { phase = .roundEnd; roundEndDelay = 2.6; roundResultText = "ROUND \(round) LOST" }
                }
            }
        }
    }

    private func updateEffects(_ dt: Float) {
        if muzzleLightTimer > 0 {
            muzzleLightTimer -= dt
            muzzleLight.intensity = muzzleLightTimer <= 0 ? 0 : muzzleLight.intensity * CGFloat(pow(0.05, dt * 8))
        }
        for i in stride(from: tracers.count - 1, through: 0, by: -1) {
            tracers[i].life += dt
            if tracers[i].life >= tracers[i].maxLife { tracers[i].node.removeFromParentNode(); tracers.remove(at: i) }
            else { tracers[i].node.opacity = CGFloat(1 - tracers[i].life / tracers[i].maxLife) }
        }
        for i in stride(from: particles.count - 1, through: 0, by: -1) {
            particles[i].life += dt
            if particles[i].life >= particles[i].maxLife { particles[i].node.removeFromParentNode(); particles.remove(at: i) }
            else {
                particles[i].vel.y -= 12 * dt
                particles[i].node.position = v3Add(particles[i].node.position, v3Mul(particles[i].vel, dt))
                particles[i].node.opacity = CGFloat(1 - particles[i].life / particles[i].maxLife)
            }
        }
    }

    private func resetPlayerAndWeapons(refillAll: Bool) {
        playerPos = SCNVector3(0, 0, 27); playerVel = SCNVector3Zero; yaw = 0; pitch = 0
        hp = 100; armor = 100; isCrouching = false; currentEyeH = kPlayerStandEye
        zoomStage = 0; isReloading = false; isFiring = false; recoilAccum = 0; damageFlash = 0
        if refillAll { resetAmmo() }
    }

    private func buildSnapshot() -> HudSnapshot {
        let spec = kWeapons[weaponId]!
        let spd = hypot(playerVel.x, playerVel.z)
        let sv = clampF((spd / 6.2) * 0.45 + recoilAccum * 1.4 + (isCrouching ? -0.15 : 0), 0, 1)
        return HudSnapshot(
            phase: phase, mode: mode, hp: hp, armor: armor, cash: cash, weaponId: weaponId,
            ammo: ammoByWeapon[weaponId] ?? 0, reserve: reserveByWeapon[weaponId] ?? 0,
            isReloading: isReloading, reloadProgress: isReloading ? 1 - reloadTimer / max(0.1, spec.reloadTime) : 0,
            zoomStage: zoomStage, isCrouching: isCrouching, kills: kills, deaths: deaths, headshots: headshots,
            round: round, maxRounds: maxRounds, ctScore: ctScore, tScore: tScore,
            enemiesAlive: enemies.filter({ $0.alive }).count, targetKills: targetKills,
            timerSeconds: Int(timerSeconds.rounded(.up)), spreadVisual: sv,
            hitMarkerAlpha: hitMarkerAlpha, hitMarkerHeadshot: hitMarkerHeadshot,
            damageFlash: damageFlash, damageAngle: damageAngle, headshotBanner: headshotBanner,
            roundResultText: roundResultText, playerX: playerPos.x, playerZ: playerPos.z, playerYaw: yaw,
            blips: enemies.filter({ $0.alive }).map { RadarBlip(x: $0.pos.x, z: $0.pos.z, active: $0.seenPlayer || elapsed - $0.lastFireTime < 2.2 || mode == .practice, firing: elapsed - $0.lastFireTime < 0.8) },
            killFeed: killFeed.filter { elapsed - $0.timestamp < 5.5 },
            muted: sound.muted, bestScore: bestScore, zoneLabel: zoneLabelAt(playerPos.x, playerPos.z)
        )
    }

    // MARK: - Actions

    private func triggerReload() {
        guard phase == .playing, !isReloading, let spec = kWeapons[weaponId], !spec.isMelee else { return }
        if (ammoByWeapon[weaponId] ?? 0) >= spec.magSize || (reserveByWeapon[weaponId] ?? 0) <= 0 { return }
        isReloading = true; reloadTimer = spec.reloadTime; zoomStage = 0; sound.playReload()
    }

    private func selectWeapon(_ wid: WeaponId) {
        guard wid != weaponId else { return }
        weaponId = wid; isReloading = false; zoomStage = 0; switchAnim = 1.0
        for id in WeaponId.allCases { viewmodels[id]?.root.isHidden = (id != wid) }
        sound.playClick(freq: 1400, vol: 0.14)
    }

    private func startGame(_ m: GameMode) {
        stateLock.lock()
        mode = m; phase = .playing; kills = 0; deaths = 0; headshots = 0; round = 1
        ctScore = 0; tScore = 0; cash = 3200; killFeed.removeAll()
        resetPlayerAndWeapons(refillAll: true); clearEnemies(); spawnInitialEnemies(count: 5)
        timerSeconds = m == .deathmatch ? 180 : m == .rounds ? 115 : 999
        stateLock.unlock()
        updateOverlayVisibility()
    }

    // MARK: - UI & Customizable HUD

    private func makeHudButton(title: String, bg: Int, size: CGFloat = 56, action: Selector, holdFire: Bool = false) -> UIButton {
        let b = UIButton(type: .system)
        b.frame = CGRect(x: 0, y: 0, width: size, height: size)
        b.setTitle(title, for: .normal)
        b.setTitleColor(.white, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: size > 64 ? 14 : 11, weight: .black)
        b.backgroundColor = UIColor(hex: bg, alpha: 0.72)
        b.layer.cornerRadius = size * 0.5
        b.layer.borderWidth = 1.6
        b.layer.borderColor = UIColor(white: 1, alpha: 0.35).cgColor
        if holdFire {
            b.addTarget(self, action: #selector(onFireDown), for: .touchDown)
            b.addTarget(self, action: #selector(onFireUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        } else {
            b.addTarget(self, action: action, for: .touchUpInside)
        }
        return b
    }

    private func buildUI() {
        // Damage vignette & arc
        damageFlashView.frame = view.bounds; damageFlashView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        damageFlashView.backgroundColor = UIColor(hex: 0xEF4444, alpha: 0); damageFlashView.isUserInteractionEnabled = false
        view.addSubview(damageFlashView)
        damageArc.frame = view.bounds; damageArc.autoresizingMask = [.flexibleWidth, .flexibleHeight]; view.addSubview(damageArc)

        // AWP Scope overlay
        scopeOverlay.frame = view.bounds; scopeOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        scopeOverlay.backgroundColor = UIColor(white: 0, alpha: 0.85); scopeOverlay.isHidden = true; scopeOverlay.isUserInteractionEnabled = false
        let hLine = UIView(); hLine.backgroundColor = .black; hLine.frame = CGRect(x: 0, y: view.bounds.midY - 1, width: view.bounds.width, height: 2); hLine.autoresizingMask = [.flexibleWidth, .flexibleTopMargin, .flexibleBottomMargin]; scopeOverlay.addSubview(hLine)
        let vLine = UIView(); vLine.backgroundColor = .black; vLine.frame = CGRect(x: view.bounds.midX - 1, y: 0, width: 2, height: view.bounds.height); vLine.autoresizingMask = [.flexibleHeight, .flexibleLeftMargin, .flexibleRightMargin]; scopeOverlay.addSubview(vLine)
        let lens = UIView(); lens.backgroundColor = .clear; lens.layer.borderWidth = 3; lens.layer.borderColor = UIColor.black.cgColor
        let lSz = min(view.bounds.width, view.bounds.height) * 0.86; lens.frame = CGRect(x: (view.bounds.width - lSz)/2, y: (view.bounds.height - lSz)/2, width: lSz, height: lSz); lens.layer.cornerRadius = lSz/2
        scopeOverlay.addSubview(lens); view.addSubview(scopeOverlay)

        // Crosshair
        crosshairView.frame = CGRect(x: 0, y: 0, width: 60, height: 60); crosshairView.isUserInteractionEnabled = false
        for _ in 0..<4 { let v = UIView(); crossBars.append(v); crosshairView.addSubview(v) }
        crosshairView.addSubview(crossDot); view.addSubview(crosshairView)

        hitMarkerView.frame = CGRect(x: 0, y: 0, width: 28, height: 28); hitMarkerView.alpha = 0; hitMarkerView.isUserInteractionEnabled = false
        for ang: CGFloat in [.pi/4, -.pi/4] {
            let line = UIView(frame: CGRect(x: 13, y: 2, width: 2.5, height: 24)); line.backgroundColor = .white; line.transform = CGAffineTransform(rotationAngle: ang)
            hitMarkerView.addSubview(line)
        }
        view.addSubview(hitMarkerView)

        // HUD container
        hudContainer.frame = view.bounds; hudContainer.autoresizingMask = [.flexibleWidth, .flexibleHeight]; hudContainer.isMultipleTouchEnabled = true
        view.addSubview(hudContainer)

        // Joystick
        stickBase.frame = CGRect(x: 0, y: 0, width: 112, height: 112)
        stickBase.backgroundColor = UIColor(hex: 0x0B1218, alpha: 0.42); stickBase.layer.cornerRadius = 56
        stickBase.layer.borderWidth = 1.5; stickBase.layer.borderColor = UIColor(hex: 0x5EEAD4, alpha: 0.35).cgColor
        stickKnob.frame = CGRect(x: 34, y: 34, width: 44, height: 44)
        stickKnob.backgroundColor = UIColor(hex: 0x5EEAD4, alpha: 0.65); stickKnob.layer.cornerRadius = 22
        stickBase.addSubview(stickKnob); registerHud(.joystick, stickBase)

        let fb = makeHudButton(title: "FIRE", bg: 0xC83E2B, size: 78, action: #selector(onFireDown), holdFire: true)
        fireBtn.removeFromSuperview(); registerHud(.fire, fb)
        let sb = makeHudButton(title: "AIM", bg: 0x1E3A5F, size: 60, action: #selector(onScope)); registerHud(.scope, sb)
        let rb = makeHudButton(title: "R", bg: 0x18222C, size: 48, action: #selector(onReload)); registerHud(.reload, rb)
        let jb = makeHudButton(title: "JMP", bg: 0x18222C, size: 48, action: #selector(onJump)); registerHud(.jump, jb)
        let cb = makeHudButton(title: "CR", bg: 0x18222C, size: 48, action: #selector(onCrouch)); registerHud(.crouch, cb)

        radarView.frame = CGRect(x: 0, y: 0, width: 108, height: 108); radarView.walls = colliders; registerHud(.radar, radarView)

        // Scoreboard
        let scoreBox = UIView(frame: CGRect(x: 0, y: 0, width: 220, height: 46))
        scoreBox.backgroundColor = UIColor(hex: 0x0B1218, alpha: 0.78); scoreBox.layer.cornerRadius = 10
        scoreLabel.frame = CGRect(x: 6, y: 2, width: 208, height: 22); scoreLabel.textAlignment = .center; scoreLabel.font = .systemFont(ofSize: 13, weight: .black); scoreLabel.textColor = .white
        timerLabel.frame = CGRect(x: 6, y: 23, width: 104, height: 18); timerLabel.textAlignment = .center; timerLabel.font = .monospacedDigitSystemFont(ofSize: 11, weight: .bold); timerLabel.textColor = UIColor(hex: 0xFACC15)
        zoneLabel.frame = CGRect(x: 110, y: 23, width: 104, height: 18); zoneLabel.textAlignment = .center; zoneLabel.font = .systemFont(ofSize: 10, weight: .bold); zoneLabel.textColor = UIColor(hex: 0x5EEAD4)
        scoreBox.addSubview(scoreLabel); scoreBox.addSubview(timerLabel); scoreBox.addSubview(zoneLabel); registerHud(.scoreboard, scoreBox)

        // Vitals
        let vBox = UIView(frame: CGRect(x: 0, y: 0, width: 196, height: 44))
        vBox.backgroundColor = UIColor(hex: 0x0B1218, alpha: 0.78); vBox.layer.cornerRadius = 10
        hpLabel.frame = CGRect(x: 10, y: 4, width: 88, height: 22); hpLabel.font = .monospacedDigitSystemFont(ofSize: 16, weight: .black); hpLabel.textColor = UIColor(hex: 0x4ADE80)
        armorLabel.frame = CGRect(x: 102, y: 4, width: 84, height: 22); armorLabel.font = .monospacedDigitSystemFont(ofSize: 16, weight: .black); armorLabel.textColor = UIColor(hex: 0x60A5FA)
        cashLabel.frame = CGRect(x: 10, y: 24, width: 176, height: 16); cashLabel.font = .monospacedDigitSystemFont(ofSize: 11, weight: .bold); cashLabel.textColor = UIColor(hex: 0xFACC15)
        vBox.addSubview(hpLabel); vBox.addSubview(armorLabel); vBox.addSubview(cashLabel); registerHud(.vitals, vBox)

        // Weapons bar + Ammo
        let wBox = UIView(frame: CGRect(x: 0, y: 0, width: 320, height: 52))
        wBox.backgroundColor = UIColor(hex: 0x0B1218, alpha: 0.78); wBox.layer.cornerRadius = 10
        weaponsStack.frame = CGRect(x: 6, y: 6, width: 220, height: 40); weaponsStack.axis = .horizontal; weaponsStack.spacing = 4; weaponsStack.distribution = .fillEqually
        for (idx, wid) in WeaponId.allCases.enumerated() {
            let b = UIButton(type: .system); b.tag = idx; b.setTitle(kWeapons[wid]?.shortName, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 9, weight: .black); b.setTitleColor(.white, for: .normal)
            b.layer.cornerRadius = 6; b.backgroundColor = UIColor(hex: 0x1E293B)
            b.addTarget(self, action: #selector(onWeaponTap(_:)), for: .touchUpInside)
            weaponsStack.addArrangedSubview(b); weaponButtons[wid] = b
        }
        ammoLabel.frame = CGRect(x: 230, y: 6, width: 84, height: 28); ammoLabel.textAlignment = .right; ammoLabel.font = .monospacedDigitSystemFont(ofSize: 14, weight: .black); ammoLabel.textColor = .white
        reloadBar.frame = CGRect(x: 230, y: 38, width: 84, height: 6); reloadBar.progressTintColor = UIColor(hex: 0x5EEAD4); reloadBar.isHidden = true
        wBox.addSubview(weaponsStack); wBox.addSubview(ammoLabel); wBox.addSubview(reloadBar); registerHud(.weapons, wBox)

        // Kill feed & headshot banner
        killFeedLabel.numberOfLines = 5; killFeedLabel.textAlignment = .right; killFeedLabel.font = .systemFont(ofSize: 11, weight: .bold); killFeedLabel.textColor = .white
        view.addSubview(killFeedLabel)
        headshotLabel.text = "HEADSHOT"; headshotLabel.textAlignment = .center; headshotLabel.font = .systemFont(ofSize: 24, weight: .black); headshotLabel.textColor = UIColor(hex: 0xFACC15); headshotLabel.alpha = 0
        view.addSubview(headshotLabel)

        // Top-right quick utility bar
        topRightBar.axis = .horizontal; topRightBar.spacing = 6
        let utilItems: [(String, Selector)] = [("HUD", #selector(onToggleHudEdit)), ("GFX", #selector(onOpenSettings)), ("MUTE", #selector(onToggleMute)), ("MENU", #selector(onReturnMenu))]
        for (t, sel) in utilItems {
            let b = UIButton(type: .system); b.setTitle(t, for: .normal); b.titleLabel?.font = .systemFont(ofSize: 10, weight: .black)
            b.setTitleColor(.white, for: .normal); b.backgroundColor = UIColor(hex: 0x0B1218, alpha: 0.78); b.layer.cornerRadius = 8
            b.contentEdgeInsets = UIEdgeInsets(top: 6, left: 10, bottom: 6, right: 10)
            b.addTarget(self, action: sel, for: .touchUpInside); topRightBar.addArrangedSubview(b)
        }
        view.addSubview(topRightBar)

        buildMenuOverlay()
        buildEndOverlay()
        buildSettingsOverlay()
        buildHudEditorBar()
    }

    private func registerHud(_ id: HudElementId, _ v: UIView) {
        v.tag = HudElementId.allCases.firstIndex(of: id) ?? 0
        hudViews[id] = v
        hudContainer.addSubview(v)
    }

    private func buildMenuOverlay() {
        menuOverlay.frame = view.bounds; menuOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        menuOverlay.backgroundColor = UIColor(white: 0, alpha: 0.35)
        let stack = UIStackView(); stack.axis = .vertical; stack.alignment = .center; stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        let title = UILabel(); title.text = "SANDSTRIKE"; title.font = .systemFont(ofSize: 44, weight: .black); title.textColor = UIColor(hex: 0xF5D08A)
        let sub = UILabel(); sub.text = "NATIVE iOS • DUST II TACTICAL FPS"; sub.font = .systemFont(ofSize: 12, weight: .bold); sub.textColor = .white
        let row = UIStackView(); row.axis = .horizontal; row.spacing = 12
        for (label, sel, hex) in [("ROUNDS", #selector(onStartRounds), 0xD97706), ("DEATHMATCH", #selector(onStartDM), 0x0D9488), ("PRACTICE", #selector(onStartPractice), 0x334155)] {
            let b = UIButton(type: .system); b.setTitle(label, for: .normal); b.setTitleColor(.white, for: .normal)
            b.titleLabel?.font = .systemFont(ofSize: 14, weight: .black); b.backgroundColor = UIColor(hex: hex)
            b.layer.cornerRadius = 10; b.contentEdgeInsets = UIEdgeInsets(top: 12, left: 22, bottom: 12, right: 22)
            b.addTarget(self, action: sel, for: .touchUpInside); row.addArrangedSubview(b)
        }
        stack.addArrangedSubview(title); stack.addArrangedSubview(sub); stack.addArrangedSubview(row)
        menuOverlay.addSubview(stack)
        NSLayoutConstraint.activate([stack.centerXAnchor.constraint(equalTo: menuOverlay.centerXAnchor), stack.centerYAnchor.constraint(equalTo: menuOverlay.centerYAnchor)])
        view.addSubview(menuOverlay)
    }

    private func buildEndOverlay() {
        endOverlay.frame = view.bounds; endOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        endOverlay.backgroundColor = UIColor(white: 0, alpha: 0.55); endOverlay.isHidden = true
        let stack = UIStackView(); stack.axis = .vertical; stack.alignment = .center; stack.spacing = 12; stack.translatesAutoresizingMaskIntoConstraints = false
        endTitle.font = .systemFont(ofSize: 38, weight: .black); endTitle.textColor = .white
        endStats.font = .systemFont(ofSize: 14, weight: .bold); endStats.textColor = UIColor(hex: 0xFACC15)
        let btn = UIButton(type: .system); btn.setTitle("PLAY AGAIN", for: .normal); btn.setTitleColor(.white, for: .normal)
        btn.titleLabel?.font = .systemFont(ofSize: 14, weight: .black); btn.backgroundColor = UIColor(hex: 0x0D9488); btn.layer.cornerRadius = 10
        btn.contentEdgeInsets = UIEdgeInsets(top: 10, left: 24, bottom: 10, right: 24); btn.addTarget(self, action: #selector(onReturnMenu), for: .touchUpInside)
        stack.addArrangedSubview(endTitle); stack.addArrangedSubview(endStats); stack.addArrangedSubview(btn)
        endOverlay.addSubview(stack)
        NSLayoutConstraint.activate([stack.centerXAnchor.constraint(equalTo: endOverlay.centerXAnchor), stack.centerYAnchor.constraint(equalTo: endOverlay.centerYAnchor)])
        view.addSubview(endOverlay)
    }

    private func buildSettingsOverlay() {
        settingsOverlay.frame = view.bounds; settingsOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        settingsOverlay.backgroundColor = UIColor(white: 0, alpha: 0.25); settingsOverlay.isHidden = true
        let card = UIView(); card.backgroundColor = UIColor(hex: 0x0F172A, alpha: 0.92); card.layer.cornerRadius = 14
        card.translatesAutoresizingMaskIntoConstraints = false
        let stack = UIStackView(); stack.axis = .vertical; stack.spacing = 10; stack.translatesAutoresizingMaskIntoConstraints = false

        func row(_ title: String, buttons: [(String, Selector, Int)]) -> UIStackView {
            let r = UIStackView(); r.axis = .horizontal; r.spacing = 6; r.alignment = .center
            let lbl = UILabel(); lbl.text = title; lbl.font = .systemFont(ofSize: 11, weight: .black); lbl.textColor = UIColor(hex: 0x94A3B8); lbl.widthAnchor.constraint(equalToConstant: 82).isActive = true
            r.addArrangedSubview(lbl)
            for (t, s, tag) in buttons {
                let b = UIButton(type: .system); b.setTitle(t, for: .normal); b.tag = tag; b.setTitleColor(.white, for: .normal)
                b.titleLabel?.font = .systemFont(ofSize: 10, weight: .black); b.backgroundColor = UIColor(hex: 0x1E293B); b.layer.cornerRadius = 6
                b.contentEdgeInsets = UIEdgeInsets(top: 6, left: 10, bottom: 6, right: 10); b.addTarget(self, action: s, for: .touchUpInside)
                r.addArrangedSubview(b)
            }
            return r
        }

        stack.addArrangedSubview(row("PRESET", buttons: [("LOW", #selector(onPresetTap(_:)), 0), ("MED", #selector(onPresetTap(_:)), 1), ("HIGH", #selector(onPresetTap(_:)), 2), ("ULTRA", #selector(onPresetTap(_:)), 3)]))
        stack.addArrangedSubview(row("SHADOWS", buttons: [("OFF", #selector(onShadowTap(_:)), 0), ("LOW", #selector(onShadowTap(_:)), 1), ("HIGH", #selector(onShadowTap(_:)), 2), ("ULTRA", #selector(onShadowTap(_:)), 3)]))
        stack.addArrangedSubview(row("SUN LIGHT", buttons: [("NOON", #selector(onTodTap(_:)), 0), ("AFTERNOON", #selector(onTodTap(_:)), 1), ("GOLDEN", #selector(onTodTap(_:)), 2)]))

        let sensRow = UIStackView(); sensRow.axis = .horizontal; sensRow.spacing = 8
        let sLbl = UILabel(); sLbl.text = "SENS"; sLbl.font = .systemFont(ofSize: 11, weight: .black); sLbl.textColor = UIColor(hex: 0x94A3B8); sLbl.widthAnchor.constraint(equalToConstant: 82).isActive = true
        let sSlider = UISlider(); sSlider.minimumValue = 0.4; sSlider.maximumValue = 2.4; sSlider.value = hudConfig.sensitivity; sSlider.addTarget(self, action: #selector(onSensChanged(_:)), for: .valueChanged)
        sensRow.addArrangedSubview(sLbl); sensRow.addArrangedSubview(sSlider); stack.addArrangedSubview(sensRow)

        let autoRow = UIStackView(); autoRow.axis = .horizontal; autoRow.spacing = 8
        let aLbl = UILabel(); aLbl.text = "AUTO-FIRE"; aLbl.font = .systemFont(ofSize: 11, weight: .black); aLbl.textColor = UIColor(hex: 0x94A3B8); aLbl.widthAnchor.constraint(equalToConstant: 82).isActive = true
        let aSw = UISwitch(); aSw.isOn = hudConfig.autoFire; aSw.addTarget(self, action: #selector(onAutoFireToggle(_:)), for: .valueChanged)
        autoRow.addArrangedSubview(aLbl); autoRow.addArrangedSubview(aSw); stack.addArrangedSubview(autoRow)

        let close = UIButton(type: .system); close.setTitle("DONE & SAVE", for: .normal); close.setTitleColor(.white, for: .normal)
        close.titleLabel?.font = .systemFont(ofSize: 12, weight: .black); close.backgroundColor = UIColor(hex: 0x0D9488); close.layer.cornerRadius = 8
        close.contentEdgeInsets = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16); close.addTarget(self, action: #selector(onCloseSettings), for: .touchUpInside)
        stack.addArrangedSubview(close)

        card.addSubview(stack); settingsOverlay.addSubview(card)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: settingsOverlay.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: settingsOverlay.centerYAnchor),
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 18),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -18),
        ])
        view.addSubview(settingsOverlay)
    }

    private func buildHudEditorBar() {
        hudEditorBar.backgroundColor = UIColor(hex: 0x0F172A, alpha: 0.92); hudEditorBar.layer.cornerRadius = 12; hudEditorBar.isHidden = true
        let stack = UIStackView(); stack.axis = .horizontal; stack.spacing = 8; stack.alignment = .center; stack.translatesAutoresizingMaskIntoConstraints = false
        let lbl = UILabel(); lbl.text = "DRAG BUTTONS"; lbl.font = .systemFont(ofSize: 11, weight: .black); lbl.textColor = UIColor(hex: 0x5EEAD4)
        let resetB = UIButton(type: .system); resetB.setTitle("RESET", for: .normal); resetB.setTitleColor(.white, for: .normal); resetB.titleLabel?.font = .systemFont(ofSize: 11, weight: .black)
        resetB.addTarget(self, action: #selector(onResetHud), for: .touchUpInside)
        let doneB = UIButton(type: .system); doneB.setTitle("SAVE HUD", for: .normal); doneB.setTitleColor(.white, for: .normal); doneB.backgroundColor = UIColor(hex: 0x0D9488); doneB.layer.cornerRadius = 6
        doneB.titleLabel?.font = .systemFont(ofSize: 11, weight: .black); doneB.contentEdgeInsets = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
        doneB.addTarget(self, action: #selector(onToggleHudEdit), for: .touchUpInside)
        stack.addArrangedSubview(lbl); stack.addArrangedSubview(resetB); stack.addArrangedSubview(doneB)
        hudEditorBar.addSubview(stack); hudEditorBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hudEditorBar)
        NSLayoutConstraint.activate([
            hudEditorBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 10),
            hudEditorBar.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.topAnchor.constraint(equalTo: hudEditorBar.topAnchor, constant: 6),
            stack.bottomAnchor.constraint(equalTo: hudEditorBar.bottomAnchor, constant: -6),
            stack.leadingAnchor.constraint(equalTo: hudEditorBar.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: hudEditorBar.trailingAnchor, constant: -14),
        ])
    }

    private func applyHudLayout() {
        let w = view.bounds.width, h = view.bounds.height
        guard w > 10 && h > 10 else { return }
        for id in HudElementId.allCases {
            guard let v = hudViews[id], let lay = hudConfig.layout[id.rawValue] else { continue }
            v.center = CGPoint(x: w * lay.x / 100, y: h * lay.y / 100)
            v.transform = CGAffineTransform(scaleX: lay.scale, y: lay.scale)
            v.alpha = lay.opacity
            v.isHidden = !lay.visible
            v.layer.borderWidth = hudEditing ? 1.5 : 0
            if hudEditing { v.layer.borderColor = UIColor(hex: 0xFACC15).cgColor }
        }
        crosshairView.center = CGPoint(x: w * 0.5, y: h * 0.5)
        hitMarkerView.center = crosshairView.center
        topRightBar.sizeToFit()
        topRightBar.frame = CGRect(x: w - view.safeAreaInsets.right - 230, y: view.safeAreaInsets.top + 8, width: 222, height: 32)
        killFeedLabel.frame = CGRect(x: w - view.safeAreaInsets.right - 230, y: view.safeAreaInsets.top + 48, width: 220, height: 96)
        headshotLabel.frame = CGRect(x: w * 0.5 - 120, y: h * 0.24, width: 240, height: 34)
    }

    private func updateOverlayVisibility() {
        menuOverlay.isHidden = (phase != .menu)
        hudContainer.isHidden = (phase == .menu || phase == .victory || phase == .defeat)
        crosshairView.isHidden = hudContainer.isHidden
        endOverlay.isHidden = (phase != .victory && phase != .defeat)
        if phase == .victory || phase == .defeat {
            endTitle.text = phase == .victory ? "VICTORY" : "DEFEAT"
            endStats.text = "KILLS \(kills)  •  HS \(headshots)  •  BEST \(bestScore)"
        }
    }

    private func renderHUD(_ s: HudSnapshot) {
        updateOverlayVisibility()
        scoreLabel.text = s.mode == .deathmatch ? "KILLS \(s.kills)/\(s.targetKills)" : "R\(s.round)  CT \(s.ctScore) : \(s.tScore) T"
        let mm = s.timerSeconds / 60, ss = s.timerSeconds % 60
        timerLabel.text = String(format: "%d:%02d", mm, ss)
        zoneLabel.text = s.zoneLabel
        hpLabel.text = "HP \(s.hp)"
        armorLabel.text = "AR \(s.armor)"
        cashLabel.text = "$\(s.cash)   ALIVE \(s.enemiesAlive)"
        let spec = kWeapons[s.weaponId]!
        ammoLabel.text = spec.isMelee ? "MELEE" : "\(s.ammo) / \(s.reserve)"
        reloadBar.isHidden = !s.isReloading
        reloadBar.progress = s.reloadProgress
        for (wid, b) in weaponButtons { b.backgroundColor = wid == s.weaponId ? UIColor(hex: 0xD97706) : UIColor(hex: 0x1E293B) }

        radarView.playerX = s.playerX; radarView.playerZ = s.playerZ; radarView.playerYaw = s.playerYaw; radarView.blips = s.blips
        radarView.setNeedsDisplay()

        // Crosshair dynamic gap
        let ch = hudConfig.crosshair
        let gap = ch.gap + (ch.dynamic ? CGFloat(s.spreadVisual) * 14 : 0)
        let col = UIColor(hex: ch.colorHex)
        let c: CGFloat = 30
        crossBars[0].frame = CGRect(x: c - ch.thickness/2, y: c - gap - ch.size, width: ch.thickness, height: ch.size)
        crossBars[1].frame = CGRect(x: c - ch.thickness/2, y: c + gap, width: ch.thickness, height: ch.size)
        crossBars[2].frame = CGRect(x: c - gap - ch.size, y: c - ch.thickness/2, width: ch.size, height: ch.thickness)
        crossBars[3].frame = CGRect(x: c + gap, y: c - ch.thickness/2, width: ch.size, height: ch.thickness)
        for v in crossBars { v.backgroundColor = col }
        crossDot.isHidden = !ch.dot; crossDot.backgroundColor = col; crossDot.frame = CGRect(x: c - 1.5, y: c - 1.5, width: 3, height: 3)

        scopeOverlay.isHidden = !(spec.hasScope && s.zoomStage > 0)
        hitMarkerView.alpha = CGFloat(s.hitMarkerAlpha)
        for sub in hitMarkerView.subviews { sub.backgroundColor = s.hitMarkerHeadshot ? UIColor(hex: 0xFACC15) : .white }
        damageFlashView.backgroundColor = UIColor(hex: 0xEF4444, alpha: CGFloat(s.damageFlash * 0.25))
        damageArc.intensity = CGFloat(s.damageFlash); damageArc.angle = CGFloat(s.damageAngle); damageArc.setNeedsDisplay()
        headshotLabel.alpha = CGFloat(min(1, s.headshotBanner))
        killFeedLabel.text = s.killFeed.map { "\($0.killer) [\($0.weapon)\($0.headshot ? " HS" : "")] \($0.victim)" }.joined(separator: "\n")
    }

    // MARK: - Multi-Touch Look + Joystick + HUD Editor Drag

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            let p = t.location(in: view)
            if hudEditing {
                for id in HudElementId.allCases {
                    if let v = hudViews[id], v.frame.contains(p) {
                        selectedEditId = id; editDragStartCenter = v.center; editDragStartTouch = p; lookTouch = t; return
                    }
                }
                continue
            }
            if phase != .playing { continue }
            if stickBase.frame.insetBy(dx: -24, dy: -24).contains(p) && stickTouch == nil {
                stickTouch = t; stickOrigin = stickBase.center
            } else if lookTouch == nil {
                lookTouch = t
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            let p = t.location(in: view)
            if hudEditing && t == lookTouch, let v = hudViews[selectedEditId] {
                let nc = CGPoint(x: max(24, min(view.bounds.width - 24, editDragStartCenter.x + (p.x - editDragStartTouch.x))),
                                 y: max(24, min(view.bounds.height - 24, editDragStartCenter.y + (p.y - editDragStartTouch.y))))
                v.center = nc
                hudConfig.layout[selectedEditId.rawValue]?.x = nc.x / view.bounds.width * 100
                hudConfig.layout[selectedEditId.rawValue]?.y = nc.y / view.bounds.height * 100
                continue
            }
            if t == stickTouch {
                let maxR: CGFloat = 42
                let dx = p.x - stickOrigin.x, dy = p.y - stickOrigin.y
                let dist = hypot(dx, dy)
                let scale = dist > maxR ? maxR / dist : 1
                let nx = dx * scale, ny = dy * scale
                stickKnob.center = CGPoint(x: stickBase.bounds.midX + nx, y: stickBase.bounds.midY + ny)
                stateLock.lock(); moveInput = CGPoint(x: nx / maxR, y: -ny / maxR); stateLock.unlock()
            } else if t == lookTouch {
                let prev = t.previousLocation(in: view)
                let dx = Float(p.x - prev.x), dy = Float(p.y - prev.y)
                stateLock.lock()
                let zSens: Float = zoomStage == 2 ? 0.25 : (zoomStage == 1 ? 0.52 : 1.0)
                let s = 0.0046 * zSens * hudConfig.sensitivity
                yaw -= dx * s
                pitch = clampF(pitch - dy * s, -1.35, 1.35)
                swayX = clampF(swayX - dx * 0.0007, -0.025, 0.025)
                swayY = clampF(swayY + dy * 0.0007, -0.02, 0.02)
                stateLock.unlock()
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            if t == stickTouch {
                stickTouch = nil; stickKnob.center = CGPoint(x: stickBase.bounds.midX, y: stickBase.bounds.midY)
                stateLock.lock(); moveInput = .zero; stateLock.unlock()
            }
            if t == lookTouch { lookTouch = nil }
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { touchesEnded(touches, with: event) }

    // MARK: - UI Selectors

    @objc private func onStartRounds() { startGame(.rounds) }
    @objc private func onStartDM() { startGame(.deathmatch) }
    @objc private func onStartPractice() { startGame(.practice) }
    @objc private func onReturnMenu() { stateLock.lock(); phase = .menu; isFiring = false; zoomStage = 0; stateLock.unlock(); settingsOverlay.isHidden = true; hudEditing = false; hudEditorBar.isHidden = true; updateOverlayVisibility() }
    @objc private func onFireDown() { stateLock.lock(); isFiring = true; tryFire(); stateLock.unlock() }
    @objc private func onFireUp() { stateLock.lock(); isFiring = false; stateLock.unlock() }
    @objc private func onScope() {
        stateLock.lock()
        if let s = kWeapons[weaponId], !s.isMelee {
            zoomStage = s.hasScope ? ((zoomStage + 1) % 3) : (zoomStage == 0 ? 1 : 0)
            sound.playClick(freq: 1500, vol: 0.16)
        }
        stateLock.unlock()
    }
    @objc private func onReload() { stateLock.lock(); triggerReload(); stateLock.unlock() }
    @objc private func onJump() { stateLock.lock(); if grounded { playerVel.y = 7.4; grounded = false; isCrouching = false }; stateLock.unlock() }
    @objc private func onCrouch() { stateLock.lock(); isCrouching.toggle(); stateLock.unlock() }
    @objc private func onWeaponTap(_ sender: UIButton) { stateLock.lock(); selectWeapon(WeaponId.allCases[sender.tag]); stateLock.unlock() }
    @objc private func onToggleMute() { sound.muted.toggle() }
    @objc private func onOpenSettings() { settingsOverlay.isHidden = false }
    @objc private func onCloseSettings() { settingsOverlay.isHidden = true; hudConfig.save() }
    @objc private func onToggleHudEdit() {
        hudEditing.toggle(); hudEditorBar.isHidden = !hudEditing
        if !hudEditing { hudConfig.save() }
        applyHudLayout()
    }
    @objc private func onResetHud() { hudConfig = .makeDefault(); hudConfig.save(); applyHudLayout() }
    @objc private func onPresetTap(_ b: UIButton) {
        let p: [GraphicsPreset] = [.low, .medium, .high, .ultra]
        stateLock.lock(); applyGraphicsConfig(.forPreset(p[b.tag])); stateLock.unlock(); hudConfig.save()
    }
    @objc private func onShadowTap(_ b: UIButton) {
        let s: [ShadowQuality] = [.off, .low, .high, .ultra]
        stateLock.lock(); var g = hudConfig.graphics; g.shadows = s[b.tag]; g.preset = .custom; applyGraphicsConfig(g); stateLock.unlock(); hudConfig.save()
    }
    @objc private func onTodTap(_ b: UIButton) {
        let t: [TimeOfDay] = [.midday, .afternoon, .golden]
        stateLock.lock(); var g = hudConfig.graphics; g.timeOfDay = t[b.tag]; g.preset = .custom; applyGraphicsConfig(g); stateLock.unlock(); hudConfig.save()
    }
    @objc private func onSensChanged(_ s: UISlider) { hudConfig.sensitivity = s.value; hudConfig.save() }
    @objc private func onAutoFireToggle(_ s: UISwitch) { hudConfig.autoFire = s.isOn; hudConfig.save() }
}

// Panel 2: Crosshair & Aim
        let cRow = UIStackView(); cRow.spacing = 6; cRow.alignment = .center
        for hex in kCrosshairColors {
            let b = UIButton(type: .system); b.tag = hex; b.backgroundColor = UIColor(hex: hex); b.layer.cornerRadius = 11; b.layer.borderWidth = 2
            b.widthAnchor.constraint(equalToConstant: 22).isActive = true; b.heightAnchor.constraint(equalToConstant: 22).isActive = true
            b.addTarget(self, action: #selector(onChColor(_:)), for: .touchUpInside); cRow.addArrangedSubview(b); edColorBtns[hex] = b
        }
        edDotBtn.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); edDotBtn.layer.cornerRadius = 5; edDotBtn.contentEdgeInsets = UIEdgeInsets(top: 4, left: 8, bottom: 4, right: 8); edDotBtn.addTarget(self, action: #selector(onChDot), for: .touchUpInside)
        edAutoBtn.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); edAutoBtn.layer.cornerRadius = 5; edAutoBtn.contentEdgeInsets = UIEdgeInsets(top: 4, left: 8, bottom: 4, right: 8); edAutoBtn.addTarget(self, action: #selector(onAutoFireToggle), for: .touchUpInside)
        cRow.addArrangedSubview(UIView()); cRow.addArrangedSubview(edDotBtn); cRow.addArrangedSubview(edAutoBtn)
        let chSliders = UIStackView(arrangedSubviews: [
            makeSliderRow(edChSizeLbl, 4, 18, Float(hudConfig.crosshair.size), #selector(onChSize(_:))),
            makeSliderRow(edChGapLbl, 1, 14, Float(hudConfig.crosshair.gap), #selector(onChGap(_:))),
            makeSliderRow(edChThickLbl, 1, 4, Float(hudConfig.crosshair.thickness), #selector(onChThick(_:))),
            makeSliderRow(edSensLbl, 0.4, 2.4, hudConfig.sensitivity, #selector(onSensChanged(_:))),
        ]); chSliders.spacing = 10; chSliders.distribution = .fillEqually
        let cMain = UIStackView(arrangedSubviews: [cRow, chSliders]); cMain.axis = .vertical; cMain.spacing = 8; cMain.translatesAutoresizingMaskIntoConstraints = false
        editorPanelCrosshair.addSubview(cMain)

        // Panel 3: Graphics
        let pRow = UIStackView(); pRow.spacing = 5; pRow.alignment = .center
        for (i, pr) in [GraphicsPreset.low, .medium, .high, .ultra].enumerated() {
            let b = pill(pr.rawValue.uppercased(), i, #selector(onPresetTap(_:)))
            pRow.addArrangedSubview(b); edPresetBtns[pr] = b
        }
        pRow.addArrangedSubview(UIView())
        edFxBtn.titleLabel?.font = .systemFont(ofSize: 10, weight: .bold); edFxBtn.layer.cornerRadius = 5
        edFxBtn.contentEdgeInsets = UIEdgeInsets(top: 5, left: 8, bottom: 5, right: 8); edFxBtn.addTarget(self, action: #selector(onFxToggle), for: .touchUpInside)
        pRow.addArrangedSubview(edFxBtn)

        let shRow = UIStackView(); shRow.spacing = 4; shRow.alignment = .center
        let shLbl = UILabel(); shLbl.text = "Shadows"; shLbl.font = .systemFont(ofSize: 10, weight: .bold); shLbl.textColor = UIColor(hex: 0xA8A29E); shRow.addArrangedSubview(shLbl)
        for (i, sq) in ShadowQuality.allCases.enumerated() {
            let b = pill(sq.label, i, #selector(onShadowTap(_:)))
            shRow.addArrangedSubview(b); edShadowBtns[sq] = b
        }
        shRow.addArrangedSubview(UIView())
        let tdLbl = UILabel(); tdLbl.text = "Sun"; tdLbl.font = .systemFont(ofSize: 10, weight: .bold); tdLbl.textColor = UIColor(hex: 0xA8A29E); shRow.addArrangedSubview(tdLbl)
        for (i, td) in TimeOfDay.allCases.enumerated() {
            let b = pill(td.label, i, #selector(onTodTap(_:)))
            shRow.addArrangedSubview(b); edTodBtns[td] = b
        }

        let gSl = UIStackView(arrangedSubviews: [
            makeSliderRow(edResLbl, 0.5, 1.5, Float(hudConfig.graphics.resolutionScale), #selector(onResChanged(_:))),
            makeSliderRow(edFovLbl, 65, 100, Float(hudConfig.graphics.fov), #selector(onFovChanged(_:))),
            makeSliderRow(edExpLbl, 0.75, 1.4, Float(hudConfig.graphics.exposure), #selector(onExpChanged(_:))),
            makeSliderRow(edFogLbl, 0, 1.5, Float(hudConfig.graphics.fogDensity), #selector(onFogChanged(_:))),
            makeSliderRow(edReflLbl, 0.4, 1.6, Float(hudConfig.graphics.envIntensity), #selector(onReflChanged(_:))),
        ]); gSl.spacing = 8; gSl.distribution = .fillEqually
        let gMain = UIStackView(arrangedSubviews: [pRow, shRow, gSl]); gMain.axis = .vertical; gMain.spacing = 6; gMain.translatesAutoresizingMaskIntoConstraints = false
        editorPanelGraphics.addSubview(gMain)

        for p in [editorPanelLayout, editorPanelCrosshair, editorPanelGraphics] {
            p.translatesAutoresizingMaskIntoConstraints = false; editorBottomCard.addSubview(p)
            NSLayoutConstraint.activate([
                p.topAnchor.constraint(equalTo: editorBottomCard.topAnchor, constant: 10),
                p.bottomAnchor.constraint(equalTo: editorBottomCard.bottomAnchor, constant: -10),
                p.leadingAnchor.constraint(equalTo: editorBottomCard.leadingAnchor, constant: 14),
                p.trailingAnchor.constraint(equalTo: editorBottomCard.trailingAnchor, constant: -14),
            ])
        }
        NSLayoutConstraint.activate([
            lMain.topAnchor.constraint(equalTo: editorPanelLayout.topAnchor), lMain.bottomAnchor.constraint(equalTo: editorPanelLayout.bottomAnchor),
            lMain.leadingAnchor.constraint(equalTo: editorPanelLayout.leadingAnchor), lMain.trailingAnchor.constraint(equalTo: editorPanelLayout.trailingAnchor),
            cMain.topAnchor.constraint(equalTo: editorPanelCrosshair.topAnchor), cMain.bottomAnchor.constraint(equalTo: editorPanelCrosshair.bottomAnchor),
            cMain.leadingAnchor.constraint(equalTo: editorPanelCrosshair.leadingAnchor), cMain.trailingAnchor.constraint(equalTo: editorPanelCrosshair.trailingAnchor),
            gMain.topAnchor.constraint(equalTo: editorPanelGraphics.topAnchor), gMain.bottomAnchor.constraint(equalTo: editorPanelGraphics.bottomAnchor),
            gMain.leadingAnchor.constraint(equalTo: editorPanelGraphics.leadingAnchor), gMain.trailingAnchor.constraint(equalTo: editorPanelGraphics.trailingAnchor),
            editorTopBar.topAnchor.constraint(equalTo: editorOverlay.safeAreaLayoutGuide.topAnchor, constant: 8),
            editorTopBar.centerXAnchor.constraint(equalTo: editorOverlay.centerXAnchor),
            ts.topAnchor.constraint(equalTo: editorTopBar.topAnchor, constant: 4), ts.bottomAnchor.constraint(equalTo: editorTopBar.bottomAnchor, constant: -4),
            ts.leadingAnchor.constraint(equalTo: editorTopBar.leadingAnchor, constant: 6), ts.trailingAnchor.constraint(equalTo: editorTopBar.trailingAnchor, constant: -6),
            editorBottomCard.bottomAnchor.constraint(equalTo: editorOverlay.safeAreaLayoutGuide.bottomAnchor, constant: -8),
            editorBottomCard.centerXAnchor.constraint(equalTo: editorOverlay.centerXAnchor),
            editorBottomCard.widthAnchor.constraint(lessThanOrEqualTo: editorOverlay.widthAnchor, multiplier: 0.94),
            editorBottomCard.widthAnchor.constraint(greaterThanOrEqualToConstant: 480),
        ])
        view.addSubview(editorOverlay)
    }

    private func refreshEditorUI() {
        editorOverlay.backgroundColor = UIColor(white: 0, alpha: editorTab == .graphics ? 0.10 : 0.50)
        for (t, b) in editorTabBtns {
            let act = (t == editorTab)
            b.backgroundColor = act ? UIColor(hex: 0xFBBF24) : .clear
            b.setTitleColor(act ? UIColor(hex: 0x0C0A09) : UIColor(hex: 0xE7E5E4), for: .normal)
        }
        editorPanelLayout.isHidden = (editorTab != .layout)
        editorPanelCrosshair.isHidden = (editorTab != .crosshair)
        editorPanelGraphics.isHidden = (editorTab != .graphics)

        if let lay = hudConfig.layout[selectedEditId.rawValue] {
            edSelTitle.text = selectedEditId.label
            edVisBtn.setTitle(lay.visible ? "Shown" : "Hidden", for: .normal)
            edVisBtn.setTitleColor(lay.visible ? UIColor(hex: 0x4ADE80) : UIColor(hex: 0xF87171), for: .normal)
            edScaleSl.value = Float(lay.scale); edScaleLbl.text = "Size \(Int((lay.scale * 100).rounded()))%"
            edOpSl.value = Float(lay.opacity); edOpLbl.text = "Opacity \(Int((lay.opacity * 100).rounded()))%"
        }
        let ch = hudConfig.crosshair
        for (hex, b) in edColorBtns { b.layer.borderColor = (hex == ch.colorHex ? UIColor.white : .clear).cgColor }
        edDotBtn.setTitle("Center Dot", for: .normal); edDotBtn.backgroundColor = ch.dot ? UIColor(hex: 0xFBBF24) : UIColor(hex: 0x1E293B); edDotBtn.setTitleColor(ch.dot ? UIColor(hex: 0x0C0A09) : .white, for: .normal)
        edAutoBtn.setTitle("Auto-Fire \(hudConfig.autoFire ? "ON" : "OFF")", for: .normal); edAutoBtn.backgroundColor = hudConfig.autoFire ? UIColor(hex: 0x34D399) : UIColor(hex: 0x1E293B); edAutoBtn.setTitleColor(hudConfig.autoFire ? UIColor(hex: 0x0C0A09) : .white, for: .normal)
        edChSizeLbl.text = "Size \(Int(ch.size))"; edChGapLbl.text = "Gap \(Int(ch.gap))"; edChThickLbl.text = "Width \(Int(ch.thickness))"; edSensLbl.text = String(format: "Sens %.1fx", hudConfig.sensitivity)

        let g = hudConfig.graphics
        for (p, b) in edPresetBtns { b.backgroundColor = g.preset == p ? UIColor(hex: 0xFBBF24) : UIColor(hex: 0x1E293B); b.setTitleColor(g.preset == p ? UIColor(hex: 0x0C0A09) : .white, for: .normal) }
        for (s, b) in edShadowBtns { b.backgroundColor = g.shadows == s ? UIColor(hex: 0xFBBF24) : UIColor(hex: 0x1E293B); b.setTitleColor(g.shadows == s ? UIColor(hex: 0x0C0A09) : .white, for: .normal) }
        for (t, b) in edTodBtns { b.backgroundColor = g.timeOfDay == t ? UIColor(hex: 0xFBBF24) : UIColor(hex: 0x1E293B); b.setTitleColor(g.timeOfDay == t ? UIColor(hex: 0x0C0A09) : .white, for: .normal) }
        edFxBtn.setTitle("FX & Dust \(g.effects ? "ON" : "OFF")", for: .normal); edFxBtn.backgroundColor = g.effects ? UIColor(hex: 0x34D399) : UIColor(hex: 0x1E293B); edFxBtn.setTitleColor(g.effects ? UIColor(hex: 0x0C0A09) : .white, for: .normal)
        edResLbl.text = "Res \(Int((g.resolutionScale * 100).rounded()))%"
        edFovLbl.text = "FOV \(Int(g.fov))°"
        edExpLbl.text = String(format: "Exp %.2f", g.exposure)
        edFogLbl.text = "Fog \(Int((g.fogDensity * 100).rounded()))%"
        edReflLbl.text = "Refl \(Int((g.envIntensity * 100).rounded()))%"
        updateCrosshairVisual(spread: 0)
    }

    private func applyHudLayout() {
        let w = view.bounds.width, h = view.bounds.height
        guard w > 10 && h > 10 else { return }
        for id in HudElementId.allCases {
            guard let v = hudViews[id], let lay = hudConfig.layout[id.rawValue] else { continue }
            v.center = CGPoint(x: w * lay.x / 100, y: h * lay.y / 100)
            v.transform = CGAffineTransform(scaleX: lay.scale, y: lay.scale)
            v.alpha = (editorOpen && editorTab == .layout && !lay.visible) ? 0.28 : lay.opacity
            v.isHidden = (editorOpen && editorTab != .layout) ? true : (editorOpen ? false : !lay.visible)
            if editorOpen && editorTab == .layout {
                v.layer.borderWidth = (id == selectedEditId) ? 2 : 1
                v.layer.borderColor = (id == selectedEditId ? UIColor(hex: 0xFBBF24) : UIColor(white: 1, alpha: 0.28)).cgColor
            } else if id != .joystick && id != .fire {
                v.layer.borderWidth = 0
            }
        }
        crosshairView.center = CGPoint(x: w * 0.5, y: h * 0.5)
        hitMarkerView.center = crosshairView.center
        topRightBar.frame = CGRect(x: w - view.safeAreaInsets.right - 132, y: view.safeAreaInsets.top + 10, width: 120, height: 36)
        killFeedStack.frame = CGRect(x: w - view.safeAreaInsets.right - 220, y: view.safeAreaInsets.top + 52, width: 208, height: 110)
        headshotLabel.frame = CGRect(x: w * 0.5 - 120, y: h * 0.22, width: 240, height: 34)
    }

    private func updateOverlayVisibility() {
        menuOverlay.isHidden = (phase != .menu || editorOpen)
        roundEndOverlay.isHidden = (phase != .roundEnd)
        pauseOverlay.isHidden = (phase != .paused || editorOpen)
        endOverlay.isHidden = (phase != .victory && phase != .defeat)
        editorOverlay.isHidden = !editorOpen
        hudContainer.isHidden = (editorOpen ? (editorTab != .layout) : (phase != .playing && phase != .roundEnd))
        topRightBar.isHidden = hudContainer.isHidden || editorOpen
        crosshairView.isHidden = (!editorOpen && phase != .playing) || (editorOpen && editorTab == .graphics)
        if phase == .paused { pauseStatsLabel.text = "K \(kills)  ·  D \(deaths)  ·  HS \(headshots)" }
        if phase == .roundEnd { roundEndTitle.text = roundResultText; roundEndScore.text = "CT \(ctScore) · T \(tScore)" }
        if phase == .victory || phase == .defeat {
            endTitle.text = phase == .victory ? "VICTORY" : "DEFEAT"
            endTitle.textColor = phase == .victory ? UIColor(hex: 0xFCD34D) : UIColor(hex: 0xF87171)
            endKLabel.text = "\(kills)"; endHSLabel.text = "\(headshots)"; endDLabel.text = "\(deaths)"
        }
        refreshMenuButtons()
    }

    private func updateCrosshairVisual(spread: Float) {
        let ch = hudConfig.crosshair
        let gap = ch.gap + (ch.dynamic && !editorOpen ? CGFloat(spread) * 14 : 0)
        let col = UIColor(hex: ch.colorHex), c: CGFloat = 32
        crossBars[0].frame = CGRect(x: c - ch.thickness/2, y: c - gap - ch.size, width: ch.thickness, height: ch.size)
        crossBars[1].frame = CGRect(x: c - ch.thickness/2, y: c + gap, width: ch.thickness, height: ch.size)
        crossBars[2].frame = CGRect(x: c - gap - ch.size, y: c - ch.thickness/2, width: ch.size, height: ch.thickness)
        crossBars[3].frame = CGRect(x: c + gap, y: c - ch.thickness/2, width: ch.size, height: ch.thickness)
        for v in crossBars { v.backgroundColor = col }
        let dsz = max(2, ch.thickness + 1)
        crossDot.isHidden = !ch.dot; crossDot.backgroundColor = col; crossDot.layer.cornerRadius = dsz / 2
        crossDot.frame = CGRect(x: c - dsz/2, y: c - dsz/2, width: dsz, height: dsz)
    }

    private func renderHUD(_ s: HudSnapshot) {
        updateOverlayVisibility()
        ctValLabel.text = "\(s.mode == .rounds ? s.ctScore : s.kills)"
        tValLabel.text = "\(s.mode == .rounds ? s.tScore : s.enemiesAlive)"
        timerLabel.text = s.mode == .practice ? "AIM" : String(format: "%d:%02d", s.timerSeconds / 60, s.timerSeconds % 60)
        roundSubLabel.text = s.mode == .rounds ? "R\(s.round)/\(s.maxRounds)" : (s.mode == .deathmatch ? "/\(s.targetKills)" : "RANGE")
        zoneLabel.text = s.zoneLabel; cashLabel.text = "$\(s.cash)"
        hpValLabel.text = "\(s.hp)"; hpValLabel.textColor = s.hp > 50 ? .white : (s.hp > 25 ? UIColor(hex: 0xFCD34D) : UIColor(hex: 0xF87171))
        armorValLabel.text = "\(s.armor)"
        let spec = kWeapons[s.weaponId]!
        ammoPill.isHidden = spec.isMelee; ammoNameLabel.text = spec.shortName
        ammoCurLabel.isHidden = s.isReloading; ammoResLabel.isHidden = s.isReloading; reloadBar.isHidden = !s.isReloading
        if s.isReloading { reloadBar.progress = s.reloadProgress }
        else { ammoCurLabel.text = "\(s.ammo)"; ammoResLabel.text = "/ \(s.reserve)"; ammoCurLabel.textColor = s.ammo <= max(2, spec.magSize / 4) ? UIColor(hex: 0xF87171) : .white }
        for (wid, b) in weaponButtons {
            let act = (wid == s.weaponId)
            b.backgroundColor = act ? UIColor(hex: 0xFBBF24) : UIColor(hex: 0x1C1917, alpha: 0.78)
            b.setTitleColor(act ? UIColor(hex: 0x0C0A09) : UIColor(hex: 0xE7E5E4), for: .normal)
        }
        radarView.playerX = s.playerX; radarView.playerZ = s.playerZ; radarView.playerYaw = s.playerYaw; radarView.blips = s.blips; radarView.setNeedsDisplay()
        let isScoped = spec.hasScope && s.zoomStage > 0
        scopeOverlay.isHidden = !isScoped; scopeOverlay.zoomStage = s.zoomStage
        if !editorOpen { crosshairView.isHidden = isScoped || s.phase != .playing }
        updateCrosshairVisual(spread: s.spreadVisual)
        hitMarkerView.alpha = CGFloat(s.hitMarkerAlpha)
        for sub in hitMarkerView.subviews { sub.backgroundColor = s.hitMarkerHeadshot ? UIColor(hex: 0xFACC15) : UIColor(hex: 0xF8FAFC) }
        damageFlashView.backgroundColor = UIColor(hex: 0xC81C1C, alpha: CGFloat(s.damageFlash * 0.28))
        damageArc.intensity = CGFloat(s.damageFlash); damageArc.angle = CGFloat(s.damageAngle); damageArc.setNeedsDisplay()
        headshotLabel.alpha = CGFloat(min(1, s.headshotBanner))
        for v in killFeedStack.arrangedSubviews { killFeedStack.removeArrangedSubview(v); v.removeFromSuperview() }
        for k in s.killFeed {
            let l = UILabel(); l.font = .systemFont(ofSize: 10, weight: .bold)
            l.text = "  \(k.killer) [\(k.weapon)\(k.headshot ? " ⌖" : "")] \(k.victim)  "
            l.textColor = k.isPlayerKill ? UIColor(hex: 0x7DD3FC) : UIColor(hex: 0xFCA5A5)
            l.backgroundColor = k.isPlayerKill ? UIColor(red: 12/255, green: 22/255, blue: 32/255, alpha: 0.82) : UIColor(red: 38/255, green: 14/255, blue: 14/255, alpha: 0.82)
            l.layer.cornerRadius = 4; l.clipsToBounds = true; killFeedStack.addArrangedSubview(l)
        }
    }

    // MARK: - Multi-Touch Look + Joystick + HUD Editor Drag

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            let p = t.location(in: view)
            if editorOpen && editorTab == .layout {
                for id in HudElementId.allCases {
                    if let v = hudViews[id], v.frame.contains(p) {
                        selectedEditId = id; editDragStartCenter = v.center; editDragStartTouch = p; lookTouch = t
                        refreshEditorUI(); applyHudLayout(); return
                    }
                }
                continue
            }
            if phase != .playing || editorOpen { continue }
            if stickBase.frame.insetBy(dx: -24, dy: -24).contains(p) && stickTouch == nil { stickTouch = t; stickOrigin = stickBase.center }
            else if lookTouch == nil { lookTouch = t }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            let p = t.location(in: view)
            if editorOpen && editorTab == .layout && t == lookTouch, let v = hudViews[selectedEditId] {
                let nc = CGPoint(x: max(20, min(view.bounds.width - 20, editDragStartCenter.x + (p.x - editDragStartTouch.x))),
                                 y: max(20, min(view.bounds.height - 20, editDragStartCenter.y + (p.y - editDragStartTouch.y))))
                v.center = nc
                hudConfig.layout[selectedEditId.rawValue]?.x = max(4, min(96, nc.x / view.bounds.width * 100))
                hudConfig.layout[selectedEditId.rawValue]?.y = max(4, min(96, nc.y / view.bounds.height * 100))
                continue
            }
            if t == stickTouch {
                let maxR: CGFloat = 40, dx = p.x - stickOrigin.x, dy = p.y - stickOrigin.y
                let dist = hypot(dx, dy), sc = dist > maxR ? maxR / dist : 1
                let nx = dx * sc, ny = dy * sc
                stickKnob.center = CGPoint(x: stickBase.bounds.midX + nx, y: stickBase.bounds.midY + ny)
                stateLock.lock(); moveInput = CGPoint(x: nx / maxR, y: -ny / maxR); stateLock.unlock()
            } else if t == lookTouch {
                let prev = t.previousLocation(in: view), dx = Float(p.x - prev.x), dy = Float(p.y - prev.y)
                stateLock.lock()
                let s = 0.0046 * (zoomStage == 2 ? 0.25 : (zoomStage == 1 ? 0.52 : 1)) * hudConfig.sensitivity
                yaw -= dx * s; pitch = clampF(pitch - dy * s, -1.35, 1.35)
                swayX = clampF(swayX - dx * 0.0007, -0.025, 0.025); swayY = clampF(swayY + dy * 0.0007, -0.02, 0.02)
                stateLock.unlock()
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            if t == stickTouch {
                stickTouch = nil; stickKnob.center = CGPoint(x: stickBase.bounds.midX, y: stickBase.bounds.midY)
                stateLock.lock(); moveInput = .zero; stateLock.unlock()
            }
            if t == lookTouch { lookTouch = nil }
        }
    }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { touchesEnded(touches, with: event) }

    // MARK: - Selectors

    @objc private func onSelectMode(_ b: UIButton) { selectedMode = GameMode.allCases[b.tag]; refreshMenuButtons() }
    @objc private func onPlayTap() { startGame(selectedMode) }
    @objc private func onRestartTap() { startGame(mode) }
    @objc private func onPauseTap() { stateLock.lock(); if phase == .playing { phase = .paused; isFiring = false }; stateLock.unlock(); updateOverlayVisibility() }
    @objc private func onResumeTap() { stateLock.lock(); if phase == .paused { phase = .playing }; stateLock.unlock(); updateOverlayVisibility() }
    @objc private func onReturnMenu() { stateLock.lock(); phase = .menu; isFiring = false; zoomStage = 0; stateLock.unlock(); editorOpen = false; updateOverlayVisibility() }
    @objc private func onFireDown() { stateLock.lock(); isFiring = true; tryFire(); stateLock.unlock() }
    @objc private func onFireUp() { stateLock.lock(); isFiring = false; stateLock.unlock() }
    @objc private func onScope() { stateLock.lock(); if let s = kWeapons[weaponId], !s.isMelee { zoomStage = s.hasScope ? ((zoomStage + 1) % 3) : (zoomStage == 0 ? 1 : 0); sound.playClick(freq: 1500, vol: 0.16) }; stateLock.unlock() }
    @objc private func onReload() { stateLock.lock(); triggerReload(); stateLock.unlock() }
    @objc private func onJump() { stateLock.lock(); if grounded { playerVel.y = 7.4; grounded = false; isCrouching = false }; stateLock.unlock() }
    @objc private func onCrouch() { stateLock.lock(); isCrouching.toggle(); stateLock.unlock() }
    @objc private func onWeaponTap(_ b: UIButton) { stateLock.lock(); selectWeapon(WeaponId.allCases[b.tag]); stateLock.unlock() }
    @objc private func onToggleMute() { sound.muted.toggle(); muteBtn.setImage(UIImage(systemName: sound.muted ? "speaker.slash.fill" : "speaker.wave.2.fill"), for: .normal) }
    @objc private func onOpenHudEdit() { openEditor(.layout) }
    @objc private func onOpenGraphics() { openEditor(.graphics) }
    @objc private func onCloseEditor() { closeEditor() }
    @objc private func onEditorTab(_ b: UIButton) { if let t = EditorTab(rawValue: b.tag) { editorTab = t; refreshEditorUI(); updateOverlayVisibility(); applyHudLayout() } }
    @objc private func onEdToggleVis() { hudConfig.layout[selectedEditId.rawValue]?.visible.toggle(); refreshEditorUI(); applyHudLayout() }
    @objc private func onResetHud() { hudConfig = .makeDefault(); hudConfig.save(); stateLock.lock(); applyGraphicsConfig(hudConfig.graphics); stateLock.unlock(); refreshEditorUI(); applyHudLayout() }
    @objc private func onEdScale(_ s: UISlider) { hudConfig.layout[selectedEditId.rawValue]?.scale = CGFloat(s.value); edScaleLbl.text = "Size \(Int((s.value * 100).rounded()))%"; applyHudLayout() }
    @objc private func onEdOpacity(_ s: UISlider) { hudConfig.layout[selectedEditId.rawValue]?.opacity = CGFloat(s.value); edOpLbl.text = "Opacity \(Int((s.value * 100).rounded()))%"; applyHudLayout() }
    @objc private func onChColor(_ b: UIButton) { hudConfig.crosshair.colorHex = b.tag; refreshEditorUI() }
    @objc private func onChDot() { hudConfig.crosshair.dot.toggle(); refreshEditorUI() }
    @objc private func onAutoFireToggle() { hudConfig.autoFire.toggle(); refreshEditorUI() }
    @objc private func onChSize(_ s: UISlider) { hudConfig.crosshair.size = CGFloat(s.value.rounded()); edChSizeLbl.text = "Size \(Int(hudConfig.crosshair.size))"; updateCrosshairVisual(spread: 0) }
    @objc private func onChGap(_ s: UISlider) { hudConfig.crosshair.gap = CGFloat(s.value.rounded()); edChGapLbl.text = "Gap \(Int(hudConfig.crosshair.gap))"; updateCrosshairVisual(spread: 0) }
    @objc private func onChThick(_ s: UISlider) { hudConfig.crosshair.thickness = CGFloat(s.value.rounded()); edChThickLbl.text = "Width \(Int(hudConfig.crosshair.thickness))"; updateCrosshairVisual(spread: 0) }
    @objc private func onSensChanged(_ s: UISlider) { hudConfig.sensitivity = s.value; edSensLbl.text = String(format: "Sens %.1fx", s.value) }
    @objc private func onPresetTap(_ b: UIButton) { let ps: [GraphicsPreset] = [.low, .medium, .high, .ultra]; stateLock.lock(); applyGraphicsConfig(.forPreset(ps[b.tag])); stateLock.unlock(); refreshEditorUI() }
    @objc private func onShadowTap(_ b: UIButton) { var g = hudConfig.graphics; g.shadows = ShadowQuality.allCases[b.tag]; g.preset = .custom; stateLock.lock(); applyGraphicsConfig(g); stateLock.unlock(); refreshEditorUI() }
    @objc private func onTodTap(_ b: UIButton) { var g = hudConfig.graphics; g.timeOfDay = TimeOfDay.allCases[b.tag]; g.preset = .custom; stateLock.lock(); applyGraphicsConfig(g); stateLock.unlock(); refreshEditorUI() }
    @objc private func onFxToggle() { var g = hudConfig.graphics; g.effects.toggle(); g.preset = .custom; stateLock.lock(); applyGraphicsConfig(g); stateLock.unlock(); refreshEditorUI() }
    @objc private func onResChanged(_ s: UISlider) { var g = hudConfig.graphics; g.resolutionScale = CGFloat(s.value); g.preset = .custom; stateLock.lock(); applyGraphicsConfig(g); stateLock.unlock(); edResLbl.text = "Res \(Int((s.value * 100).rounded()))%" }
    @objc private func onFovChanged(_ s: UISlider) { var g = hudConfig.graphics; g.fov = CGFloat(s.value.rounded()); g.preset = .custom; hudConfig.graphics = g; edFovLbl.text = "FOV \(Int(g.fov))°" }
    @objc private func onExpChanged(_ s: UISlider) { var g = hudConfig.graphics; g.exposure = CGFloat(s.value); g.preset = .custom; stateLock.lock(); applyGraphicsConfig(g); stateLock.unlock(); edExpLbl.text = String(format: "Exp %.2f", s.value) }
    @objc private func onFogChanged(_ s: UISlider) { var g = hudConfig.graphics; g.fogDensity = CGFloat(s.value); g.preset = .custom; stateLock.lock(); applyGraphicsConfig(g); stateLock.unlock(); edFogLbl.text = "Fog \(Int((s.value * 100).rounded()))%" }
    @objc private func onReflChanged(_ s: UISlider) { var g = hudConfig.graphics; g.envIntensity = CGFloat(s.value); g.preset = .custom; stateLock.lock(); applyGraphicsConfig(g); stateLock.unlock(); edReflLbl.text = "Refl \(Int((s.value * 100).rounded()))%" }
}
