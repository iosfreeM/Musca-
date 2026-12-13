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
        groundGeo.reflectivity = 0.12
        let groundMat = texturedMaterial(
            named: "sidewalk_cobble",
            fallbackColor: UIColor(red: 0.16, green: 0.17, blue: 0.20, alpha: 1),
            repeatX: 48,
            repeatY: 48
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

        // 3. Roads, Sidewalks & Bridges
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

        // 4. Landmarks & Dense City Quarters
        buildKremlinAndRedSquare(into: root)
        buildMoscowCity(into: root)
        buildMSUTower(into: root)
        buildGorkyPark(into: root)
        buildCityBlocks(into: root)
        buildStreetLightsAndTrees(into: root)
    }

    private func buildRoads(into root: SCNNode) {
        let roadMatH = texturedMaterial(
            named: "asphalt",
            fallbackColor: UIColor(red: 0.10, green: 0.10, blue: 0.12, alpha: 1),
            repeatX: 30,
            repeatY: 1
        )
        let roadMatV = texturedMaterial(
            named: "asphalt",
            fallbackColor: UIColor(red: 0.10, green: 0.10, blue: 0.12, alpha: 1),
            repeatX: 1,
            repeatY: 30
        )
        let lineMat = SCNMaterial()
        lineMat.diffuse.contents = UIColor(white: 0.92, alpha: 0.85)

        for z in Self.roadZs {
            let road = SCNBox(width: 640, height: 0.08, length: 18, chamferRadius: 0)
            road.materials = [roadMatH]
            let node = SCNNode(geometry: road)
            node.position = SCNVector3(0, 0.02, z)
            root.addChildNode(node)

            for x in stride(from: -290, through: 290, by: 22) {
                let dash = SCNBox(width: 10, height: 0.1, length: 0.45, chamferRadius: 0)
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

            for z in stride(from: -290, through: 290, by: 22) {
                if Float(z) > 48 && Float(z) < 112 { continue }
                let dash = SCNBox(width: 0.45, height: 0.1, length: 10, chamferRadius: 0)
                dash.materials = [lineMat]
                let dNode = SCNNode(geometry: dash)
                dNode.position = SCNVector3(x, 0.03, Float(z))
                root.addChildNode(dNode)
            }
        }
    }

    private func buildKremlinAndRedSquare(into root: SCNNode) {
        let plazaMat = texturedMaterial(
            named: "sidewalk_cobble",
            fallbackColor: UIColor(red: 0.34, green: 0.30, blue: 0.28, alpha: 1),
            repeatX: 6,
            repeatY: 6
        )
        let plaza = SCNBox(width: 72, height: 0.14, length: 68, chamferRadius: 0)
        plaza.materials = [plazaMat]
        let pNode = SCNNode(geometry: plaza)
        pNode.position = SCNVector3(52, 0.04, -38)
        root.addChildNode(pNode)

        let brickWallMat = texturedMaterial(
            named: "kremlin_brick",
            fallbackColor: UIColor(red: 0.62, green: 0.17, blue: 0.16, alpha: 1),
            repeatX: 6,
            repeatY: 2
        )
        addBuilding(into: root, x: 92, z: -38, width: 10, height: 11, length: 62, material: brickWallMat, hasCollision: true)
        addBuilding(into: root, x: 56, z: -68, width: 68, height: 10, length: 8, material: brickWallMat, hasCollision: true)

        let towerMat = texturedMaterial(
            named: "kremlin_brick",
            fallbackColor: UIColor(red: 0.66, green: 0.18, blue: 0.16, alpha: 1),
            repeatX: 2,
            repeatY: 4
        )
        let greenRoofMat = SCNMaterial()
        greenRoofMat.diffuse.contents = UIColor(red: 0.08, green: 0.42, blue: 0.20, alpha: 1)
        let starMat = SCNMaterial()
        starMat.diffuse.contents = UIColor.systemRed
        starMat.emission.contents = UIColor.red

        for (tx, tz, h) in [(92, -68, 28), (92, -38, 34), (92, -8, 26), (22, -68, 24)] as [(Float, Float, Float)] {
            addBuilding(into: root, x: tx, z: tz, width: 10, height: h, length: 10, material: towerMat, hasCollision: true)

            let roof = SCNPyramid(width: 11, height: 14, length: 11)
            roof.materials = [greenRoofMat]
            let rNode = SCNNode(geometry: roof)
            rNode.position = SCNVector3(tx, h, tz)
            root.addChildNode(rNode)

            let star = SCNSphere(radius: 2.0)
            star.materials = [starMat]
            let sNode = SCNNode(geometry: star)
            sNode.position = SCNVector3(tx, h + 15.2, tz)
            root.addChildNode(sNode)
        }

        // St. Basil's Cathedral
        let baseMat = texturedMaterial(
            named: "kremlin_brick",
            fallbackColor: UIColor(red: 0.78, green: 0.72, blue: 0.64, alpha: 1),
            repeatX: 2,
            repeatY: 2
        )
        addBuilding(into: root, x: 52, z: -20, width: 18, height: 13, length: 18, material: baseMat, hasCollision: true)

        let domeColors: [UIColor] = [.systemRed, .systemBlue, .systemGreen, .systemYellow, .systemOrange]
        let offsets: [(Float, Float, Float)] = [(0, 17, 0), (-5, 14, -5), (5, 14, -5), (-5, 14, 5), (5, 14, 5)]
        for (idx, off) in offsets.enumerated() {
            let dome = SCNSphere(radius: idx == 0 ? 4.4 : 2.9)
            let dMat = SCNMaterial()
            dMat.diffuse.contents = domeColors[idx % domeColors.count]
            dome.materials = [dMat]
            let dNode = SCNNode(geometry: dome)
            dNode.position = SCNVector3(52 + off.0, off.1, -20 + off.2)
            root.addChildNode(dNode)
        }
    }

    private func buildMoscowCity(into root: SCNNode) {
        let towers: [(Float, Float, Float, Float)] = [
            (-192, -120, 22, 98),
            (-160, -120, 20, 82),
            (-210, -40, 24, 118),
            (-175, -40, 20, 90),
            (-150, -35, 18, 70),
            (-195, -200, 22, 84),
            (-155, -200, 20, 74)
        ]

        for (tx, tz, size, height) in towers {
            let glassMat = texturedMaterial(
                named: "skyscraper_glass",
                fallbackColor: UIColor(red: 0.16, green: 0.42, blue: 0.65, alpha: 1),
                repeatX: 2,
                repeatY: height / 20.0,
                emissionIntensity: 0.38
            )
            glassMat.lightingModel = .physicallyBased
            glassMat.metalness.contents = 0.65
            glassMat.roughness.contents = 0.08
            addBuilding(into: root, x: tx, z: tz, width: size, height: height, length: size, material: glassMat, hasCollision: true)

            let crown = SCNBox(width: CGFloat(size * 0.72), height: 1.8, length: CGFloat(size * 0.72), chamferRadius: 0)
            let cMat = SCNMaterial()
            cMat.emission.contents = UIColor.cyan
            crown.materials = [cMat]
            let cNode = SCNNode(geometry: crown)
            cNode.position = SCNVector3(tx, height + 0.9, tz)
            root.addChildNode(cNode)
        }
    }

    private func buildMSUTower(into root: SCNNode) {
        let stoneMat = texturedMaterial(
            named: "msu_stone",
            fallbackColor: UIColor(red: 0.78, green: 0.72, blue: 0.60, alpha: 1),
            repeatX: 3,
            repeatY: 3,
            emissionIntensity: 0.22
        )

        addBuilding(into: root, x: -180, z: 200, width: 42, height: 22, length: 32, material: stoneMat, hasCollision: true)
        addBuilding(into: root, x: -180, z: 200, width: 24, height: 50, length: 24, material: stoneMat, hasCollision: false)
        addBuilding(into: root, x: -180, z: 200, width: 13, height: 70, length: 13, material: stoneMat, hasCollision: false)

        let spire = SCNCone(topRadius: 0.2, bottomRadius: 3.6, height: 22)
        let sMat = SCNMaterial()
        sMat.diffuse.contents = UIColor.systemYellow
        sMat.emission.contents = UIColor.yellow.withAlphaComponent(0.5)
        spire.materials = [sMat]
        let sNode = SCNNode(geometry: spire)
        sNode.position = SCNVector3(-180, 81, 200)
        root.addChildNode(sNode)
    }

    private func buildGorkyPark(into root: SCNNode) {
        let lawnMat = texturedMaterial(
            named: "park_grass",
            fallbackColor: UIColor(red: 0.14, green: 0.42, blue: 0.18, alpha: 1),
            repeatX: 8,
            repeatY: 8
        )
        let lawn = SCNBox(width: 90, height: 0.14, length: 90, chamferRadius: 0)
        lawn.materials = [lawnMat]
        let lNode = SCNNode(geometry: lawn)
        lNode.position = SCNVector3(180, 0.04, 195)
        root.addChildNode(lNode)

        let rim = SCNCylinder(radius: 9, height: 1.5)
        let rimMat = texturedMaterial(named: "msu_stone", fallbackColor: .lightGray, repeatX: 3, repeatY: 1)
        rim.materials = [rimMat]
        let rimNode = SCNNode(geometry: rim)
        rimNode.position = SCNVector3(180, 0.75, 195)
        root.addChildNode(rimNode)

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
        wNode.position = SCNVector3(180, 0.85, 195)
        root.addChildNode(wNode)
        obstacles.append(CityObstacle(rect: CGRect(x: 171, y: 186, width: 18, height: 18)))

        let trunkMat = SCNMaterial()
        trunkMat.diffuse.contents = UIColor(red: 0.36, green: 0.22, blue: 0.12, alpha: 1)
        let leafMat = texturedMaterial(
            named: "park_grass",
            fallbackColor: UIColor(red: 0.12, green: 0.52, blue: 0.22, alpha: 1),
            repeatX: 2,
            repeatY: 2
        )

        for (tx, tz) in [(148, 165), (212, 165), (148, 225), (212, 225), (160, 195), (200, 195), (180, 165), (180, 225)] as [(Float, Float)] {
            addTree(into: root, x: tx, z: tz, trunkMat: trunkMat, leafMat: leafMat)
        }
    }

    private func buildCityBlocks(into root: SCNNode) {
        let facadeMat1 = texturedMaterial(
            named: "building_facade",
            fallbackColor: UIColor(red: 0.28, green: 0.29, blue: 0.34, alpha: 1),
            repeatX: 2,
            repeatY: 3,
            emissionIntensity: 0.32
        )
        let stoneMat = texturedMaterial(
            named: "msu_stone",
            fallbackColor: UIColor(red: 0.65, green: 0.60, blue: 0.52, alpha: 1),
            repeatX: 2,
            repeatY: 2,
            emissionIntensity: 0.18
        )
        let glassMat = texturedMaterial(
            named: "skyscraper_glass",
            fallbackColor: UIColor(red: 0.18, green: 0.36, blue: 0.55, alpha: 1),
            repeatX: 2,
            repeatY: 3,
            emissionIntensity: 0.28
        )
        let brickMat = texturedMaterial(
            named: "kremlin_brick",
            fallbackColor: UIColor(red: 0.52, green: 0.22, blue: 0.18, alpha: 1),
            repeatX: 2,
            repeatY: 2,
            emissionIntensity: 0.15
        )
        let materials = [facadeMat1, stoneMat, glassMat, brickMat]

        // Populate every block between roadXs and roadZs cleanly
        let xBands: [(Float, Float)] = [(-295, -255), (-225, -135), (-105, -15), (15, 105), (135, 225), (255, 295)]
        let zBands: [(Float, Float)] = [(-295, -255), (-225, -175), (-145, -95), (-65, -15), (15, 42), (118, 145), (175, 225), (255, 295)]

        var idx = 0
        for (xMin, xMax) in xBands {
            for (zMin, zMax) in zBands {
                let cx = (xMin + xMax) * 0.5
                let cz = (zMin + zMax) * 0.5

                // Skip landmarks already occupying specific blocks
                if cx > 10 && cx < 110 && cz > -75 && cz < 5 { continue } // Kremlin & Red Square
                if cx > -230 && cx < -130 && cz > -150 && cz < -10 { continue } // Moscow-City
                if cx > -230 && cx < -130 && cz > 165 && cz < 235 { continue } // MSU
                if cx > 130 && cx < 230 && cz > 165 && cz < 235 { continue } // Gorky Park

                let spanX = xMax - xMin
                let spanZ = zMax - zMin

                if spanX >= 60 && spanZ >= 42 {
                    // 2x2 dense urban block (4 distinct buildings with courtyard space)
                    let subOffsets: [(Float, Float)] = [(-22, -13), (22, -13), (-22, 13), (22, 13)]
                    for (ox, oz) in subOffsets {
                        let w: Float = 26 + Float((idx * 7) % 10)
                        let l: Float = 18 + Float((idx * 5) % 8)
                        let h: Float = 20 + Float((idx * 11) % 34)
                        let mat = materials[idx % materials.count]
                        addBuilding(into: root, x: cx + ox, z: cz + oz, width: w, height: h, length: l, material: mat, hasCollision: true)
                        addRoofAccent(into: root, x: cx + ox, y: h, z: cz + oz, width: w, length: l)
                        idx += 1
                    }
                } else {
                    // Perimeter / narrow boulevard block (2 buildings)
                    let count = spanX >= 50 ? 2 : 1
                    for k in 0..<count {
                        let ox: Float = count == 2 ? (k == 0 ? -18 : 18) : 0
                        let w: Float = min(spanX - 8, 28 + Float((idx * 3) % 8))
                        let l: Float = min(spanZ - 6, 20 + Float((idx * 5) % 8))
                        let h: Float = 18 + Float((idx * 9) % 28)
                        let mat = materials[idx % materials.count]
                        addBuilding(into: root, x: cx + ox, z: cz, width: w, height: h, length: l, material: mat, hasCollision: true)
                        addRoofAccent(into: root, x: cx + ox, y: h, z: cz, width: w, length: l)
                        idx += 1
                    }
                }
            }
        }
    }

    private func addRoofAccent(into root: SCNNode, x: Float, y: Float, z: Float, width: Float, length: Float) {
        let box = SCNBox(width: CGFloat(width * 0.45), height: 2.2, length: CGFloat(length * 0.45), chamferRadius: 0.2)
        let mat = SCNMaterial()
        mat.diffuse.contents = UIColor(white: 0.18, alpha: 1)
        box.materials = [mat]
        let node = SCNNode(geometry: box)
        node.position = SCNVector3(x, y + 1.1, z)
        root.addChildNode(node)
    }

    private func buildStreetLightsAndTrees(into root: SCNNode) {
        let poleMat = SCNMaterial()
        poleMat.diffuse.contents = UIColor(white: 0.22, alpha: 1)
        poleMat.metalness.contents = 0.7

        let lampMat = SCNMaterial()
        lampMat.diffuse.contents = UIColor(red: 1.0, green: 0.92, blue: 0.72, alpha: 1)
        lampMat.emission.contents = UIColor(red: 1.0, green: 0.88, blue: 0.60, alpha: 1)

        let trunkMat = SCNMaterial()
        trunkMat.diffuse.contents = UIColor(red: 0.36, green: 0.22, blue: 0.12, alpha: 1)
        let leafMat = texturedMaterial(
            named: "park_grass",
            fallbackColor: UIColor(red: 0.12, green: 0.52, blue: 0.22, alpha: 1),
            repeatX: 2,
            repeatY: 2
        )

        // Streetlights along major avenues (x = -120, 0, 120)
        for rx in [-120, 0, 120] as [Float] {
            for z in stride(from: -260, through: 260, by: 52) {
                let fz = Float(z)
                if fz > 48 && fz < 112 { continue }
                let pole = SCNCylinder(radius: 0.18, height: 6.5)
                pole.materials = [poleMat]
                let pNode = SCNNode(geometry: pole)
                pNode.position = SCNVector3(rx + 10.5, 3.25, fz)
                root.addChildNode(pNode)

                let lamp = SCNSphere(radius: 0.42)
                lamp.materials = [lampMat]
                let lNode = SCNNode(geometry: lamp)
                lNode.position = SCNVector3(rx + 10.5, 6.6, fz)
                root.addChildNode(lNode)
            }
        }

        // Boulevard trees along sidewalks
        let treeSpots: [(Float, Float)] = [
            (-131, -60), (-131, -20), (-131, 20), (-109, -120), (-109, -40), (-109, 20),
            (-11, -120), (-11, -40), (-11, 20), (11, -120), (11, -40), (11, 20),
            (109, -120), (109, 20), (131, -120), (131, -40), (131, 20),
            (-131, 135), (-109, 135), (109, 135), (131, 135)
        ]
        for (tx, tz) in treeSpots {
            addTree(into: root, x: tx, z: tz, trunkMat: trunkMat, leafMat: leafMat)
        }
    }

    private func addTree(into root: SCNNode, x: Float, z: Float, trunkMat: SCNMaterial, leafMat: SCNMaterial) {
        let trunk = SCNCylinder(radius: 0.75, height: 5.0)
        trunk.materials = [trunkMat]
        let tNode = SCNNode(geometry: trunk)
        tNode.position = SCNVector3(x, 2.5, z)
        root.addChildNode(tNode)

        let crown = SCNSphere(radius: 3.6)
        crown.materials = [leafMat]
        let cNode = SCNNode(geometry: crown)
        cNode.position = SCNVector3(x, 6.4, z)
        root.addChildNode(cNode)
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
