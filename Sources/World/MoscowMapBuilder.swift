import Foundation
import SceneKit
import UIKit

final class MoscowMapBuilder {
    static let worldHalfExtent: Float = 300.0
    static let roadXs: [Float] = [-240, -120, 0, 120, 240]
    static let roadZs: [Float] = [-240, -160, -80, 0, 160, 240]
    static let riverZMin: Float = 55
    static let riverZMax: Float = 105

    private(set) var obstacles: [CityObstacle] = []

    private func texturedMaterial(
        named name: String,
        fallbackColor: UIColor,
        repeatX: Float = 1,
        repeatY: Float = 1,
        emissionIntensity: CGFloat = 0
    ) -> SCNMaterial {
        let mat = SCNMaterial()
        if let path = Bundle.main.path(forResource: name, ofType: "png"),
           let img = UIImage(contentsOfFile: path) {
            mat.diffuse.contents = img
            mat.diffuse.wrapS = .repeat
            mat.diffuse.wrapT = .repeat
            mat.diffuse.contentsTransform = SCNMatrix4MakeScale(repeatX, repeatY, 1)
            if emissionIntensity > 0 {
                mat.emission.contents = img
                mat.emission.wrapS = .repeat
                mat.emission.wrapT = .repeat
                mat.emission.contentsTransform = SCNMatrix4MakeScale(repeatX, repeatY, 1)
                mat.emission.intensity = emissionIntensity
            }
        } else {
            mat.diffuse.contents = fallbackColor
        }
        return mat
    }

    func buildCity(into root: SCNNode) {
        obstacles.removeAll()

        // 1. Ground Base
        let groundGeo = SCNFloor()
        groundGeo.reflectivity = 0.14
        let groundMat = texturedMaterial(
            named: "sidewalk_cobble",
            fallbackColor: UIColor(red: 0.16, green: 0.17, blue: 0.20, alpha: 1),
            repeatX: 40,
            repeatY: 40
        )
        groundGeo.materials = [groundMat]
        let groundNode = SCNNode(geometry: groundGeo)
        root.addChildNode(groundNode)

        // 2. Moscow River (z = 55..105)
        let riverGeo = SCNBox(width: 700, height: 0.6, length: 50, chamferRadius: 0)
        let riverMat = texturedMaterial(
            named: "water_river",
            fallbackColor: UIColor(red: 0.06, green: 0.24, blue: 0.45, alpha: 0.92),
            repeatX: 18,
            repeatY: 2
        )
        riverMat.lightingModel = .physicallyBased
        riverMat.roughness.contents = 0.12
        riverMat.metalness.contents = 0.25
        riverGeo.materials = [riverMat]
        let riverNode = SCNNode(geometry: riverGeo)
        riverNode.position = SCNVector3(0, -0.25, 80)
        let flow = SCNAction.customAction(duration: 12.0) { _, elapsed in
            let shift = Float(elapsed / 12.0)
            let scale = SCNMatrix4MakeScale(18, 2, 1)
            riverMat.diffuse.contentsTransform = SCNMatrix4Translate(scale, shift, 0, 0)
        }
        riverNode.runAction(SCNAction.repeatForever(flow))
        root.addChildNode(riverNode)

        obstacles.append(CityObstacle(rect: CGRect(x: -350, y: 55, width: 218, height: 50)))
        obstacles.append(CityObstacle(rect: CGRect(x: -108, y: 55, width: 216, height: 50)))
        obstacles.append(CityObstacle(rect: CGRect(x: 132, y: 55, width: 218, height: 50)))

        // 3. Roads & Bridges
        buildRoads(into: root)

        let bridgeMat = texturedMaterial(
            named: "bridge_deck",
            fallbackColor: UIColor(red: 0.26, green: 0.27, blue: 0.30, alpha: 1),
            repeatX: 1,
            repeatY: 3
        )
        for bx in [-120, 120] as [Float] {
            let bridge = SCNBox(width: 24, height: 1.2, length: 54, chamferRadius: 0)
            bridge.materials = [bridgeMat]
            let bNode = SCNNode(geometry: bridge)
            bNode.position = SCNVector3(bx, 0.3, 80)
            root.addChildNode(bNode)

            for side in [-11.5, 11.5] as [Float] {
                let rail = SCNBox(width: 1.0, height: 1.8, length: 54, chamferRadius: 0)
                let rMat = SCNMaterial()
                rMat.diffuse.contents = UIColor(red: 0.72, green: 0.62, blue: 0.45, alpha: 1)
                rail.materials = [rMat]
                let rNode = SCNNode(geometry: rail)
                rNode.position = SCNVector3(bx + side, 1.2, 80)
                root.addChildNode(rNode)
            }
        }

        // 4. Landmarks
        buildKremlinAndRedSquare(into: root)
        buildMoscowCity(into: root)
        buildMSUTower(into: root)
        buildGorkyPark(into: root)
        buildCityBlocks(into: root)
    }

    private func buildRoads(into root: SCNNode) {
        let roadMatH = texturedMaterial(
            named: "asphalt",
            fallbackColor: UIColor(red: 0.10, green: 0.10, blue: 0.12, alpha: 1),
            repeatX: 28,
            repeatY: 1
        )
        let roadMatV = texturedMaterial(
            named: "asphalt",
            fallbackColor: UIColor(red: 0.10, green: 0.10, blue: 0.12, alpha: 1),
            repeatX: 1,
            repeatY: 28
        )
        let lineMat = SCNMaterial()
        lineMat.diffuse.contents = UIColor(white: 0.92, alpha: 0.85)

        for z in Self.roadZs {
            let road = SCNBox(width: 640, height: 0.08, length: 18, chamferRadius: 0)
            road.materials = [roadMatH]
            let node = SCNNode(geometry: road)
            node.position = SCNVector3(0, 0.02, z)
            root.addChildNode(node)

            for x in stride(from: -290, through: 290, by: 24) {
                let dash = SCNBox(width: 10, height: 0.1, length: 0.5, chamferRadius: 0)
                dash.materials = [lineMat]
                let dNode = SCNNode(geometry: dash)
                dNode.position = SCNVector3(Float(x), 0.03, z)
                root.addChildNode(dNode)
            }
        }

        for x in Self.roadXs {
            let road = SCNBox(width: 18, height: 0.08, length: 640, chamferRadius: 0)
            road.materials = [roadMatV]
            let node = SCNNode(geometry: road)
            node.position = SCNVector3(x, 0.02, 0)
            root.addChildNode(node)
        }
    }

    private func buildKremlinAndRedSquare(into root: SCNNode) {
        let plazaMat = texturedMaterial(
            named: "sidewalk_cobble",
            fallbackColor: UIColor(red: 0.34, green: 0.30, blue: 0.28, alpha: 1),
            repeatX: 5,
            repeatY: 5
        )
        let plaza = SCNBox(width: 66, height: 0.14, length: 66, chamferRadius: 0)
        plaza.materials = [plazaMat]
        let pNode = SCNNode(geometry: plaza)
        pNode.position = SCNVector3(48, 0.04, -36)
        root.addChildNode(pNode)

        let brickWallMat = texturedMaterial(
            named: "kremlin_brick",
            fallbackColor: UIColor(red: 0.62, green: 0.17, blue: 0.16, alpha: 1),
            repeatX: 6,
            repeatY: 2
        )
        addBuilding(into: root, x: 90, z: -36, width: 12, height: 12, length: 64, material: brickWallMat, hasCollision: true)

        let towerMat = texturedMaterial(
            named: "kremlin_brick",
            fallbackColor: UIColor(red: 0.62, green: 0.17, blue: 0.16, alpha: 1),
            repeatX: 2,
            repeatY: 5
        )
        addBuilding(into: root, x: 84, z: -36, width: 10, height: 34, length: 10, material: towerMat, hasCollision: false)

        let roof = SCNPyramid(width: 10, height: 14, length: 10)
        let roofMat = SCNMaterial()
        roofMat.diffuse.contents = UIColor(red: 0.10, green: 0.42, blue: 0.26, alpha: 1)
        roof.materials = [roofMat]
        let roofNode = SCNNode(geometry: roof)
        roofNode.position = SCNVector3(84, 34, -36)
        root.addChildNode(roofNode)

        let star = SCNSphere(radius: 2.2)
        let starMat = SCNMaterial()
        starMat.diffuse.contents = UIColor.red
        starMat.emission.contents = UIColor(red: 1.0, green: 0.15, blue: 0.15, alpha: 1)
        star.materials = [starMat]
        let starNode = SCNNode(geometry: star)
        starNode.position = SCNVector3(84, 50, -36)
        root.addChildNode(starNode)

        let domeColors: [UIColor] = [.systemRed, .systemBlue, .systemGreen, .systemYellow, .systemOrange]
        let baseBox = SCNBox(width: 18, height: 12, length: 18, chamferRadius: 1)
        let baseMat = texturedMaterial(
            named: "msu_stone",
            fallbackColor: UIColor(red: 0.85, green: 0.82, blue: 0.76, alpha: 1),
            repeatX: 2,
            repeatY: 2
        )
        baseBox.materials = [baseMat]
        let catNode = SCNNode(geometry: baseBox)
        catNode.position = SCNVector3(52, 6, 10)
        root.addChildNode(catNode)
        obstacles.append(CityObstacle(rect: CGRect(x: 43, y: 1, width: 18, height: 18)))

        let offsets: [(Float, Float, Float)] = [(0, 18, 0), (-6, 15, -6), (6, 15, -6), (-6, 15, 6), (6, 15, 6)]
        for (idx, off) in offsets.enumerated() {
            let dome = SCNSphere(radius: idx == 0 ? 4.2 : 2.8)
            let dMat = SCNMaterial()
            dMat.diffuse.contents = domeColors[idx % domeColors.count]
            dome.materials = [dMat]
            let dNode = SCNNode(geometry: dome)
            dNode.position = SCNVector3(52 + off.0, off.1, 10 + off.2)
            root.addChildNode(dNode)
        }
    }

    private func buildMoscowCity(into root: SCNNode) {
        let towers: [(Float, Float, Float, Float)] = [
            (-185, -110, 22, 95),
            (-155, -110, 20, 78),
            (-210, -40, 24, 112),
            (-175, -40, 20, 86),
            (-150, -35, 18, 66)
        ]

        for (tx, tz, size, height) in towers {
            let glassMat = texturedMaterial(
                named: "skyscraper_glass",
                fallbackColor: UIColor(red: 0.16, green: 0.42, blue: 0.65, alpha: 1),
                repeatX: 2,
                repeatY: height / 22.0,
                emissionIntensity: 0.35
            )
            glassMat.lightingModel = .physicallyBased
            glassMat.metalness.contents = 0.65
            glassMat.roughness.contents = 0.08
            addBuilding(into: root, x: tx, z: tz, width: size, height: height, length: size, material: glassMat, hasCollision: true)

            let crown = SCNBox(width: CGFloat(size * 0.7), height: 1.5, length: CGFloat(size * 0.7), chamferRadius: 0)
            let cMat = SCNMaterial()
            cMat.emission.contents = UIColor.cyan
            crown.materials = [cMat]
            let cNode = SCNNode(geometry: crown)
            cNode.position = SCNVector3(tx, height + 0.8, tz)
            root.addChildNode(cNode)
        }
    }

    private func buildMSUTower(into root: SCNNode) {
        let stoneMat = texturedMaterial(
            named: "msu_stone",
            fallbackColor: UIColor(red: 0.78, green: 0.72, blue: 0.60, alpha: 1),
            repeatX: 3,
            repeatY: 3,
            emissionIntensity: 0.18
        )

        addBuilding(into: root, x: -180, z: 200, width: 38, height: 22, length: 30, material: stoneMat, hasCollision: true)
        addBuilding(into: root, x: -180, z: 200, width: 22, height: 48, length: 22, material: stoneMat, hasCollision: false)
        addBuilding(into: root, x: -180, z: 200, width: 12, height: 68, length: 12, material: stoneMat, hasCollision: false)

        let spire = SCNCone(topRadius: 0.2, bottomRadius: 3.5, height: 22)
        let sMat = SCNMaterial()
        sMat.diffuse.contents = UIColor.systemYellow
        sMat.emission.contents = UIColor.yellow.withAlphaComponent(0.45)
        spire.materials = [sMat]
        let sNode = SCNNode(geometry: spire)
        sNode.position = SCNVector3(-180, 79, 200)
        root.addChildNode(sNode)
    }

    private func buildGorkyPark(into root: SCNNode) {
        let lawnMat = texturedMaterial(
            named: "park_grass",
            fallbackColor: UIColor(red: 0.14, green: 0.42, blue: 0.18, alpha: 1),
            repeatX: 8,
            repeatY: 8
        )
        let lawn = SCNBox(width: 88, height: 0.14, length: 88, chamferRadius: 0)
        lawn.materials = [lawnMat]
        let lNode = SCNNode(geometry: lawn)
        lNode.position = SCNVector3(180, 0.04, 190)
        root.addChildNode(lNode)

        let rim = SCNCylinder(radius: 9, height: 1.5)
        let rMat = SCNMaterial()
        rMat.diffuse.contents = UIColor(white: 0.75, alpha: 1)
        rim.materials = [rMat]
        let rNode = SCNNode(geometry: rim)
        rNode.position = SCNVector3(180, 0.75, 190)
        root.addChildNode(rNode)

        let water = SCNCylinder(radius: 7.5, height: 1.7)
        let wMat = texturedMaterial(
            named: "water_river",
            fallbackColor: UIColor.cyan,
            repeatX: 2,
            repeatY: 2,
            emissionIntensity: 0.35
        )
        water.materials = [wMat]
        let wNode = SCNNode(geometry: water)
        wNode.position = SCNVector3(180, 0.85, 190)
        root.addChildNode(wNode)
        obstacles.append(CityObstacle(rect: CGRect(x: 171, y: 181, width: 18, height: 18)))

        let trunkMat = SCNMaterial()
        trunkMat.diffuse.contents = UIColor(red: 0.36, green: 0.22, blue: 0.12, alpha: 1)
        let leafMat = texturedMaterial(
            named: "park_grass",
            fallbackColor: UIColor(red: 0.12, green: 0.52, blue: 0.22, alpha: 1),
            repeatX: 2,
            repeatY: 2
        )

        for (tx, tz) in [(148, 160), (210, 160), (148, 220), (210, 220), (160, 190), (200, 190)] as [(Float, Float)] {
            let trunk = SCNCylinder(radius: 1.0, height: 6)
            trunk.materials = [trunkMat]
            let tNode = SCNNode(geometry: trunk)
            tNode.position = SCNVector3(tx, 3, tz)
            root.addChildNode(tNode)

            let crown = SCNSphere(radius: 4.5)
            crown.materials = [leafMat]
            let cNode = SCNNode(geometry: crown)
            cNode.position = SCNVector3(tx, 7.5, tz)
            root.addChildNode(cNode)
        }
    }

    private func buildCityBlocks(into root: SCNNode) {
        let blockCoords: [(Float, Float, Float, Float, Float)] = [
            (-60, -200, 28, 34, 24),
            (-25, -200, 24, 42, 24),
            (40, -200, 32, 38, 24),
            (80, -200, 26, 28, 24),
            (-60, -120, 26, 30, 24),
            (180, -200, 34, 44, 28),
            (180, -120, 30, 36, 28),
            (180, -40, 32, 32, 28),
            (-280, -200, 24, 30, 24),
            (-280, -120, 24, 35, 24),
            (-280, 190, 26, 28, 26),
            (-60, 200, 30, 24, 24),
            (55, 200, 28, 30, 24)
        ]

        for (bx, bz, w, h, l) in blockCoords {
            let mat = texturedMaterial(
                named: "building_facade",
                fallbackColor: UIColor(red: 0.28, green: 0.29, blue: 0.34, alpha: 1),
                repeatX: 2,
                repeatY: h / 14.0,
                emissionIntensity: 0.28
            )
            addBuilding(into: root, x: bx, z: bz, width: w, height: h, length: l, material: mat, hasCollision: true)
        }
    }

    private func addBuilding(
        into root: SCNNode,
        x: Float,
        z: Float,
        width: Float,
        height: Float,
        length: Float,
        material: SCNMaterial,
        hasCollision: Bool
    ) {
        let box = SCNBox(width: CGFloat(width), height: CGFloat(height), length: CGFloat(length), chamferRadius: 0.4)
        box.materials = [material]
        let node = SCNNode(geometry: box)
        node.position = SCNVector3(x, height * 0.5, z)
        root.addChildNode(node)

        if hasCollision {
            obstacles.append(CityObstacle(rect: CGRect(
                x: CGFloat(x - width * 0.5),
                y: CGFloat(z - length * 0.5),
                width: CGFloat(width),
                height: CGFloat(length)
            )))
        }
    }

    func canMoveTo(x: Float, z: Float, radius: Float) -> Bool {
        if abs(x) > Self.worldHalfExtent || abs(z) > Self.worldHalfExtent {
            return false
        }
        let pRect = CGRect(
            x: CGFloat(x - radius),
            y: CGFloat(z - radius),
            width: CGFloat(radius * 2),
            height: CGFloat(radius * 2)
        )
        for obs in obstacles {
            if obs.rect.intersects(pRect) {
                return false
            }
        }
        return true
    }
}
