import Foundation
import SceneKit
import SwiftUI
import Combine

final class VehicleEntity {
    let id = UUID()
    let kind: VehicleKind
    let node: SCNNode
    var speed: Float = 0
    var yaw: Float = 0
    var isAI: Bool = true
    var turnCooldown: Float = 0
    var lightbarRed: SCNNode?
    var lightbarBlue: SCNNode?

    private var bodyMaterial = SCNMaterial()
    private var cabinMaterial = SCNMaterial()
    private var rimMaterial = SCNMaterial()
    private var spoilerNode: SCNNode?
    private var neonNode: SCNNode?

    init(kind: VehicleKind, position: SCNVector3, yaw: Float, tuning: VehicleTuning = VehicleTuning()) {
        self.kind = kind
        self.yaw = yaw
        self.node = SCNNode()
        self.node.position = position
        self.node.eulerAngles.y = yaw
        buildMesh()
        applyTuning(tuning)
    }

    private func buildMesh() {
        let isSUV = kind.bodyStyle == .suv
        let isSport = kind.bodyStyle == .sport

        let bodyH: CGFloat = isSUV ? 0.86 : (isSport ? 0.62 : 0.70)
        bodyMaterial.lightingModel = .physicallyBased
        bodyMaterial.diffuse.contents = Self.stockTexture(for: kind) ?? kind.bodyColor
        bodyMaterial.metalness.contents = 0.45
        bodyMaterial.roughness.contents = 0.15
        bodyMaterial.clearCoat.contents = 1.0
        bodyMaterial.clearCoatRoughness.contents = 0.05

        // Main lower chassis
        let body = SCNBox(width: 2.34, height: bodyH, length: 4.90, chamferRadius: 0.24)
        body.materials = [bodyMaterial]
        let bodyNode = SCNNode(geometry: body)
        bodyNode.position = SCNVector3(0, Float(bodyH) * 0.5 + 0.34, 0)
        node.addChildNode(bodyNode)

        // Front hood & bumper lip
        let hood = SCNBox(width: 2.20, height: 0.14, length: 1.55, chamferRadius: 0.08)
        hood.materials = [bodyMaterial]
        let hoodNode = SCNNode(geometry: hood)
        hoodNode.position = SCNVector3(0, Float(bodyH) + 0.34, 1.52)
        hoodNode.eulerAngles.x = 0.06
        node.addChildNode(hoodNode)

        // Front radiator grille
        let grilleMat = SCNMaterial()
        grilleMat.diffuse.contents = UIColor(white: 0.08, alpha: 1)
        grilleMat.metalness.contents = 0.8
        let grille = SCNBox(width: 1.25, height: 0.28, length: 0.08, chamferRadius: 0.03)
        grille.materials = [grilleMat]
        let gNode = SCNNode(geometry: grille)
        gNode.position = SCNVector3(0, 0.58, 2.46)
        node.addChildNode(gNode)

        // Aerodynamic cabin + sloped windshield
        let cabinH: CGFloat = isSUV ? 0.78 : (isSport ? 0.52 : 0.60)
        let cabinLen: CGFloat = isSUV ? 2.85 : 2.30
        cabinMaterial.lightingModel = .physicallyBased
        cabinMaterial.diffuse.contents = UIColor(red: 0.12, green: 0.16, blue: 0.24, alpha: 0.90)
        cabinMaterial.roughness.contents = 0.08
        cabinMaterial.metalness.contents = 0.25

        let cabin = SCNBox(width: 1.94, height: cabinH, length: cabinLen, chamferRadius: 0.22)
        cabin.materials = [cabinMaterial]
        let cabinNode = SCNNode(geometry: cabin)
        cabinNode.position = SCNVector3(0, Float(bodyH) + 0.32 + Float(cabinH) * 0.45, -0.22)
        node.addChildNode(cabinNode)

        // Roof panel
        let roof = SCNBox(width: 1.82, height: 0.06, length: cabinLen * 0.75, chamferRadius: 0.04)
        roof.materials = [bodyMaterial]
        let roofNode = SCNNode(geometry: roof)
        roofNode.position = SCNVector3(0, Float(bodyH) + 0.32 + Float(cabinH) * 0.92, -0.28)
        node.addChildNode(roofNode)

        // Side mirrors
        for mx in [-1.18, 1.18] as [Float] {
            let mirror = SCNBox(width: 0.24, height: 0.14, length: 0.18, chamferRadius: 0.04)
            mirror.materials = [bodyMaterial]
            let mNode = SCNNode(geometry: mirror)
            mNode.position = SCNVector3(mx, Float(bodyH) + 0.42, 0.72)
            node.addChildNode(mNode)
        }

        // Tires + Alloy Rims
        let wheelMat = SCNMaterial()
        wheelMat.diffuse.contents = UIColor(white: 0.07, alpha: 1)
        rimMaterial.lightingModel = .physicallyBased
        if let rPath = Bundle.main.path(forResource: "car_wheel_tire", ofType: "png"),
           let rImg = UIImage(contentsOfFile: rPath) {
            rimMaterial.diffuse.contents = rImg
        } else {
            rimMaterial.diffuse.contents = UIColor(white: 0.82, alpha: 1)
        }
        rimMaterial.metalness.contents = 0.88
        rimMaterial.roughness.contents = 0.18

        let wheelR: CGFloat = isSUV ? 0.46 : 0.40
        let wheelOffsets: [(Float, Float)] = [(-1.18, 1.50), (1.18, 1.50), (-1.18, -1.50), (1.18, -1.50)]
        for (wx, wz) in wheelOffsets {
            let wheel = SCNCylinder(radius: wheelR, height: 0.32)
            wheel.materials = [wheelMat]
            let wNode = SCNNode(geometry: wheel)
            wNode.eulerAngles.z = .pi / 2
            wNode.position = SCNVector3(wx, Float(wheelR), wz)
            node.addChildNode(wNode)

            let rim = SCNCylinder(radius: wheelR * 0.62, height: 0.34)
            rim.materials = [rimMaterial]
            let rNode = SCNNode(geometry: rim)
            rNode.eulerAngles.z = .pi / 2
            rNode.position = SCNVector3(wx, Float(wheelR), wz)
            node.addChildNode(rNode)
        }

        // Dual-Element LED Headlights (Dark Housing + Xenon Lens + DRL Strip)
        let housingMat = SCNMaterial()
        housingMat.diffuse.contents = UIColor(white: 0.06, alpha: 1)
        let drlMat = SCNMaterial()
        drlMat.emission.contents = UIColor(red: 0.80, green: 0.96, blue: 1.0, alpha: 1)
        let lensMat = SCNMaterial()
        lensMat.diffuse.contents = UIColor.white
        lensMat.emission.contents = UIColor(red: 0.95, green: 0.98, blue: 1.0, alpha: 1)

        for hx in [-0.82, 0.82] as [Float] {
            let bezel = SCNBox(width: 0.54, height: 0.22, length: 0.10, chamferRadius: 0.04)
            bezel.materials = [housingMat]
            let bNode = SCNNode(geometry: bezel)
            bNode.position = SCNVector3(hx, 0.78, 2.45)
            node.addChildNode(bNode)

            let drl = SCNBox(width: 0.48, height: 0.045, length: 0.12, chamferRadius: 0.02)
            drl.materials = [drlMat]
            let dNode = SCNNode(geometry: drl)
            dNode.position = SCNVector3(hx, 0.85, 2.46)
            node.addChildNode(dNode)

            let lens = SCNSphere(radius: 0.075)
            lens.materials = [lensMat]
            let lNode = SCNNode(geometry: lens)
            lNode.position = SCNVector3(hx, 0.75, 2.47)
            node.addChildNode(lNode)
        }

        // Sleek LED Taillights + Lightbar Accent
        let tailMat = SCNMaterial()
        tailMat.emission.contents = UIColor(red: 1.0, green: 0.08, blue: 0.12, alpha: 1)
        for tx in [-0.78, 0.78] as [Float] {
            let bezel = SCNBox(width: 0.58, height: 0.18, length: 0.10, chamferRadius: 0.04)
            bezel.materials = [housingMat]
            let bNode = SCNNode(geometry: bezel)
            bNode.position = SCNVector3(tx, 0.80, -2.45)
            node.addChildNode(bNode)

            let tl = SCNBox(width: 0.52, height: 0.08, length: 0.12, chamferRadius: 0.02)
            tl.materials = [tailMat]
            let tNode = SCNNode(geometry: tl)
            tNode.position = SCNVector3(tx, 0.80, -2.46)
            node.addChildNode(tNode)
        }
        let lightbar = SCNBox(width: 1.4, height: 0.035, length: 0.08, chamferRadius: 0.01)
        lightbar.materials = [tailMat]
        let lbNode = SCNNode(geometry: lightbar)
        lbNode.position = SCNVector3(0, 0.80, -2.46)
        node.addChildNode(lbNode)

        // Dual Chrome Exhausts
        for ex in [-0.62, 0.62] as [Float] {
            let pipe = SCNCylinder(radius: 0.08, height: 0.25)
            pipe.materials = [rimMaterial]
            let pNode = SCNNode(geometry: pipe)
            pNode.eulerAngles.x = .pi / 2
            pNode.position = SCNVector3(ex, 0.36, -2.48)
            node.addChildNode(pNode)
        }

        // 3D Carbon GT Spoiler (hidden until tuned)
        let sp = SCNNode()
        let wingMat = SCNMaterial()
        if let path = Bundle.main.path(forResource: "carbon_spoiler", ofType: "png"),
           let img = UIImage(contentsOfFile: path) {
            wingMat.diffuse.contents = img
        } else {
            wingMat.diffuse.contents = UIColor(white: 0.1, alpha: 1)
        }
        let wing = SCNBox(width: 2.25, height: 0.10, length: 0.45, chamferRadius: 0.03)
        wing.materials = [wingMat]
        let wingNode = SCNNode(geometry: wing)
        wingNode.position = SCNVector3(0, 0.38, 0)
        sp.addChildNode(wingNode)
        for sx in [-0.75, 0.75] as [Float] {
            let strut = SCNBox(width: 0.10, height: 0.38, length: 0.25, chamferRadius: 0)
            strut.materials = [wingMat]
            let stNode = SCNNode(geometry: strut)
            stNode.position = SCNVector3(sx, 0.19, 0)
            sp.addChildNode(stNode)
        }
        sp.position = SCNVector3(0, Float(bodyH) + 0.34, -2.1)
        sp.isHidden = true
        node.addChildNode(sp)
        self.spoilerNode = sp

        // 3D Neon Underglow (hidden until tuned)
        let neon = SCNBox(width: 2.55, height: 0.05, length: 4.95, chamferRadius: 0.1)
        let nMat = SCNMaterial()
        nMat.diffuse.contents = UIColor.clear
        nMat.emission.contents = UIColor.cyan
        neon.materials = [nMat]
        let nNode = SCNNode(geometry: neon)
        nNode.position = SCNVector3(0, 0.08, 0)
        nNode.isHidden = true
        node.addChildNode(nNode)
        self.neonNode = nNode

        if kind == .police {
            let stripe = SCNBox(width: 2.38, height: 0.32, length: 2.1, chamferRadius: 0)
            let sMat = SCNMaterial()
            sMat.diffuse.contents = UIColor(red: 0.08, green: 0.28, blue: 0.78, alpha: 1)
            stripe.materials = [sMat]
            let sNode = SCNNode(geometry: stripe)
            sNode.position = SCNVector3(0, 0.72, 0)
            node.addChildNode(sNode)

            let redBox = SCNBox(width: 0.6, height: 0.18, length: 0.32, chamferRadius: 0.04)
            let rMat = SCNMaterial()
            rMat.emission.contents = UIColor.red
            redBox.materials = [rMat]
            let rNode = SCNNode(geometry: redBox)
            rNode.position = SCNVector3(-0.35, 1.78, 0)
            node.addChildNode(rNode)
            self.lightbarRed = rNode

            let blueBox = SCNBox(width: 0.6, height: 0.18, length: 0.32, chamferRadius: 0.04)
            let blMat = SCNMaterial()
            blMat.emission.contents = UIColor.blue
            blueBox.materials = [blMat]
            let blNode = SCNNode(geometry: blueBox)
            blNode.position = SCNVector3(0.35, 1.78, 0)
            node.addChildNode(blNode)
            self.lightbarBlue = blNode
        }
    }

    static func stockTexture(for kind: VehicleKind) -> UIImage? {
        let name = (kind == .police) ? "car_police_livery" : "car_\(kind.rawValue)"
        if let path = Bundle.main.path(forResource: name, ofType: "png") {
            return UIImage(contentsOfFile: path)
        }
        return nil
    }

    func applyTuning(_ tuning: VehicleTuning) {
        bodyMaterial.diffuse.contents = tuning.paint.uiColor ?? (Self.stockTexture(for: kind) ?? kind.bodyColor)
        cabinMaterial.diffuse.contents = (tuning.tintLevel > 0)
            ? UIColor(red: 0.02, green: 0.02, blue: 0.04, alpha: 0.99)
            : UIColor(red: 0.14, green: 0.18, blue: 0.26, alpha: 0.88)
        if let rimCol = tuning.rimStyle.uiColor {
            rimMaterial.diffuse.contents = rimCol
        } else if let rPath = Bundle.main.path(forResource: "car_wheel_tire", ofType: "png"),
                  let rImg = UIImage(contentsOfFile: rPath) {
            rimMaterial.diffuse.contents = rImg
        } else {
            rimMaterial.diffuse.contents = UIColor(white: 0.82, alpha: 1)
        }
        spoilerNode?.isHidden = !tuning.hasSpoiler

        if let nCol = tuning.neon.uiColor {
            neonNode?.isHidden = false
            neonNode?.geometry?.firstMaterial?.emission.contents = nCol
        } else {
            neonNode?.isHidden = true
        }
    }
}

struct HumanRig {
    let root = SCNNode()
    let bodyPivot = SCNNode()
    let headNode = SCNNode()
    let leftArm = SCNNode()
    let rightArm = SCNNode()
    let leftLeg = SCNNode()
    let rightLeg = SCNNode()

    static func loadTex(_ name: String) -> UIImage? {
        guard let path = Bundle.main.path(forResource: name, ofType: "png") else { return nil }
        return UIImage(contentsOfFile: path)
    }

    init(jacketTint: UIColor?, hairColor: UIColor, scale: Float = 1.0) {
        root.scale = SCNVector3(scale, scale, scale)

        let skinColor = UIColor(red: 0.90, green: 0.75, blue: 0.63, alpha: 1)
        let skinMat = SCNMaterial()
        skinMat.diffuse.contents = skinColor
        skinMat.roughness.contents = 0.7

        let jacketMat = SCNMaterial()
        if let jImg = Self.loadTex("player_jacket") {
            jacketMat.diffuse.contents = jImg
            if let tint = jacketTint {
                jacketMat.multiply.contents = tint
            }
        } else {
            jacketMat.diffuse.contents = jacketTint ?? UIColor(red: 0.14, green: 0.16, blue: 0.22, alpha: 1)
        }
        jacketMat.roughness.contents = 0.55

        let denimMat = SCNMaterial()
        if let dImg = Self.loadTex("char_denim") {
            denimMat.diffuse.contents = dImg
        } else {
            denimMat.diffuse.contents = UIColor(red: 0.12, green: 0.20, blue: 0.42, alpha: 1)
        }
        denimMat.roughness.contents = 0.75

        let shoeMat = SCNMaterial()
        shoeMat.diffuse.contents = UIColor(white: 0.10, alpha: 1)
        shoeMat.roughness.contents = 0.5

        let hairMat = SCNMaterial()
        hairMat.diffuse.contents = hairColor
        hairMat.roughness.contents = 0.85

        // Body pivot at hip height (0.84) for natural stride & lean
        bodyPivot.position = SCNVector3(0, 0.84, 0)
        root.addChildNode(bodyPivot)

        // Torso
        let torso = SCNBox(width: 0.54, height: 0.72, length: 0.28, chamferRadius: 0.08)
        torso.materials = [jacketMat]
        let torsoNode = SCNNode(geometry: torso)
        torsoNode.position = SCNVector3(0, 0.36, 0)
        bodyPivot.addChildNode(torsoNode)

        // Neck
        let neck = SCNCylinder(radius: 0.08, height: 0.12)
        neck.materials = [skinMat]
        let neckNode = SCNNode(geometry: neck)
        neckNode.position = SCNVector3(0, 0.76, 0)
        bodyPivot.addChildNode(neckNode)

        // Sculpted Head with realistic face texture on front (+Z) and hair on top/back
        let headBox = SCNBox(width: 0.30, height: 0.34, length: 0.30, chamferRadius: 0.09)
        let faceMat = SCNMaterial()
        if let fImg = Self.loadTex("char_face") {
            faceMat.diffuse.contents = fImg
        } else {
            faceMat.diffuse.contents = skinColor
        }
        faceMat.roughness.contents = 0.65
        // SCNBox material order: [front (+Z), right (+X), back (-Z), left (-X), top (+Y), bottom (-Y)]
        headBox.materials = [faceMat, skinMat, hairMat, skinMat, hairMat, skinMat]
        headNode.geometry = headBox
        headNode.position = SCNVector3(0, 0.96, 0)
        bodyPivot.addChildNode(headNode)

        // Hair cap on top
        let hairCap = SCNBox(width: 0.31, height: 0.11, length: 0.31, chamferRadius: 0.05)
        hairCap.materials = [hairMat]
        let hairNode = SCNNode(geometry: hairCap)
        hairNode.position = SCNVector3(0, 0.14, -0.015)
        headNode.addChildNode(hairNode)

        // Shoulder-pivoted Arms (sleeve + forearm + hand)
        let sleeveGeo = SCNBox(width: 0.15, height: 0.52, length: 0.16, chamferRadius: 0.05)
        sleeveGeo.materials = [jacketMat]
        let handGeo = SCNSphere(radius: 0.068)
        handGeo.materials = [skinMat]

        for (armPivot, sideX) in [(leftArm, Float(-0.36)), (rightArm, Float(0.36))] {
            armPivot.position = SCNVector3(sideX, 0.64, 0)
            let sleeve = SCNNode(geometry: sleeveGeo)
            sleeve.position = SCNVector3(0, -0.24, 0)
            armPivot.addChildNode(sleeve)
            let hand = SCNNode(geometry: handGeo)
            hand.position = SCNVector3(0, -0.53, 0)
            armPivot.addChildNode(hand)
            bodyPivot.addChildNode(armPivot)
        }

        // Hip-pivoted Legs (denim + sneaker)
        let legGeo = SCNBox(width: 0.21, height: 0.74, length: 0.22, chamferRadius: 0.05)
        legGeo.materials = [denimMat]
        let shoeGeo = SCNBox(width: 0.22, height: 0.12, length: 0.31, chamferRadius: 0.04)
        shoeGeo.materials = [shoeMat]

        for (legPivot, sideX) in [(leftLeg, Float(-0.14)), (rightLeg, Float(0.14))] {
            legPivot.position = SCNVector3(sideX, 0.84, 0)
            let legMesh = SCNNode(geometry: legGeo)
            legMesh.position = SCNVector3(0, -0.37, 0)
            legPivot.addChildNode(legMesh)
            let shoeMesh = SCNNode(geometry: shoeGeo)
            shoeMesh.position = SCNVector3(0, -0.78, 0.04)
            legPivot.addChildNode(shoeMesh)
            root.addChildNode(legPivot)
        }
    }
}

final class PedestrianEntity {
    let node: SCNNode
    let rig: HumanRig
    var yaw: Float
    var walkPhase: Float = Float.random(in: 0...6)
    var respawnTimer: Float = 0
    var isKnocked: Bool = false

    init(position: SCNVector3, yaw: Float, shirtColor: UIColor) {
        self.yaw = yaw
        let hairs: [UIColor] = [
            UIColor(red: 0.12, green: 0.09, blue: 0.07, alpha: 1),
            UIColor(red: 0.28, green: 0.18, blue: 0.10, alpha: 1),
            UIColor(red: 0.45, green: 0.35, blue: 0.20, alpha: 1),
            UIColor(white: 0.15, alpha: 1)
        ]
        self.rig = HumanRig(jacketTint: shirtColor, hairColor: hairs.randomElement()!, scale: 0.96)
        self.node = rig.root
        self.node.position = position
        self.node.eulerAngles.y = yaw
    }
}

final class MoscowGameController: NSObject, ObservableObject, SCNSceneRendererDelegate {
    private static let saveKey = "moscow_city_3d_save_v3"

    let scene = SCNScene()
    let mapBuilder = MoscowMapBuilder()

    @Published var saveData: CitySaveData
    @Published var isInMainMenu: Bool = true
    @Published var isPaused: Bool = false
    @Published var showMissions: Bool = false
    @Published var showFullMap: Bool = false
    @Published var showTuning: Bool = false

    @Published var currentDistrict: MoscowDistrict = .moscowCity
    @Published var isDriving: Bool = false
    @Published var canEnterVehicle: Bool = false
    @Published var nearbyVehicleName: String = ""
    @Published var currentVehicleName: String = ""
    @Published var currentVehicleKind: VehicleKind?
    @Published var speedKmh: Int = 0
    @Published var wantedLevel: Int = 0
    @Published var toastMessage: String?

    @Published var isTaxiJobActive: Bool = false
    @Published var taxiJobTitle: String = ""

    @Published var playerPos2D: CGPoint = CGPoint(x: -180, y: -60)
    @Published var playerYaw: Float = 0
    @Published var policePositions2D: [CGPoint] = []
    @Published var activeCheckpoint2D: CGPoint?

    var moveJoystick: CGVector = .zero
    var gasPressed: Bool = false
    var brakePressed: Bool = false
    var steerLeftPressed: Bool = false
    var steerRightPressed: Bool = false
    var isSprinting: Bool = false

    private let cameraNode = SCNNode()
    private var playerRig = HumanRig(jacketTint: nil, hairColor: UIColor(red: 0.10, green: 0.08, blue: 0.06, alpha: 1), scale: 1.04)
    private var playerNode: SCNNode { playerRig.root }
    private var punchTimer: Float = 0
    private var idleTime: Float = 0
    private let beaconNode = SCNNode()
    private let taxiBeaconNode = SCNNode()

    private var vehicles: [VehicleEntity] = []
    private var pedestrians: [PedestrianEntity] = []
    private weak var currentVehicle: VehicleEntity?
    private weak var nearestVehicle: VehicleEntity?

    private var taxiTarget: (Float, Float, Int)?
    private var lastTime: TimeInterval = 0
    private var cameraYaw: Float = 0
    private var cameraManualTimer: Float = 0
    private var walkCycle: Float = 0
    private var wantedCooldown: Float = 0
    private var sirenTimer: Float = 0
    private var toastWork: DispatchWorkItem?

    var hasSave: Bool {
        UserDefaults.standard.data(forKey: Self.saveKey) != nil
    }

    override init() {
        if let raw = UserDefaults.standard.data(forKey: Self.saveKey),
           let decoded = try? JSONDecoder().decode(CitySaveData.self, from: raw) {
            self.saveData = decoded
        } else {
            self.saveData = CitySaveData.fresh()
        }
        super.init()
        CitySoundManager.shared.isEnabled = saveData.soundEnabled
        setupScene()
    }

    func persist() {
        if let data = try? JSONEncoder().encode(saveData) {
            UserDefaults.standard.set(data, forKey: Self.saveKey)
        }
    }

    func startNewGame() {
        saveData = CitySaveData.fresh()
        persist()
        resetWorldEntities()
        isInMainMenu = false
        isPaused = false
        showToast("Добро пожаловать в Москву! Рядом Kia K5 и BMW M5.")
    }

    func continueGame() {
        resetWorldEntities()
        isInMainMenu = false
        isPaused = false
    }

    func toggleSound() {
        saveData.soundEnabled.toggle()
        CitySoundManager.shared.isEnabled = saveData.soundEnabled
        persist()
    }

    func rotateCamera(deltaX: Float) {
        cameraYaw -= deltaX * 0.008
        cameraManualTimer = 2.0
    }

    func showToast(_ msg: String) {
        toastWork?.cancel()
        DispatchQueue.main.async {
            self.toastMessage = msg
        }
        let item = DispatchWorkItem { [weak self] in
            self?.toastMessage = nil
        }
        toastWork = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0, execute: item)
    }

    // MARK: - Tuning API
    func tuning(for kind: VehicleKind) -> VehicleTuning {
        saveData.tunings[kind.rawValue] ?? VehicleTuning()
    }

    func applyTuningUpdate(for kind: VehicleKind, cost: Int, update: (inout VehicleTuning) -> Void) {
        guard saveData.money >= cost else {
            showToast("Недостаточно рублей! Заработайте в такси или миссиях.")
            return
        }
        var t = tuning(for: kind)
        update(&t)
        saveData.money -= cost
        saveData.tunings[kind.rawValue] = t
        persist()

        for v in vehicles where v.kind == kind {
            v.applyTuning(t)
        }
        CitySoundManager.shared.play(.cash)
        CitySoundManager.shared.haptic(.medium)
    }

    // MARK: - Scene Setup
    private func setupScene() {
        if let skyPath = Bundle.main.path(forResource: "env_sky", ofType: "png"),
           let skyImg = UIImage(contentsOfFile: skyPath) {
            scene.background.contents = skyImg
            scene.lightingEnvironment.contents = skyImg
            scene.lightingEnvironment.intensity = 1.45
        } else {
            scene.background.contents = UIColor(red: 0.14, green: 0.12, blue: 0.24, alpha: 1)
        }
        scene.fogColor = UIColor(red: 0.16, green: 0.14, blue: 0.26, alpha: 1)
        scene.fogStartDistance = 170
        scene.fogEndDistance = 420

        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.color = UIColor(red: 1.0, green: 0.88, blue: 0.72, alpha: 1)
        sun.light?.intensity = 1100
        sun.light?.castsShadow = false
        sun.eulerAngles = SCNVector3(-Float.pi / 3.2, Float.pi / 4, 0)
        scene.rootNode.addChildNode(sun)

        let amb = SCNNode()
        amb.light = SCNLight()
        amb.light?.type = .ambient
        amb.light?.color = UIColor(red: 0.45, green: 0.50, blue: 0.68, alpha: 1)
        amb.light?.intensity = 550
        scene.rootNode.addChildNode(amb)

        mapBuilder.buildCity(into: scene.rootNode)
        buildPlayer()
        buildBeacons()
        setupCamera()
        resetWorldEntities()
    }

    private func setupCamera() {
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.zNear = 0.5
        cameraNode.camera?.zFar = 550
        cameraNode.camera?.fieldOfView = 62
        scene.rootNode.addChildNode(cameraNode)
    }

    private func buildPlayer() {
        playerNode.position = SCNVector3(-130, 0, -70)
        scene.rootNode.addChildNode(playerNode)
    }

    private func buildBeacons() {
        let beam = SCNCylinder(radius: 2.2, height: 85)
        let bMat = SCNMaterial()
        bMat.diffuse.contents = UIColor.cyan.withAlphaComponent(0.28)
        bMat.emission.contents = UIColor.cyan.withAlphaComponent(0.55)
        beam.materials = [bMat]
        let beamNode = SCNNode(geometry: beam)
        beamNode.position = SCNVector3(0, 42.5, 0)
        beaconNode.addChildNode(beamNode)
        scene.rootNode.addChildNode(beaconNode)

        let tBeam = SCNCylinder(radius: 2.0, height: 75)
        let tMat = SCNMaterial()
        tMat.diffuse.contents = UIColor.systemYellow.withAlphaComponent(0.32)
        tMat.emission.contents = UIColor.systemYellow.withAlphaComponent(0.65)
        tBeam.materials = [tMat]
        let tBeamNode = SCNNode(geometry: tBeam)
        tBeamNode.position = SCNVector3(0, 37.5, 0)
        taxiBeaconNode.addChildNode(tBeamNode)
        taxiBeaconNode.isHidden = true
        scene.rootNode.addChildNode(taxiBeaconNode)

        updateBeaconPosition()
    }

    private func resetWorldEntities() {
        vehicles.forEach { $0.node.removeFromParentNode() }
        vehicles.removeAll()
        pedestrians.forEach { $0.node.removeFromParentNode() }
        pedestrians.removeAll()

        currentVehicle = nil
        currentVehicleKind = nil
        isDriving = false
        wantedLevel = 0
        isTaxiJobActive = false
        taxiTarget = nil
        taxiBeaconNode.isHidden = true
        playerNode.isHidden = false
        playerNode.position = SCNVector3(-130, 0, -70)
        playerYaw = 0
        cameraYaw = 0
        cameraManualTimer = 0

        // Parked starter cars right next to the player
        let parkedSpawns: [(VehicleKind, Float, Float, Float)] = [
            (.kiaK5, -130, -60, 0),
            (.bmwM5, -136, -64, Float.pi / 4),
            (.mercedes, 36, -36, 0)
        ]
        for (kind, x, z, yaw) in parkedSpawns {
            let v = VehicleEntity(kind: kind, position: SCNVector3(x, 0, z), yaw: yaw, tuning: tuning(for: kind))
            v.isAI = false
            scene.rootNode.addChildNode(v.node)
            vehicles.append(v)
        }

        // Active street traffic on avenues (right-hand lane offset +4.5m)
        let trafficKinds: [VehicleKind] = [
            .kiaK5, .hyundai, .toyotaCamry, .bmwM5, .mercedes,
            .changan, .haval, .chery, .geely, .opel
        ]
        let laneOff: Float = 4.5
        var trafficSpawns: [(VehicleKind, Float, Float, Float)] = []

        // Horizontal roads (roadZs)
        for (zi, rz) in MoscowMapBuilder.roadZs.enumerated() {
            let xs: [Float] = [-190, -60, 60, 190]
            for (xi, x) in xs.enumerated() {
                let dirRight = ((xi + zi) % 2 == 0)
                let yaw: Float = dirRight ? Float.pi / 2 : -Float.pi / 2
                let zPos = rz + (dirRight ? laneOff : -laneOff)
                let kind = trafficKinds[(xi + zi * 3) % trafficKinds.count]
                trafficSpawns.append((kind, x, zPos, yaw))
            }
        }
        // Vertical avenues (roadXs)
        for (xi, rx) in MoscowMapBuilder.roadXs.enumerated() {
            let zs: [Float] = [-200, -120, -40, 195]
            for (zi, z) in zs.enumerated() {
                let dirDown = ((xi + zi) % 2 == 0)
                let yaw: Float = dirDown ? 0 : Float.pi
                let xPos = rx + (dirDown ? -laneOff : laneOff)
                let kind = trafficKinds[(xi * 2 + zi + 4) % trafficKinds.count]
                trafficSpawns.append((kind, xPos, z, yaw))
            }
        }
        // Police patrols
        trafficSpawns.append((.police, -120 - laneOff, -120, 0))
        trafficSpawns.append((.police, 0 + laneOff, -80 + laneOff, Float.pi / 2))
        trafficSpawns.append((.police, 120 + laneOff, -120, Float.pi))
        trafficSpawns.append((.police, -120 + laneOff, 160 + laneOff, Float.pi / 2))

        for (kind, x, z, yaw) in trafficSpawns {
            let v = VehicleEntity(kind: kind, position: SCNVector3(x, 0, z), yaw: yaw, tuning: tuning(for: kind))
            v.isAI = true
            scene.rootNode.addChildNode(v.node)
            vehicles.append(v)
        }

        // Pedestrians along sidewalks & plazas
        let pedSpots: [(Float, Float)] = [
            (-132, -55), (-132, -95), (-108, -68), (-108, -110), (-108, -20),
            (-12, -68), (-12, -148), (12, -68), (12, -148),
            (32, -32), (54, -22), (42, -52), (68, -42),
            (108, -68), (108, -148), (132, -68), (132, -120),
            (155, 175), (195, 175), (170, 210), (-165, 185), (-195, 185),
            (-108, 12), (108, 12), (-228, -40), (228, -40),
            (-132, 130), (-108, 130), (108, 130), (132, 130),
            (-60, -148), (60, -148), (-60, 148), (60, 148)
        ]
        let shirtColors: [UIColor] = [.systemRed, .systemTeal, .systemYellow, .systemPurple, .systemOrange, .white]
        for (idx, (px, pz)) in pedSpots.enumerated() {
            let ped = PedestrianEntity(
                position: SCNVector3(px, 0, pz),
                yaw: Float(idx) * 0.9,
                shirtColor: shirtColors[idx % shirtColors.count]
            )
            scene.rootNode.addChildNode(ped.node)
            pedestrians.append(ped)
        }

        updateBeaconPosition()
    }

    // MARK: - Actions
    func toggleEnterExitVehicle() {
        if isDriving, let car = currentVehicle {
            isDriving = false
            car.speed = 0
            car.isAI = false
            let exitOffset = SCNVector3(
                car.node.position.x - cos(car.yaw) * 2.8,
                0,
                car.node.position.z + sin(car.yaw) * 2.8
            )
            playerNode.position = mapBuilder.canMoveTo(x: exitOffset.x, z: exitOffset.z, radius: 0.6)
                ? exitOffset : car.node.position
            playerNode.isHidden = false
            currentVehicle = nil
            currentVehicleKind = nil
            currentVehicleName = ""
            speedKmh = 0
            CitySoundManager.shared.play(.door)
            CitySoundManager.shared.haptic(.light)
        } else if let target = nearestVehicle {
            currentVehicle = target
            target.isAI = false
            isDriving = true
            currentVehicleKind = target.kind
            currentVehicleName = target.kind.displayName
            playerNode.isHidden = true
            CitySoundManager.shared.play(.door)
            CitySoundManager.shared.haptic(.medium)
            if target.kind == .police {
                raiseWantedLevel()
            }
            showToast("Вы за рулём: \(target.kind.displayName)")
        }
    }

    func toggleTaxiJob() {
        if isTaxiJobActive {
            isTaxiJobActive = false
            taxiJobTitle = ""
            taxiTarget = nil
            taxiBeaconNode.isHidden = true
            showToast("Смена такси завершена")
            return
        }

        let destinations: [(String, Float, Float, Int)] = [
            ("Кремль → Москва-Сити", -185, -50, 2400),
            ("Сити → Парк Горького", 150, 170, 3200),
            ("Тверская → МГУ", -165, 195, 3500),
            ("МГУ → Красная площадь", 42, -30, 2800)
        ]
        let pick = destinations.randomElement()!
        taxiTarget = (pick.1, pick.2, pick.3)
        taxiJobTitle = pick.0
        isTaxiJobActive = true
        taxiBeaconNode.position = SCNVector3(pick.1, 0, pick.2)
        taxiBeaconNode.isHidden = false
        CitySoundManager.shared.play(.cash)
        showToast("Заказ такси: \(pick.0) (+\(pick.3) ₽)")
    }

    func performAttackOrHonk() {
        if isDriving {
            CitySoundManager.shared.play(.siren)
            CitySoundManager.shared.haptic(.light)
        } else {
            punchTimer = 0.28
            CitySoundManager.shared.play(.punch)
            CitySoundManager.shared.haptic(.medium)
            if let v = nearestVehicle, v.kind == .police {
                raiseWantedLevel()
            }
            for ped in pedestrians where !ped.isKnocked {
                let d = hypot(ped.node.position.x - playerNode.position.x, ped.node.position.z - playerNode.position.z)
                if d < 2.8 {
                    ped.isKnocked = true
                    ped.respawnTimer = 15.0
                    ped.node.isHidden = true
                    raiseWantedLevel()
                    break
                }
            }
        }
    }

    func selectMission(_ mission: MissionID) {
        saveData.activeMissionID = mission.rawValue
        saveData.activeCheckpointIndex = 0
        persist()
        updateBeaconPosition()
        showMissions = false
        showToast("Миссия выбрана: «\(mission.title)»")
    }

    private func raiseWantedLevel() {
        if wantedLevel < 5 {
            wantedLevel += 1
            wantedCooldown = 14.0
            CitySoundManager.shared.play(.siren)
            showToast("Розыск ДПС: \(wantedLevel) ★")
        } else {
            wantedCooldown = 14.0
        }
    }

    private func updateBeaconPosition() {
        guard let mid = saveData.activeMissionID, let mission = MissionID(rawValue: mid) else {
            beaconNode.isHidden = true
            DispatchQueue.main.async { self.activeCheckpoint2D = nil }
            return
        }
        let cps = mission.checkpoints
        let idx = min(saveData.activeCheckpointIndex, cps.count - 1)
        let pt = cps[idx]
        beaconNode.isHidden = false
        beaconNode.position = SCNVector3(pt.0, 0, pt.1)
        DispatchQueue.main.async {
            self.activeCheckpoint2D = CGPoint(x: CGFloat(pt.0), y: CGFloat(pt.1))
        }
    }

    // MARK: - Frame Update
    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        if lastTime == 0 { lastTime = time }
        let dt = Float(min(0.05, time - lastTime))
        lastTime = time

        guard !isInMainMenu, !isPaused, !showTuning else { return }

        if isDriving, let car = currentVehicle {
            updateDriving(car: car, dt: dt)
        } else {
            updateOnFoot(dt: dt)
        }

        updatePedestrians(dt: dt)
        updateVehiclesAI(dt: dt, time: time)
        updateWantedSystem(dt)
        checkMissionCheckpoint()
        checkTaxiCheckpoint()
        updateCamera(dt: dt)
        syncHUDState()
    }

    private func updateOnFoot(dt: Float) {
        idleTime += dt
        if punchTimer > 0 { punchTimer -= dt }

        let j = moveJoystick
        let len = hypot(Float(j.dx), Float(j.dy))
        if len > 0.08 {
            let speed: Float = isSprinting ? 14.5 : 8.5
            let fwdX = sin(cameraYaw)
            let fwdZ = cos(cameraYaw)
            let rightX = -cos(cameraYaw)
            let rightZ = sin(cameraYaw)

            let rawX = fwdX * Float(j.dy) + rightX * Float(j.dx)
            let rawZ = fwdZ * Float(j.dy) + rightZ * Float(j.dx)
            let norm = max(0.001, hypot(rawX, rawZ))

            let dx = (rawX / norm) * speed * min(1.0, len) * dt
            let dz = (rawZ / norm) * speed * min(1.0, len) * dt

            let tryX = playerNode.position.x + dx
            if mapBuilder.canMoveTo(x: tryX, z: playerNode.position.z, radius: 0.6) {
                playerNode.position.x = tryX
            }
            let tryZ = playerNode.position.z + dz
            if mapBuilder.canMoveTo(x: playerNode.position.x, z: tryZ, radius: 0.6) {
                playerNode.position.z = tryZ
            }

            let targetYaw = atan2(rawX, rawZ)
            var diff = targetYaw - playerYaw
            while diff > .pi { diff -= .pi * 2 }
            while diff < -.pi { diff += .pi * 2 }
            playerYaw += diff * min(1.0, dt * 14.0)
            playerNode.eulerAngles.y = playerYaw

            walkCycle += dt * (isSprinting ? 14.5 : 9.5)
            let swingAmp: Float = isSprinting ? 0.72 : 0.52
            playerRig.leftLeg.eulerAngles.x = sin(walkCycle) * swingAmp
            playerRig.rightLeg.eulerAngles.x = -sin(walkCycle) * swingAmp
            playerRig.leftArm.eulerAngles.x = -sin(walkCycle) * (swingAmp * 0.85)
            if punchTimer <= 0 {
                playerRig.rightArm.eulerAngles.x = sin(walkCycle) * (swingAmp * 0.85)
            }
            playerRig.bodyPivot.position.y = 0.84 + abs(sin(walkCycle)) * 0.045
            playerRig.bodyPivot.eulerAngles.x = isSprinting ? 0.14 : 0.05
        } else {
            // Smooth idle breathing & relaxed arms
            playerRig.leftLeg.eulerAngles.x *= max(0, 1.0 - dt * 12)
            playerRig.rightLeg.eulerAngles.x *= max(0, 1.0 - dt * 12)
            playerRig.leftArm.eulerAngles.x = sin(idleTime * 2.2) * 0.05
            if punchTimer <= 0 {
                playerRig.rightArm.eulerAngles.x = -sin(idleTime * 2.2) * 0.05
            }
            playerRig.bodyPivot.position.y = 0.84 + sin(idleTime * 2.6) * 0.014
            playerRig.bodyPivot.eulerAngles.x *= max(0, 1.0 - dt * 10)
        }

        // Punch animation override
        if punchTimer > 0 {
            let p = sin((punchTimer / 0.28) * .pi)
            playerRig.rightArm.eulerAngles.x = -1.55 * p
            playerRig.bodyPivot.eulerAngles.y = -0.35 * p
        } else {
            playerRig.bodyPivot.eulerAngles.y *= max(0, 1.0 - dt * 12)
        }

        var best: VehicleEntity?
        var bestDist: Float = 7.5
        for v in vehicles {
            let d = hypot(v.node.position.x - playerNode.position.x, v.node.position.z - playerNode.position.z)
            if d < bestDist {
                bestDist = d
                best = v
            }
        }
        nearestVehicle = best
    }

    private func updateDriving(car: VehicleEntity, dt: Float) {
        let t = tuning(for: car.kind)
        let engMult: Float = 1.0 + Float(t.engineLevel - 1) * 0.15 + (t.hasTurbo ? 0.20 : 0.0)
        let maxSpd = car.kind.maxSpeed * engMult
        let accel = car.kind.acceleration * engMult

        if gasPressed {
            car.speed = min(maxSpd, car.speed + accel * dt)
        } else if brakePressed {
            car.speed = max(-maxSpd * 0.45, car.speed - accel * 1.5 * dt)
        } else {
            car.speed *= max(0, 1.0 - dt * 2.2)
            if abs(car.speed) < 0.3 { car.speed = 0 }
        }

        if abs(car.speed) > 0.25 {
            let turnSign: Float = (car.speed >= 0) ? 1.0 : -1.0
            let turnRate: Float = 2.4 * min(1.0, max(0.35, abs(car.speed) / 9.0))
            if steerLeftPressed { car.yaw += turnRate * dt * turnSign }
            if steerRightPressed { car.yaw -= turnRate * dt * turnSign }
        }

        car.node.eulerAngles.y = car.yaw
        let dx = sin(car.yaw) * car.speed * dt
        let dz = cos(car.yaw) * car.speed * dt

        let nextX = car.node.position.x + dx
        let nextZ = car.node.position.z + dz

        var crashed = false
        if mapBuilder.canMoveTo(x: nextX, z: car.node.position.z, radius: 1.9) {
            car.node.position.x = nextX
        } else {
            crashed = true
        }
        if mapBuilder.canMoveTo(x: car.node.position.x, z: nextZ, radius: 1.9) {
            car.node.position.z = nextZ
        } else {
            crashed = true
        }

        if crashed && abs(car.speed) > 12 {
            car.speed *= -0.3
            CitySoundManager.shared.play(.crash)
            CitySoundManager.shared.haptic(.heavy)
        }

        playerNode.position = car.node.position
        playerYaw = car.yaw

        if cameraManualTimer <= 0 {
            var diff = car.yaw - cameraYaw
            while diff > .pi { diff -= .pi * 2 }
            while diff < -.pi { diff += .pi * 2 }
            cameraYaw += diff * min(1.0, dt * 4.5)
        }
    }

    private func updatePedestrians(dt: Float) {
        for ped in pedestrians {
            if ped.isKnocked {
                ped.respawnTimer -= dt
                if ped.respawnTimer <= 0 {
                    ped.isKnocked = false
                    ped.node.isHidden = false
                }
                continue
            }

            let spd: Float = 2.4
            let nx = ped.node.position.x + sin(ped.yaw) * spd * dt
            let nz = ped.node.position.z + cos(ped.yaw) * spd * dt
            if mapBuilder.canMoveTo(x: nx, z: nz, radius: 0.6) {
                ped.node.position.x = nx
                ped.node.position.z = nz
            } else {
                ped.yaw += Float.pi * 0.75
                ped.node.eulerAngles.y = ped.yaw
            }

            ped.walkPhase += dt * 6.5
            ped.rig.leftLeg.eulerAngles.x = sin(ped.walkPhase) * 0.45
            ped.rig.rightLeg.eulerAngles.x = -sin(ped.walkPhase) * 0.45
            ped.rig.leftArm.eulerAngles.x = -sin(ped.walkPhase) * 0.38
            ped.rig.rightArm.eulerAngles.x = sin(ped.walkPhase) * 0.38
            ped.rig.bodyPivot.position.y = 0.84 + abs(sin(ped.walkPhase)) * 0.03

            if isDriving, let car = currentVehicle, abs(car.speed) > 6 {
                let d = hypot(ped.node.position.x - car.node.position.x, ped.node.position.z - car.node.position.z)
                if d < 2.5 {
                    ped.isKnocked = true
                    ped.respawnTimer = 18.0
                    ped.node.isHidden = true
                    CitySoundManager.shared.play(.crash)
                    raiseWantedLevel()
                }
            }
        }
    }

    private func updateVehiclesAI(dt: Float, time: TimeInterval) {
        var policeCoords: [CGPoint] = []
        let flashPhase = Int(time * 6) % 2 == 0

        for v in vehicles {
            if v.kind == .police {
                v.lightbarRed?.isHidden = (wantedLevel == 0) ? true : !flashPhase
                v.lightbarBlue?.isHidden = (wantedLevel == 0) ? true : flashPhase
                policeCoords.append(CGPoint(x: CGFloat(v.node.position.x), y: CGFloat(v.node.position.z)))
            }

            guard v.isAI else { continue }
            if v.turnCooldown > 0 { v.turnCooldown -= dt }

            if v.kind == .police && wantedLevel > 0 {
                let dx = playerNode.position.x - v.node.position.x
                let dz = playerNode.position.z - v.node.position.z
                let dist = hypot(dx, dz)
                v.yaw = atan2(dx, dz)
                v.node.eulerAngles.y = v.yaw
                let spd: Float = (dist > 8) ? 26.0 : 0
                let nx = v.node.position.x + sin(v.yaw) * spd * dt
                let nz = v.node.position.z + cos(v.yaw) * spd * dt
                if mapBuilder.canMoveTo(x: nx, z: nz, radius: 1.9) {
                    v.node.position.x = nx
                    v.node.position.z = nz
                }
            } else {
                // Check forward clearance from other vehicles so traffic yields instead of overlapping
                let fwdX = sin(v.yaw)
                let fwdZ = cos(v.yaw)
                var blockedAhead = false
                for other in vehicles where other.id != v.id {
                    let ox = other.node.position.x - v.node.position.x
                    let oz = other.node.position.z - v.node.position.z
                    let dist = hypot(ox, oz)
                    if dist < 9.5 && dist > 0.1 {
                        let dot = (ox * fwdX + oz * fwdZ) / dist
                        if dot > 0.72 {
                            blockedAhead = true
                            break
                        }
                    }
                }

                let spd: Float = blockedAhead ? 0.0 : 15.0
                if spd > 0 {
                    let nx = v.node.position.x + fwdX * spd * dt
                    let nz = v.node.position.z + fwdZ * spd * dt

                    if abs(nx) > 275 || abs(nz) > 275 {
                        v.yaw += Float.pi
                        v.node.eulerAngles.y = v.yaw
                        v.turnCooldown = 2.0
                    } else if mapBuilder.canMoveTo(x: nx, z: nz, radius: 1.8) {
                        v.node.position.x = nx
                        v.node.position.z = nz
                    } else {
                        v.yaw += Float.pi / 2
                        v.node.eulerAngles.y = v.yaw
                        v.turnCooldown = 1.5
                    }

                    // Intersection turning logic
                    if v.turnCooldown <= 0 {
                        let nearX = MoscowMapBuilder.roadXs.first { abs(v.node.position.x - $0) < 5.5 }
                        let nearZ = MoscowMapBuilder.roadZs.first { abs(v.node.position.z - $0) < 5.5 }
                        if nearX != nil && nearZ != nil {
                            let roll = Int.random(in: 0..<10)
                            if roll < 2 {
                                v.yaw += Float.pi / 2
                                v.node.eulerAngles.y = v.yaw
                            } else if roll < 4 {
                                v.yaw -= Float.pi / 2
                                v.node.eulerAngles.y = v.yaw
                            }
                            v.turnCooldown = 3.0
                        }
                    }
                }
            }

            if isDriving, let pCar = currentVehicle, pCar.id != v.id {
                let d = hypot(v.node.position.x - pCar.node.position.x, v.node.position.z - pCar.node.position.z)
                if d < 3.6 && abs(pCar.speed) > 15 {
                    pCar.speed *= 0.5
                    CitySoundManager.shared.play(.crash)
                    if v.kind == .police {
                        raiseWantedLevel()
                    }
                }
            }
        }

        DispatchQueue.main.async {
            self.policePositions2D = policeCoords
        }
    }

    private func updateWantedSystem(_ dt: Float) {
        guard wantedLevel > 0 else { return }
        sirenTimer -= dt
        if sirenTimer <= 0 {
            sirenTimer = 2.4
            CitySoundManager.shared.play(.siren)
        }
        wantedCooldown -= dt
        if wantedCooldown <= 0 {
            DispatchQueue.main.async {
                self.wantedLevel = 0
                self.showToast("Вы оторвались от погони ДПС!")
            }
        }
    }

    private func checkMissionCheckpoint() {
        guard let mid = saveData.activeMissionID, let mission = MissionID(rawValue: mid) else { return }
        let cps = mission.checkpoints
        let idx = saveData.activeCheckpointIndex
        guard idx < cps.count else { return }
        let target = cps[idx]
        let dist = hypot(playerNode.position.x - target.0, playerNode.position.z - target.1)
        if dist < 9.0 {
            if idx + 1 < cps.count {
                DispatchQueue.main.async {
                    self.saveData.activeCheckpointIndex += 1
                    self.persist()
                    self.updateBeaconPosition()
                    CitySoundManager.shared.play(.cash)
                    self.showToast("Точка пройдена! Езжайте к следующему маяку.")
                }
            } else {
                DispatchQueue.main.async {
                    self.saveData.completedMissions.insert(mission.rawValue)
                    self.saveData.money += mission.rewardMoney
                    let next = MissionID.allCases.first { !self.saveData.completedMissions.contains($0.rawValue) }
                    self.saveData.activeMissionID = next?.rawValue
                    self.saveData.activeCheckpointIndex = 0
                    self.persist()
                    self.updateBeaconPosition()
                    CitySoundManager.shared.play(.mission)
                    self.showToast("Миссия «\(mission.title)» выполнена! +\(mission.rewardMoney) ₽")
                }
            }
        }
    }

    private func checkTaxiCheckpoint() {
        guard isTaxiJobActive, let target = taxiTarget else { return }
        let dist = hypot(playerNode.position.x - target.0, playerNode.position.z - target.1)
        if dist < 10.0 {
            let reward = target.2
            DispatchQueue.main.async {
                self.saveData.money += reward
                self.persist()
                self.isTaxiJobActive = false
                self.taxiJobTitle = ""
                self.taxiTarget = nil
                self.taxiBeaconNode.isHidden = true
                CitySoundManager.shared.play(.mission)
                self.showToast("Пассажир доставлен! +\(reward) ₽")
            }
        }
    }

    private func updateCamera(dt: Float) {
        if cameraManualTimer > 0 { cameraManualTimer -= dt }
        let targetPos = isDriving ? (currentVehicle?.node.position ?? playerNode.position) : playerNode.position
        let dist: Float = isDriving ? (14.5 + abs(currentVehicle?.speed ?? 0) * 0.14) : 10.5
        let height: Float = isDriving ? 6.8 : 5.2

        let desiredCam = SCNVector3(
            targetPos.x - sin(cameraYaw) * dist,
            targetPos.y + height,
            targetPos.z - cos(cameraYaw) * dist
        )

        let lerp = min(1.0, dt * 6.5)
        cameraNode.position.x += (desiredCam.x - cameraNode.position.x) * lerp
        cameraNode.position.y += (desiredCam.y - cameraNode.position.y) * lerp
        cameraNode.position.z += (desiredCam.z - cameraNode.position.z) * lerp

        let lookTarget = SCNVector3(targetPos.x, targetPos.y + 1.6, targetPos.z)
        cameraNode.look(at: lookTarget)
    }

    private func syncHUDState() {
        let px = playerNode.position.x
        let pz = playerNode.position.z
        let dist = MoscowDistrict.at(x: px, z: pz)
        let kmh = isDriving ? Int(abs(currentVehicle?.speed ?? 0) * 3.2) : 0
        let canEnter = !isDriving && (nearestVehicle != nil)
        let vName = nearestVehicle?.kind.displayName ?? ""

        DispatchQueue.main.async {
            self.playerPos2D = CGPoint(x: CGFloat(px), y: CGFloat(pz))
            if self.currentDistrict != dist { self.currentDistrict = dist }
            if self.speedKmh != kmh { self.speedKmh = kmh }
            if self.canEnterVehicle != canEnter { self.canEnterVehicle = canEnter }
            if self.nearbyVehicleName != vName { self.nearbyVehicleName = vName }
        }
    }
}
