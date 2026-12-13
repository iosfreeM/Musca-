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

    func buildCity(into root: SCNNode) {
        obstacles.removeAll()

        // 1. Ground & Asphalt Base
        let groundGeo = SCNFloor()
        groundGeo.reflectivity = 0.04
        let groundMat = SCNMaterial()
        groundMat.diffuse.contents = UIColor(red: 0.13, green: 0.14, blue: 0.17, alpha: 1)
        groundGeo.materials = [groundMat]
        let groundNode = SCNNode(geometry: groundGeo)
        root.addChildNode(groundNode)

        // 2. Moscow River (z = 55..105)
        let riverGeo = SCNBox(width: 700, height: 0.6, length: 50, chamferRadius: 0)
        let riverMat = SCNMaterial()
        riverMat.diffuse.contents = UIColor(red: 0.06, green: 0.24, blue: 0.45, alpha: 0.92)
        riverMat.specular.contents = UIColor.cyan
        riverMat.shininess = 0.8
        riverGeo.materials = [riverMat]
        let riverNode = SCNNode(geometry: riverGeo)
        riverNode.position = SCNVector3(0, -0.25, 80)
        root.addChildNode(riverNode)

        // River collision segments (leave bridges open at x = -120 and x = 120, width 22)
        obstacles.append(CityObstacle(rect: CGRect(x: -350, y: 55, width: 218, height: 50))) // left of west bridge
        obstacles.append(CityObstacle(rect: CGRect(x: -108, y: 55, width: 216, height: 50))) // between bridges
        obstacles.append(CityObstacle(rect: CGRect(x: 132, y: 55, width: 218, height: 50)))  // right of east bridge

        // 3. Roads & Lane Markings
        buildRoads(into: root)

        // 4. Bridges over Moscow River
        for bx in [-120, 120] as [Float] {
            let bridge = SCNBox(width: 24, height: 1.2, length: 54, chamferRadius: 0)
            let bMat = SCNMaterial()
            bMat.diffuse.contents = UIColor(red: 0.26, green: 0.27, blue: 0.30, alpha: 1)
            bridge.materials = [bMat]
            let bNode = SCNNode(geometry: bridge)
            bNode.position = SCNVector3(bx, 0.3, 80)
            root.addChildNode(bNode)

            // Side rails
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

        // 5. Landmarks
        buildKremlinAndRedSquare(into: root)
        buildMoscowCity(into: root)
        buildMSUTower(into: root)
        buildGorkyPark(into: root)
        buildCityBlocks(into: root)
    }

    private func buildRoads(into root: SCNNode) {
        let roadMat = SCNMaterial()
        roadMat.diffuse.contents = UIColor(red: 0.10, green: 0.10, blue: 0.12, alpha: 1)

        let lineMat = SCNMaterial()
        lineMat.diffuse.contents = UIColor(white: 0.92, alpha: 0.85)

        for z in Self.roadZs {
            let road = SCNBox(width: 640, height: 0.08, length: 18, chamferRadius: 0)
            road.materials = [roadMat]
            let node = SCNNode(geometry: road)
            node.position = SCNVector3(0, 0.02, z)
            root.addChildNode(node)

            // Dashed center line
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
            road.materials = [roadMat]
            let node = SCNNode(geometry: road)
            node.position = SCNVector3(x, 0.02, 0)
            root.addChildNode(node)
        }
    }

    private func buildKremlinAndRedSquare(into root: SCNNode) {
        // Red Square cobblestone plaza
        let plaza = SCNBox(width: 66, height: 0.14, length: 66, chamferRadius: 0)
        let pMat = SCNMaterial()
        pMat.diffuse.contents = UIColor(red: 0.34, green: 0.30, blue: 0.28, alpha: 1)
        plaza.materials = [pMat]
        let pNode = SCNNode(geometry: plaza)
        pNode.position = SCNVector3(48, 0.04, -36)
        root.addChildNode(pNode)

        // Kremlin red brick wall
        let brickMat = SCNMaterial()
        brickMat.diffuse.contents = UIColor(red: 0.62, green: 0.17, blue: 0.16, alpha: 1)

        addBuilding(
            into: root,
            x: 90, z: -36,
            width: 12, height: 12, length: 64,
            material: brickMat,
            hasCollision: true
        )

        // Spasskaya Tower
        addBuilding(
            into: root,
            x: 84, z: -36,
            width: 10, height: 34, length: 10,
            material: brickMat,
            hasCollision: false
        )

        // Green spire roof
        let roof = SCNPyramid(width: 10, height: 14, length: 10)
        let roofMat = SCNMaterial()
        roofMat.diffuse.contents = UIColor(red: 0.10, green: 0.42, blue: 0.26, alpha: 1)
        roof.materials = [roofMat]
        let roofNode = SCNNode(geometry: roof)
        roofNode.position = SCNVector3(84, 34, -36)
        root.addChildNode(roofNode)

        // Glowing Ruby Star
        let star = SCNSphere(radius: 2.2)
        let starMat = SCNMaterial()
        starMat.diffuse.contents = UIColor.red
        starMat.emission.contents = UIColor(red: 1.0, green: 0.15, blue: 0.15, alpha: 1)
        star.materials = [starMat]
        let starNode = SCNNode(geometry: star)
        starNode.position = SCNVector3(84, 50, -36)
        root.addChildNode(starNode)

        // St. Basil's style colorful domes
        let domeColors: [UIColor] = [.systemRed, .systemBlue, .systemGreen, .systemYellow, .systemOrange]
        let baseBox = SCNBox(width: 18, height: 12, length: 18, chamferRadius: 1)
        let baseMat = SCNMaterial()
        baseMat.diffuse.contents = UIColor(red: 0.85, green: 0.82, blue: 0.76, alpha: 1)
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
        let towers: [(Float, Float, Float, Float, UIColor)] = [
            (-185, -110, 22, 95, UIColor(red: 0.16, green: 0.42, blue: 0.65, alpha: 1)),
            (-155, -110, 20, 78, UIColor(red: 0.20, green: 0.55, blue: 0.76, alpha: 1)),
            (-210, -40, 24, 112, UIColor(red: 0.14, green: 0.34, blue: 0.58, alpha: 1)),
            (-175, -40, 20, 86, UIColor(red: 0.25, green: 0.45, blue: 0.72, alpha: 1)),
            (-150, -35, 18, 66, UIColor(red: 0.18, green: 0.50, blue: 0.68, alpha: 1))
        ]

        for (tx, tz, size, height, color) in towers {
            let mat = SCNMaterial()
            mat.diffuse.contents = color
            mat.specular.contents = UIColor.white
            mat.shininess = 0.9
            mat.emission.contents = color.withAlphaComponent(0.22)
            addBuilding(into: root, x: tx, z: tz, width: size, height: height, length: size, material: mat, hasCollision: true)

            // Glowing roof crown
            let crown = SCNBox(width: size * 0.7, height: 1.5, length: size * 0.7, chamferRadius: 0)
            let cMat = SCNMaterial()
            cMat.emission.contents = UIColor.cyan
            crown.materials = [cMat]
            let cNode = SCNNode(geometry: crown)
            cNode.position = SCNVector3(tx, height + 0.8, tz)
            root.addChildNode(cNode)
        }
    }

    private func buildMSUTower(into root: SCNNode) {
        let stoneMat = SCNMaterial()
        stoneMat.diffuse.contents = UIColor(red: 0.78, green: 0.72, blue: 0.60, alpha: 1)

        // Base
        addBuilding(into: root, x: -180, z: 200, width: 38, height: 22, length: 30, material: stoneMat, hasCollision: true)
        // Mid tier
        addBuilding(into: root, x: -180, z: 200, width: 22, height: 48, length: 22, material: stoneMat, hasCollision: false)
        // Upper tier
        addBuilding(into: root, x: -180, z: 200, width: 12, height: 68, length: 12, material: stoneMat, hasCollision: false)
        // Spire
        let spire = SCNCone(topRadius: 0.2, bottomRadius: 3.5, height: 22)
        let sMat = SCNMaterial()
        sMat.diffuse.contents = UIColor.systemYellow
        sMat.emission.contents = UIColor.yellow.withAlphaComponent(0.4)
        spire.materials = [sMat]
        let sNode = SCNNode(geometry: spire)
        sNode.position = SCNVector3(-180, 79, 200)
        root.addChildNode(sNode)
    }

    private func buildGorkyPark(into root: SCNNode) {
        let lawn = SCNBox(width: 88, height: 0.14, length: 88, chamferRadius: 0)
        let lMat = SCNMaterial()
        lMat.diffuse.contents = UIColor(red: 0.14, green: 0.42, blue: 0.18, alpha: 1)
        lawn.materials = [lMat]
        let lNode = SCNNode(geometry: lawn)
        lNode.position = SCNVector3(180, 0.04, 190)
        root.addChildNode(lNode)

        // Central fountain
        let rim = SCNCylinder(radius: 9, height: 1.5)
        let rMat = SCNMaterial()
        rMat.diffuse.contents = UIColor(white: 0.75, alpha: 1)
        rim.materials = [rMat]
        let rNode = SCNNode(geometry: rim)
        rNode.position = SCNVector3(180, 0.75, 190)
        root.addChildNode(rNode)

        let water = SCNCylinder(radius: 7.5, height: 1.7)
        let wMat = SCNMaterial()
        wMat.diffuse.contents = UIColor.cyan
        wMat.emission.contents = UIColor.cyan.withAlphaComponent(0.3)
        water.materials = [wMat]
        let wNode = SCNNode(geometry: water)
        wNode.position = SCNVector3(180, 0.85, 190)
        root.addChildNode(wNode)
        obstacles.append(CityObstacle(rect: CGRect(x: 171, y: 181, width: 18, height: 18)))

        // Park trees
        let trunkMat = SCNMaterial()
        trunkMat.diffuse.contents = UIColor(red: 0.36, green: 0.22, blue: 0.12, alpha: 1)
        let leafMat = SCNMaterial()
        leafMat.diffuse.contents = UIColor(red: 0.12, green: 0.52, blue: 0.22, alpha: 1)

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
            // Tverskaya & North blocks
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

        let palette: [UIColor] = [
            UIColor(red: 0.28, green: 0.29, blue: 0.34, alpha: 1),
            UIColor(red: 0.36, green: 0.31, blue: 0.28, alpha: 1),
            UIColor(red: 0.22, green: 0.27, blue: 0.34, alpha: 1),
            UIColor(red: 0.38, green: 0.35, blue: 0.30, alpha: 1)
        ]

        for (idx, (bx, bz, w, h, l)) in blockCoords.enumerated() {
            let mat = SCNMaterial()
            mat.diffuse.contents = palette[idx % palette.count]
            addBuilding(into: root, x: bx, z: bz, width: w, height: h, length: l, material: mat, hasCollision: true)

            // Lit window stripe
            let win = SCNBox(width: w + 0.3, height: 1.8, length: l + 0.3, chamferRadius: 0)
            let wMat = SCNMaterial()
            wMat.emission.contents = UIColor(red: 1.0, green: 0.85, blue: 0.45, alpha: 0.75)
            win.materials = [wMat]
            let wNode = SCNNode(geometry: win)
            wNode.position = SCNVector3(bx, h * 0.65, bz)
            root.addChildNode(wNode)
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
