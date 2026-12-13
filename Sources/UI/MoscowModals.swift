import SwiftUI

struct CityRadarView: View {
    let playerPos: CGPoint
    let checkpoint: CGPoint?
    let police: [CGPoint]
    let size: CGFloat

    var body: some View {
        Canvas { ctx, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            let extent: CGFloat = 300.0

            func mapPt(_ worldX: CGFloat, _ worldZ: CGFloat) -> CGPoint {
                let nx = (worldX + extent) / (extent * 2)
                let ny = (worldZ + extent) / (extent * 2)
                return CGPoint(x: nx * w, y: ny * h)
            }

            ctx.fill(Path(CGRect(origin: .zero, size: canvasSize)), with: .color(Color(red: 0.10, green: 0.12, blue: 0.16)))

            let rTop = mapPt(-300, 55).y
            let rBot = mapPt(-300, 105).y
            ctx.fill(Path(CGRect(x: 0, y: rTop, width: w, height: rBot - rTop)), with: .color(Color(red: 0.08, green: 0.30, blue: 0.58)))

            for rx in MoscowMapBuilder.roadXs {
                let x = mapPt(CGFloat(rx), 0).x
                ctx.fill(Path(CGRect(x: x - 1.5, y: 0, width: 3, height: h)), with: .color(Color.gray.opacity(0.55)))
            }
            for rz in MoscowMapBuilder.roadZs {
                let y = mapPt(0, CGFloat(rz)).y
                ctx.fill(Path(CGRect(x: 0, y: y - 1.5, width: w, height: 3)), with: .color(Color.gray.opacity(0.55)))
            }

            let rs = mapPt(48, -36)
            ctx.fill(Path(CGRect(x: rs.x - 6, y: rs.y - 6, width: 12, height: 12)), with: .color(Color.red.opacity(0.45)))

            for p in police {
                let pt = mapPt(p.x, p.y)
                ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 2.5, y: pt.y - 2.5, width: 5, height: 5)), with: .color(.blue))
            }

            if let cp = checkpoint {
                let cpt = mapPt(cp.x, cp.y)
                ctx.fill(Path(ellipseIn: CGRect(x: cpt.x - 5, y: cpt.y - 5, width: 10, height: 10)), with: .color(.cyan))
            }

            let pp = mapPt(playerPos.x, playerPos.y)
            ctx.fill(Path(ellipseIn: CGRect(x: pp.x - 4, y: pp.y - 4, width: 8, height: 8)), with: .color(.yellow))
        }
        .frame(width: size, height: size)
        .cornerRadius(10)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.5), lineWidth: 2))
    }
}

struct MoscowMainMenu: View {
    @ObservedObject var controller: MoscowGameController

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.08, green: 0.06, blue: 0.16), Color(red: 0.22, green: 0.10, blue: 0.18)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text("МОСКВА 3D")
                        .font(.system(size: 44, weight: .black, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: [.yellow, .orange, .red], startPoint: .leading, endPoint: .trailing)
                        )
                    Text("Кремль • Москва-Сити • Тюнинг • Погони ДПС")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.8))
                }

                VStack(spacing: 10) {
                    if controller.hasSave {
                        Button {
                            controller.continueGame()
                        } label: {
                            Label("Продолжить (\(controller.saveData.money) ₽)", systemImage: "play.fill")
                                .font(.headline)
                                .frame(width: 260, height: 46)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.yellow))
                                .foregroundColor(.black)
                        }
                    }

                    Button {
                        controller.startNewGame()
                    } label: {
                        Label("Новая игра", systemImage: "car.fill")
                            .font(.headline)
                            .frame(width: 260, height: 44)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.15)))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.yellow.opacity(0.6), lineWidth: 1))
                            .foregroundColor(.white)
                    }
                }
            }
        }
    }
}

struct MissionsModal: View {
    @ObservedObject var controller: MoscowGameController

    var body: some View {
        ZStack {
            Color.black.opacity(0.8).ignoresSafeArea()
            VStack(spacing: 12) {
                HStack {
                    Label("Миссии в Москве", systemImage: "flag.checkered")
                        .font(.title3.bold())
                        .foregroundColor(.yellow)
                    Spacer()
                    Button {
                        controller.showMissions = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                }

                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(MissionID.allCases) { m in
                            let done = controller.saveData.completedMissions.contains(m.rawValue)
                            let active = controller.saveData.activeMissionID == m.rawValue
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text(m.title)
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundColor(.white)
                                        if done {
                                            Text("ВЫПОЛНЕНО")
                                                .font(.system(size: 9, weight: .bold))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Capsule().fill(Color.green.opacity(0.3)))
                                                .foregroundColor(.green)
                                        }
                                    }
                                    Text(m.description)
                                        .font(.system(size: 12))
                                        .foregroundColor(.white.opacity(0.75))
                                    Text("Награда: \(m.rewardMoney) ₽")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundColor(.yellow)
                                }
                                Spacer()
                                Button(active ? "Активна" : "Выбрать") {
                                    controller.selectMission(m)
                                }
                                .font(.system(size: 12, weight: .bold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(RoundedRectangle(cornerRadius: 8).fill(active ? Color.cyan : Color.yellow))
                                .foregroundColor(.black)
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.09)))
                        }
                    }
                }
                .frame(maxHeight: 230)
            }
            .padding(18)
            .frame(maxWidth: 540)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color(red: 0.08, green: 0.10, blue: 0.15)))
        }
    }
}

struct FullCityMapModal: View {
    @ObservedObject var controller: MoscowGameController

    var body: some View {
        ZStack {
            Color.black.opacity(0.84).ignoresSafeArea()
            VStack(spacing: 12) {
                HStack {
                    Text("Карта Москвы")
                        .font(.title3.bold())
                        .foregroundColor(.white)
                    Spacer()
                    Button {
                        controller.showFullMap = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                }

                HStack(spacing: 18) {
                    CityRadarView(
                        playerPos: controller.playerPos2D,
                        checkpoint: controller.activeCheckpoint2D,
                        police: controller.policePositions2D,
                        size: 230
                    )

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Районы города")
                            .font(.headline)
                            .foregroundColor(.yellow)
                        ForEach(MoscowDistrict.allCases, id: \.rawValue) { d in
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(controller.currentDistrict == d ? Color.yellow : Color.white.opacity(0.3))
                                    .frame(width: 8, height: 8)
                                Text(d.rawValue)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.white)
                            }
                        }
                        Divider().background(Color.white.opacity(0.2))
                        HStack(spacing: 10) {
                            Label("Вы", systemImage: "circle.fill").foregroundColor(.yellow).font(.caption)
                            Label("Маяк", systemImage: "circle.fill").foregroundColor(.cyan).font(.caption)
                            Label("ДПС", systemImage: "circle.fill").foregroundColor(.blue).font(.caption)
                        }
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: 560)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color(red: 0.08, green: 0.10, blue: 0.15)))
        }
    }
}

struct TuningModal: View {
    @ObservedObject var controller: MoscowGameController
    let kind: VehicleKind

    var body: some View {
        let t = controller.tuning(for: kind)

        ZStack {
            Color.black.opacity(0.84).ignoresSafeArea()
            VStack(spacing: 12) {
                HStack {
                    Label("Автосервис «LS Москва» • \(kind.displayName)", systemImage: "wrench.and.screwdriver.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.cyan)
                    Spacer()
                    Text("\(controller.saveData.money) ₽")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.green)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.green.opacity(0.2)))

                    Button {
                        controller.showTuning = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        // Paint
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Покраска кузова (800 ₽)")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(TuningPaint.allCases, id: \.rawValue) { paint in
                                        let active = (t.paint == paint)
                                        Button {
                                            if !active {
                                                controller.applyTuningUpdate(for: kind, cost: paint == .stock ? 0 : 800) {
                                                    $0.paint = paint
                                                }
                                            }
                                        } label: {
                                            Text(paint.title)
                                                .font(.system(size: 11, weight: .bold))
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(RoundedRectangle(cornerRadius: 8).fill(active ? Color.cyan : Color.white.opacity(0.14)))
                                                .foregroundColor(active ? .black : .white)
                                        }
                                    }
                                }
                            }
                        }

                        // Engine & Turbo
                        HStack(spacing: 10) {
                            let nextEngCost = t.engineLevel * 1500
                            tuningActionCard(
                                title: "Двигатель (Ур. \(t.engineLevel)/4)",
                                subtitle: "+15% к скорости и разгону",
                                buttonTitle: t.engineLevel >= 4 ? "МАКС" : "\(nextEngCost) ₽",
                                active: t.engineLevel >= 4
                            ) {
                                if t.engineLevel < 4 {
                                    controller.applyTuningUpdate(for: kind, cost: nextEngCost) {
                                        $0.engineLevel += 1
                                    }
                                }
                            }

                            tuningActionCard(
                                title: "Турбо-наддув",
                                subtitle: "+20% к мощности",
                                buttonTitle: t.hasTurbo ? "УСТАНОВЛЕНО" : "3500 ₽",
                                active: t.hasTurbo
                            ) {
                                if !t.hasTurbo {
                                    controller.applyTuningUpdate(for: kind, cost: 3500) {
                                        $0.hasTurbo = true
                                    }
                                }
                            }
                        }

                        // Spoiler & Tint
                        HStack(spacing: 10) {
                            tuningActionCard(
                                title: "GT Спойлер",
                                subtitle: "Спортивное антикрыло",
                                buttonTitle: t.hasSpoiler ? "Снять" : "1200 ₽",
                                active: t.hasSpoiler
                            ) {
                                controller.applyTuningUpdate(for: kind, cost: t.hasSpoiler ? 0 : 1200) {
                                    $0.hasSpoiler.toggle()
                                }
                            }

                            tuningActionCard(
                                title: "Тонировка «Бункер»",
                                subtitle: "Чёрные стёкла",
                                buttonTitle: t.tintLevel > 0 ? "Снять" : "700 ₽",
                                active: t.tintLevel > 0
                            ) {
                                controller.applyTuningUpdate(for: kind, cost: t.tintLevel > 0 ? 0 : 700) {
                                    $0.tintLevel = ($0.tintLevel > 0) ? 0 : 1
                                }
                            }
                        }

                        // Wheel Rims & Paint
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Диски и покраска колёс (900 ₽)")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(RimStyle.allCases, id: \.rawValue) { rim in
                                        let active = (t.rimStyle == rim)
                                        Button {
                                            if !active {
                                                controller.applyTuningUpdate(for: kind, cost: rim == .stock ? 0 : 900) {
                                                    $0.rimStyle = rim
                                                }
                                            }
                                        } label: {
                                            Text(rim.title)
                                                .font(.system(size: 11, weight: .bold))
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(RoundedRectangle(cornerRadius: 8).fill(active ? Color.orange : Color.white.opacity(0.14)))
                                                .foregroundColor(active ? .black : .white)
                                        }
                                    }
                                }
                            }
                        }

                        // Neon Underglow
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Неоновая подсветка днища (1000 ₽)")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                            HStack(spacing: 8) {
                                ForEach(NeonColor.allCases, id: \.rawValue) { neon in
                                    let active = (t.neon == neon)
                                    Button {
                                        if !active {
                                            controller.applyTuningUpdate(for: kind, cost: neon == .none ? 0 : 1000) {
                                                $0.neon = neon
                                            }
                                        }
                                    } label: {
                                        Text(neon.title)
                                            .font(.system(size: 11, weight: .bold))
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(RoundedRectangle(cornerRadius: 8).fill(active ? Color.yellow : Color.white.opacity(0.14)))
                                            .foregroundColor(active ? .black : .white)
                                    }
                                }
                            }
                        }
                    }
                }
                .frame(maxHeight: 240)
            }
            .padding(18)
            .frame(maxWidth: 560)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color(red: 0.08, green: 0.10, blue: 0.16)))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.cyan.opacity(0.45), lineWidth: 1.5))
        }
    }

    private func tuningActionCard(
        title: String,
        subtitle: String,
        buttonTitle: String,
        active: Bool,
        action: @escaping () -> Void
    ) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13, weight: .bold)).foregroundColor(.white)
                Text(subtitle).font(.system(size: 10)).foregroundColor(.white.opacity(0.7))
            }
            Spacer()
            Button(action: action) {
                Text(buttonTitle)
                    .font(.system(size: 11, weight: .bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 8).fill(active ? Color.green.opacity(0.85) : Color.cyan))
                    .foregroundColor(.black)
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.08)))
    }
}
