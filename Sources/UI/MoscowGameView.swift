import SwiftUI
import SceneKit

struct MoscowGameView: View {
    @ObservedObject var controller: MoscowGameController
    @State private var lastCamDragX: CGFloat = 0

    var body: some View {
        ZStack {
            SceneView(
                scene: controller.scene,
                options: [.rendersContinuously],
                delegate: controller
            )
            .ignoresSafeArea()
            .gesture(
                DragGesture(minimumDistance: 4)
                    .onChanged { v in
                        let delta = v.translation.width - lastCamDragX
                        lastCamDragX = v.translation.width
                        controller.rotateCamera(deltaX: Float(delta))
                    }
                    .onEnded { _ in
                        lastCamDragX = 0
                    }
            )

            if !controller.isInMainMenu {
                hudLayer
            }

            if controller.isInMainMenu {
                MoscowMainMenu(controller: controller)
            }

            if controller.showMissions {
                MissionsModal(controller: controller)
            }

            if controller.showFullMap {
                FullCityMapModal(controller: controller)
            }

            if controller.showTuning, let kind = controller.currentVehicleKind {
                TuningModal(controller: controller, kind: kind)
            }

            if controller.isPaused {
                pauseOverlay
            }
        }
    }

    private var hudLayer: some View {
        VStack {
            // Top HUD
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(controller.currentDistrict.rawValue)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.black.opacity(0.6)))

                    HStack(spacing: 8) {
                        Button {
                            controller.isPaused = true
                        } label: {
                            Image(systemName: "pause.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 34, height: 34)
                                .background(Circle().fill(Color.black.opacity(0.6)))
                        }

                        Button {
                            controller.showMissions = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "flag.checkered")
                                Text("Миссии")
                            }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(Color.yellow))
                        }

                        if controller.isDriving {
                            Button {
                                controller.toggleTaxiJob()
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "car.side.fill")
                                    Text(controller.isTaxiJobActive ? "Отменить" : "Такси")
                                }
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.black)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(controller.isTaxiJobActive ? Color.orange : Color.green))
                            }

                            Button {
                                controller.showTuning = true
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "wrench.and.screwdriver.fill")
                                    Text("Тюнинг")
                                }
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.black)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(Color.cyan))
                            }
                        }
                    }

                    if controller.isTaxiJobActive {
                        Text("Заказ: \(controller.taxiJobTitle)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.yellow)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.black.opacity(0.7)))
                    }
                }

                Spacer()

                if let toast = controller.toastMessage {
                    Text(toast)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(Color.black.opacity(0.8)))
                        .overlay(Capsule().stroke(Color.yellow.opacity(0.6), lineWidth: 1))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 5) {
                    Text("\(controller.saveData.money) ₽")
                        .font(.system(size: 20, weight: .black, design: .rounded))
                        .foregroundColor(.green)
                        .shadow(color: .black, radius: 3)

                    HStack(spacing: 3) {
                        ForEach(1...5, id: \.self) { star in
                            Image(systemName: star <= controller.wantedLevel ? "star.fill" : "star")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(star <= controller.wantedLevel ? .red : .white.opacity(0.35))
                        }
                    }

                    if controller.isDriving {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(controller.currentVehicleName)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.yellow)
                            Text("\(controller.speedKmh) КМ/Ч")
                                .font(.system(size: 16, weight: .black, design: .monospaced))
                                .foregroundColor(.cyan)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.65)))
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)

            Spacer()

            // Bottom HUD
            HStack(alignment: .bottom) {
                HStack(alignment: .bottom, spacing: 12) {
                    Button {
                        controller.showFullMap = true
                    } label: {
                        CityRadarView(
                            playerPos: controller.playerPos2D,
                            checkpoint: controller.activeCheckpoint2D,
                            police: controller.policePositions2D,
                            size: 86
                        )
                    }

                    if controller.isDriving {
                        HStack(spacing: 10) {
                            HoldButton(icon: "arrow.left", label: "ВЛЕВО", color: .blue, width: 64, height: 64) {
                                controller.steerLeftPressed = $0
                            }
                            HoldButton(icon: "arrow.right", label: "ВПРАВО", color: .blue, width: 64, height: 64) {
                                controller.steerRightPressed = $0
                            }
                        }
                    } else {
                        CityJoystick { vec in
                            controller.moveJoystick = vec
                        }
                    }
                }
                .padding(.leading, 14)
                .padding(.bottom, 12)

                Spacer()

                VStack(alignment: .trailing, spacing: 10) {
                    if controller.isDriving || controller.canEnterVehicle {
                        Button {
                            controller.toggleEnterExitVehicle()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "car.fill")
                                Text(controller.isDriving ? "Выйти" : "Сесть: \(controller.nearbyVehicleName)")
                            }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.black)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Color.yellow))
                            .shadow(radius: 4)
                        }
                    }

                    if controller.isDriving {
                        HStack(spacing: 10) {
                            HoldButton(icon: "arrow.down", label: "ТОРМОЗ", color: .red, width: 64, height: 64) {
                                controller.brakePressed = $0
                            }
                            HoldButton(icon: "arrow.up", label: "ГАЗ", color: .green, width: 72, height: 78) {
                                controller.gasPressed = $0
                            }
                        }
                    } else {
                        HStack(spacing: 10) {
                            HoldButton(icon: "figure.run", label: "БЕГ", color: .cyan, width: 58, height: 58) {
                                controller.isSprinting = $0
                            }
                            Button {
                                controller.performAttackOrHonk()
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(Color.orange.opacity(0.75))
                                        .frame(width: 66, height: 66)
                                        .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 1.5))
                                    VStack(spacing: 1) {
                                        Image(systemName: "hand.raised.fill")
                                            .font(.title3.bold())
                                        Text("УДАР")
                                            .font(.system(size: 9, weight: .bold))
                                    }
                                    .foregroundColor(.white)
                                }
                            }
                        }
                    }
                }
                .padding(.trailing, 16)
                .padding(.bottom, 12)
            }
        }
    }

    private var pauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.75).ignoresSafeArea()
            VStack(spacing: 12) {
                Text("ПАУЗА")
                    .font(.title.bold())
                    .foregroundColor(.white)

                Button("Продолжить") { controller.isPaused = false }
                    .buttonStyle(.borderedProminent)
                    .tint(.yellow)
                    .foregroundColor(.black)

                Button(controller.saveData.soundEnabled ? "Звук: ВКЛ" : "Звук: ВЫКЛ") {
                    controller.toggleSound()
                }
                .buttonStyle(.bordered)
                .tint(.white)

                Button("В главное меню") {
                    controller.persist()
                    controller.isPaused = false
                    controller.isInMainMenu = true
                }
                .buttonStyle(.bordered)
                .tint(.red)
            }
            .padding(24)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color(red: 0.08, green: 0.10, blue: 0.15)))
        }
    }
}
