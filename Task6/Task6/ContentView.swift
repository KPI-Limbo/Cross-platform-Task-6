//
//  ContentView.swift
//  Task6
//
//  Created by Максим Гайдук on 3/8/26.
//

import SwiftUI

@MainActor
struct ContentView: View {
    @State private var selectedPreset: Task6Preset = .control
    @State private var feederCount = "3"
    @State private var busVoltageKV = "0.38"
    @State private var feederEquipment = EquipmentDraft.controlFeederEquipment
    @State private var largeEquipment = EquipmentDraft.controlLargeEquipment
    @State private var hiddenReserve = HiddenLoadDraft.controlExample

    private var calculation: WorkshopLoadCalculation? {
        guard
            let parsedFeederCount = parse(feederCount).map(Int.init),
            let parsedVoltage = parse(busVoltageKV),
            parsedFeederCount > 0,
            parsedVoltage > 0
        else {
            return nil
        }

        let parsedFeederEquipment = feederEquipment.compactMap(\.parsedValues)
        let parsedLargeEquipment = largeEquipment.compactMap(\.parsedValues)

        guard
            parsedFeederEquipment.count == feederEquipment.count,
            parsedLargeEquipment.count == largeEquipment.count,
            let parsedReserve = hiddenReserve.parsedValues
        else {
            return nil
        }

        return WorkshopLoadCalculation(
            feederCount: parsedFeederCount,
            busVoltageKV: parsedVoltage,
            feederEquipment: parsedFeederEquipment,
            largeEquipment: parsedLargeEquipment,
            hiddenReserve: parsedReserve
        )
    }

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        headerCard
                        layout(for: proxy.size.width)
                    }
                    .padding(20)
                    .frame(maxWidth: 1480)
                    .frame(maxWidth: .infinity)
                }
                .background(backgroundGradient)
            }
            .navigationTitle("Електричні навантаження")
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Практична робота №6")
                        .font(.title2.weight(.bold))
                    Text("Мобільний калькулятор для розрахунку електричних навантажень об'єктів методом впорядкованих діаграм, з розрахунком по типовому ШР, шинах ТП та перевіркою на контрольному прикладі.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Text("Task 6")
                    .font(.headline.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.regularMaterial, in: Capsule())
            }

            ViewThatFits {
                HStack(spacing: 12) {
                    headerPills
                }

                VStack(alignment: .leading, spacing: 12) {
                    headerPills
                }
            }
        }
        .cardStyle()
    }

    @ViewBuilder
    private var headerPills: some View {
        headerPill(
            title: "Типовий ШР",
            value: calculation.map { $0.feeder.activeLoadKW.formattedValue(precision: 2) + " кВт" } ?? "Перевірте ввод",
            tint: .orange
        )
        headerPill(
            title: "Шини ТП",
            value: calculation.map { $0.workshop.activeLoadKW.formattedValue(precision: 1) + " кВт" } ?? "Перевірте ввод",
            tint: .blue
        )
        headerPill(
            title: "Повна потужність",
            value: calculation.map { $0.workshop.apparentPowerKVA.formattedValue(precision: 1) + " кВ·А" } ?? "Перевірте ввод",
            tint: .green
        )
    }

    @ViewBuilder
    private func layout(for width: CGFloat) -> some View {
        if width >= 1200 {
            HStack(alignment: .top, spacing: 20) {
                inputColumn
                    .frame(maxWidth: 560)
                resultsColumn
                    .frame(maxWidth: .infinity)
            }
        } else {
            VStack(alignment: .leading, spacing: 20) {
                inputColumn
                resultsColumn
            }
        }
    }

    private var inputColumn: some View {
        VStack(alignment: .leading, spacing: 20) {
            controlsCard
            assumptionsCard
            setupCard
            feederEquipmentCard
            largeEquipmentCard
            hiddenReserveCard
        }
    }

    private var controlsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Сценарій розрахунку")
                .font(.title3.weight(.semibold))

            Text("Контрольний приклад із PDF завантажений за замовчуванням. Варіанти 0-9 змінюють лише параметри з таблиці 6.8: потужність шліфувального верстата, Кв полірувального верстата та tgφ циркулярної пили.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Picker("Набір даних", selection: $selectedPreset) {
                ForEach(Task6Preset.allCases) { preset in
                    Text(preset.title).tag(preset)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: selectedPreset) { newValue in
                applyPreset(newValue)
            }

            HStack(spacing: 12) {
                Button("Контрольний приклад") {
                    selectedPreset = .control
                    applyPreset(.control)
                }
                .buttonStyle(.borderedProminent)

                Button("Очистити") {
                    resetToEmpty()
                }
                .buttonStyle(.bordered)
            }
        }
        .cardStyle()
    }

    private var assumptionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Формули та прийняті допущення", systemImage: "function")
                .font(.headline)

            Text("Для окремих ЕП використовуємо Iр = n·Pн / (√3·Uн·cosφ·ηн). Для групи знаходимо Σ(n·Pн), Σ(n·Pн·Кв), Σ(n·Pн·Кв·tgφ), Σ(n·Pн²), далі визначаємо Кв, nе, Kр та розрахункові Pp, Qp, Sp, Ip.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Text("Табличні значення Kр для T0 = 10 хв і T0 = 2.5 год вбудовані прямо в застосунок. Для шин ТП реактивне навантаження відтворюється за алгоритмом контрольного прикладу PDF: Qp = Kр · Σ(n·Pн·Кв·tgφ).")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Text("У таблицях 6.6-6.7 частина сумарного навантаження цеху не розгорнута в окремі рядки, тому нижче є редагований агрегований резерв. Саме він дозволяє збігтися з контрольними результатами на шинах ТП.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .cardStyle()
    }

    private var setupCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Параметри мережі")
                .font(.title3.weight(.semibold))

            LazyVGrid(columns: inputColumns, spacing: 14) {
                ParameterFieldCard(
                    title: "Кількість цехів",
                    subtitle: "Скільки типових ШР працює від ТП",
                    unit: "шт",
                    symbol: "building.2.fill",
                    tint: .blue,
                    text: $feederCount
                )

                ParameterFieldCard(
                    title: "Напруга шин",
                    subtitle: "Напруга навантаження Uн",
                    unit: "кВ",
                    symbol: "bolt.fill",
                    tint: .orange,
                    text: $busVoltageKV
                )
            }
        }
        .cardStyle()
    }

    private var feederEquipmentCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Типовий цеховий ШР")
                .font(.title3.weight(.semibold))

            Text("Редагуйте склад одного типового ШР. Нижче одразу видно проміжні суми, розрахункові струми окремих ЕП та вплив кожного рядка на групове навантаження.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            ForEach($feederEquipment) { $draft in
                EquipmentEditorCard(draft: $draft)
            }
        }
        .cardStyle()
    }

    private var largeEquipmentCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Крупні ЕП від ТП")
                .font(.title3.weight(.semibold))

            Text("Ці навантаження додаються безпосередньо до шин трансформаторної підстанції.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            ForEach($largeEquipment) { $draft in
                EquipmentEditorCard(draft: $draft)
            }
        }
        .cardStyle()
    }

    private var hiddenReserveCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Агрегований резерв цеху")
                .font(.title3.weight(.semibold))

            Text("Редагований підсумковий блок для навантажень, які присутні в сумарному результаті контрольного прикладу, але не деталізовані окремими рядками на сторінках із таблицями.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            LazyVGrid(columns: inputColumns, spacing: 14) {
                ParameterFieldCard(title: "n", subtitle: "Кількість додаткових ЕП", unit: "шт", symbol: "number.circle.fill", tint: .teal, text: $hiddenReserve.equipmentCount)
                ParameterFieldCard(title: "Σn·Pн", subtitle: "Сумарна номінальна потужність", unit: "кВт", symbol: "sum", tint: .blue, text: $hiddenReserve.nominalPowerTotalKW)
                ParameterFieldCard(title: "Σn·Pн·Кв", subtitle: "Зважене активне навантаження", unit: "кВт", symbol: "chart.bar.fill", tint: .orange, text: $hiddenReserve.weightedActivePowerKW)
                ParameterFieldCard(title: "Σn·Pн·Кв·tgφ", subtitle: "Зважене реактивне навантаження", unit: "квар", symbol: "waveform.path.ecg", tint: .purple, text: $hiddenReserve.weightedReactivePowerKVAR)
                ParameterFieldCard(title: "Σn·Pн²", subtitle: "Для оцінки nе", unit: "кВт²", symbol: "function", tint: .green, text: $hiddenReserve.squaredNominalPowerSum)
            }
        }
        .cardStyle()
    }

    @ViewBuilder
    private var resultsColumn: some View {
        if let calculation {
            VStack(alignment: .leading, spacing: 20) {
                feederResultsCard(calculation: calculation)
                workshopCompositionCard(calculation: calculation)
                workshopResultsCard(calculation: calculation)
                comparisonCard(calculation: calculation)
            }
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text("Перевірте введені дані")
                    .font(.title3.weight(.semibold))
                Text("Усі числові поля мають містити додатні значення. Допускаються як крапки, так і коми.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .cardStyle()
        }
    }

    private func feederResultsCard(calculation: WorkshopLoadCalculation) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Результати для типового ШР")
                .font(.title3.weight(.semibold))

            LazyVGrid(columns: metricColumns, spacing: 14) {
                MetricCard(title: "Кв", value: calculation.feeder.usageFactor.formattedValue(precision: 4), subtitle: "Груповий коефіцієнт використання", tint: .orange)
                MetricCard(title: "nе", value: calculation.feeder.effectiveCountDisplay, subtitle: "Ефективна кількість ЕП для таблиці Kр", tint: .teal)
                MetricCard(title: "Kр", value: calculation.feeder.maximumCoefficient.formattedValue(precision: 2), subtitle: "T0 = 10 хв, стовпець Кв ≈ " + calculation.feeder.usageColumnLabel, tint: .blue)
                MetricCard(title: "Pp", value: calculation.feeder.activeLoadKW.formattedValue(precision: 2) + " кВт", subtitle: "Розрахункове активне навантаження", tint: .red)
                MetricCard(title: "Qp", value: calculation.feeder.reactiveLoadKVAR.formattedValue(precision: 3) + " квар", subtitle: "Розрахункове реактивне навантаження", tint: .purple)
                MetricCard(title: "Sp", value: calculation.feeder.apparentPowerKVA.formattedValue(precision: 3) + " кВ·А", subtitle: "Повна потужність", tint: .green)
                MetricCard(title: "Ip", value: calculation.feeder.groupCurrentA.formattedValue(precision: 2) + " А", subtitle: "Розрахунковий груповий струм", tint: .indigo)
                MetricCard(title: "Σn·Pн", value: calculation.feeder.totals.nominalPowerKW.formattedValue(precision: 0) + " кВт", subtitle: "Сумарна номінальна потужність ШР", tint: .mint)
            }
        }
        .cardStyle()
    }

    private func workshopCompositionCard(calculation: WorkshopLoadCalculation) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Склад навантаження цеху")
                .font(.title3.weight(.semibold))

            LazyVGrid(columns: metricColumns, spacing: 14) {
                MetricCard(title: "Типові ШР", value: calculation.visibleWorkshopTotals.nominalPowerKW.formattedValue(precision: 0) + " кВт", subtitle: "\(calculation.feederCount) × типовий ШР", tint: .orange)
                MetricCard(title: "Крупні ЕП", value: calculation.largeTotals.nominalPowerKW.formattedValue(precision: 0) + " кВт", subtitle: "Від ТП напряму", tint: .blue)
                MetricCard(title: "Резерв", value: calculation.hiddenReserve.nominalPowerKW.formattedValue(precision: 0) + " кВт", subtitle: "Агрегований блок із контрольного прикладу", tint: .green)
                MetricCard(title: "Σn·Pн", value: calculation.workshop.totals.nominalPowerKW.formattedValue(precision: 0) + " кВт", subtitle: "Підсумкова номінальна потужність цеху", tint: .red)
                MetricCard(title: "Σn·Pн·Кв", value: calculation.workshop.totals.weightedActiveKW.formattedValue(precision: 2) + " кВт", subtitle: "Активна сума до застосування Kр", tint: .purple)
                MetricCard(title: "Σn·Pн·Кв·tgφ", value: calculation.workshop.totals.weightedReactiveKVAR.formattedValue(precision: 3) + " квар", subtitle: "Реактивна сума до застосування Kр", tint: .indigo)
            }
        }
        .cardStyle()
    }

    private func workshopResultsCard(calculation: WorkshopLoadCalculation) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Результати на шинах ТП")
                .font(.title3.weight(.semibold))

            LazyVGrid(columns: metricColumns, spacing: 14) {
                MetricCard(title: "Кв", value: calculation.workshop.usageFactor.formattedValue(precision: 4), subtitle: "Для цеху в цілому", tint: .orange)
                MetricCard(title: "nе", value: calculation.workshop.effectiveCountDisplay, subtitle: "Група для таблиці Kр", tint: .teal)
                MetricCard(title: "Kр", value: calculation.workshop.maximumCoefficient.formattedValue(precision: 2), subtitle: "T0 = 2.5 год, стовпець Кв ≈ " + calculation.workshop.usageColumnLabel, tint: .blue)
                MetricCard(title: "Pp", value: calculation.workshop.activeLoadKW.formattedValue(precision: 1) + " кВт", subtitle: "Розрахункове активне навантаження шин ТП", tint: .red)
                MetricCard(title: "Qp", value: calculation.workshop.reactiveLoadKVAR.formattedValue(precision: 1) + " квар", subtitle: "Алгоритм контрольного прикладу PDF", tint: .purple)
                MetricCard(title: "Sp", value: calculation.workshop.apparentPowerKVA.formattedValue(precision: 1) + " кВ·А", subtitle: "Повна потужність на шинах ТП", tint: .green)
                MetricCard(title: "Ip", value: calculation.workshop.groupCurrentA.formattedValue(precision: 2) + " А", subtitle: "Розрахунковий струм на шинах 0.38 кВ", tint: .indigo)
                MetricCard(title: "Σn·Pн²", value: calculation.workshop.totals.squaredNominalPower.formattedValue(precision: 0), subtitle: "Використано для оцінки nе", tint: .mint)
            }

            Divider()

            Text("Розрахункові струми окремих ЕП")
                .font(.headline)

            LazyVGrid(columns: metricColumns, spacing: 14) {
                ForEach(calculation.rowResults) { row in
                    MetricCard(
                        title: row.title,
                        value: row.currentA.formattedValue(precision: 1) + " А",
                        subtitle: "n·Pн = " + row.nominalPowerTotalKW.formattedValue(precision: 0) + " кВт; Кв-внесок = " + row.weightedActiveKW.formattedValue(precision: 2) + " кВт",
                        tint: row.tint
                    )
                }
            }
        }
        .cardStyle()
    }

    private func comparisonCard(calculation: WorkshopLoadCalculation) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Контрольний приклад PDF")
                .font(.title3.weight(.semibold))

            Text("Ці значення взяті зі сторінки 21 PDF. За замовчуванням застосунок відтворює їх через контрольний набір даних і агрегований резерв цеху.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            LazyVGrid(columns: metricColumns, spacing: 14) {
                MetricCard(title: "ШР Kв", value: calculation.feeder.usageFactor.formattedValue(precision: 4), subtitle: "Очікування PDF: 0.2086", tint: .orange)
                MetricCard(title: "ШР Kр", value: calculation.feeder.maximumCoefficient.formattedValue(precision: 2), subtitle: "Очікування PDF: 1.25", tint: .blue)
                MetricCard(title: "ШР Pp", value: calculation.feeder.activeLoadKW.formattedValue(precision: 2) + " кВт", subtitle: "Очікування PDF: 118.95 кВт", tint: .red)
                MetricCard(title: "ШР Qp", value: calculation.feeder.reactiveLoadKVAR.formattedValue(precision: 3) + " квар", subtitle: "Очікування PDF: 107.302 квар", tint: .purple)
                MetricCard(title: "ТП Pp", value: calculation.workshop.activeLoadKW.formattedValue(precision: 1) + " кВт", subtitle: "Очікування PDF: 526.4 кВт", tint: .green)
                MetricCard(title: "ТП Qp", value: calculation.workshop.reactiveLoadKVAR.formattedValue(precision: 1) + " квар", subtitle: "Очікування PDF: 459.9 квар", tint: .indigo)
                MetricCard(title: "ТП Sp", value: calculation.workshop.apparentPowerKVA.formattedValue(precision: 1) + " кВ·А", subtitle: "Очікування PDF: 699 кВ·А", tint: .mint)
                MetricCard(title: "ТП Ip", value: calculation.workshop.groupCurrentA.formattedValue(precision: 2) + " А", subtitle: "Очікування PDF: 1385.26 А", tint: .pink)
            }
        }
        .cardStyle()
    }

    private func applyPreset(_ preset: Task6Preset) {
        feederCount = "3"
        busVoltageKV = "0.38"
        hiddenReserve = .controlExample
        feederEquipment = EquipmentDraft.controlFeederEquipment
        largeEquipment = EquipmentDraft.controlLargeEquipment

        guard let variant = preset.variant else {
            return
        }

        updateEquipment(id: "grinder", in: &feederEquipment) { row in
            row.nominalPowerKW = variant.grinderNominalPower.formattedValue(precision: 0)
        }
        updateEquipment(id: "polisher", in: &feederEquipment) { row in
            row.utilizationFactor = variant.polisherUtilizationFactor.formattedValue(precision: 2)
        }
        updateEquipment(id: "circularSaw", in: &feederEquipment) { row in
            row.reactivePowerFactor = variant.circularSawReactiveFactor.formattedValue(precision: 2)
        }
    }

    private func resetToEmpty() {
        feederCount = ""
        busVoltageKV = ""
        hiddenReserve = .empty
        feederEquipment = EquipmentDraft.controlFeederEquipment.map(\.emptyCopy)
        largeEquipment = EquipmentDraft.controlLargeEquipment.map(\.emptyCopy)
    }

    private func updateEquipment(id: String, in rows: inout [EquipmentDraft], update: (inout EquipmentDraft) -> Void) {
        guard let index = rows.firstIndex(where: { $0.id == id }) else {
            return
        }
        update(&rows[index])
    }

    private func headerPill(title: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
            Text(value)
                .font(.subheadline.weight(.medium))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var inputColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 150), spacing: 14)]
    }

    private var metricColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 220), spacing: 14)]
    }

    private var backgroundGradient: some View {
        LinearGradient(
            colors: [
                Color(red: 0.95, green: 0.93, blue: 0.89),
                Color(red: 0.88, green: 0.92, blue: 0.95),
                Color(red: 0.97, green: 0.96, blue: 0.93)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
}

private enum Task6Preset: String, CaseIterable, Identifiable {
    case control
    case variant1
    case variant2
    case variant3
    case variant4
    case variant5
    case variant6
    case variant7
    case variant8
    case variant9
    case variant0

    var id: String { rawValue }

    var title: String {
        switch self {
        case .control:
            "Контрольний приклад"
        case .variant1:
            "Варіант 1"
        case .variant2:
            "Варіант 2"
        case .variant3:
            "Варіант 3"
        case .variant4:
            "Варіант 4"
        case .variant5:
            "Варіант 5"
        case .variant6:
            "Варіант 6"
        case .variant7:
            "Варіант 7"
        case .variant8:
            "Варіант 8"
        case .variant9:
            "Варіант 9"
        case .variant0:
            "Варіант 0"
        }
    }

    var variant: Task6Variant? {
        switch self {
        case .control:
            nil
        case .variant1:
            Task6Variant(grinderNominalPower: 20, polisherUtilizationFactor: 0.21, circularSawReactiveFactor: 1.55)
        case .variant2:
            Task6Variant(grinderNominalPower: 21, polisherUtilizationFactor: 0.22, circularSawReactiveFactor: 1.56)
        case .variant3:
            Task6Variant(grinderNominalPower: 22, polisherUtilizationFactor: 0.23, circularSawReactiveFactor: 1.57)
        case .variant4:
            Task6Variant(grinderNominalPower: 23, polisherUtilizationFactor: 0.24, circularSawReactiveFactor: 1.58)
        case .variant5:
            Task6Variant(grinderNominalPower: 24, polisherUtilizationFactor: 0.25, circularSawReactiveFactor: 1.59)
        case .variant6:
            Task6Variant(grinderNominalPower: 25, polisherUtilizationFactor: 0.26, circularSawReactiveFactor: 1.61)
        case .variant7:
            Task6Variant(grinderNominalPower: 26, polisherUtilizationFactor: 0.27, circularSawReactiveFactor: 1.62)
        case .variant8:
            Task6Variant(grinderNominalPower: 27, polisherUtilizationFactor: 0.28, circularSawReactiveFactor: 1.63)
        case .variant9:
            Task6Variant(grinderNominalPower: 28, polisherUtilizationFactor: 0.29, circularSawReactiveFactor: 1.64)
        case .variant0:
            Task6Variant(grinderNominalPower: 29, polisherUtilizationFactor: 0.31, circularSawReactiveFactor: 1.65)
        }
    }
}

private struct Task6Variant {
    let grinderNominalPower: Double
    let polisherUtilizationFactor: Double
    let circularSawReactiveFactor: Double
}

private struct EquipmentDraft: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let symbol: String
    let tint: Color
    var efficiency: String
    var powerFactor: String
    var voltageKV: String
    var quantity: String
    var nominalPowerKW: String
    var utilizationFactor: String
    var reactivePowerFactor: String

    var parsedValues: EquipmentValues? {
        guard
            let efficiency = parse(efficiency),
            let powerFactor = parse(powerFactor),
            let voltageKV = parse(voltageKV),
            let quantity = parse(quantity),
            let nominalPowerKW = parse(nominalPowerKW),
            let utilizationFactor = parse(utilizationFactor),
            let reactivePowerFactor = parse(reactivePowerFactor)
        else {
            return nil
        }

        return EquipmentValues(
            id: id,
            title: title,
            subtitle: subtitle,
            tint: tint,
            efficiency: efficiency,
            powerFactor: powerFactor,
            voltageKV: voltageKV,
            quantity: quantity,
            nominalPowerKW: nominalPowerKW,
            utilizationFactor: utilizationFactor,
            reactivePowerFactor: reactivePowerFactor
        )
    }

    var emptyCopy: EquipmentDraft {
        EquipmentDraft(
            id: id,
            title: title,
            subtitle: subtitle,
            symbol: symbol,
            tint: tint,
            efficiency: "",
            powerFactor: "",
            voltageKV: "",
            quantity: "",
            nominalPowerKW: "",
            utilizationFactor: "",
            reactivePowerFactor: ""
        )
    }

    static let controlFeederEquipment: [EquipmentDraft] = [
        EquipmentDraft(id: "grinder", title: "Шліфувальний верстат", subtitle: "(1-4)", symbol: "gearshape.2.fill", tint: .orange, efficiency: "0.92", powerFactor: "0.9", voltageKV: "0.38", quantity: "4", nominalPowerKW: "20", utilizationFactor: "0.15", reactivePowerFactor: "1.33"),
        EquipmentDraft(id: "drill", title: "Свердлильний верстат", subtitle: "(5-6)", symbol: "screwdriver.fill", tint: .blue, efficiency: "0.92", powerFactor: "0.9", voltageKV: "0.38", quantity: "2", nominalPowerKW: "14", utilizationFactor: "0.12", reactivePowerFactor: "1.0"),
        EquipmentDraft(id: "planer", title: "Фугувальний верстат", subtitle: "(9-12)", symbol: "rectangle.compress.vertical", tint: .green, efficiency: "0.92", powerFactor: "0.9", voltageKV: "0.38", quantity: "4", nominalPowerKW: "42", utilizationFactor: "0.15", reactivePowerFactor: "1.33"),
        EquipmentDraft(id: "circularSaw", title: "Циркулярна пила", subtitle: "(13)", symbol: "circle.hexagongrid.fill", tint: .red, efficiency: "0.92", powerFactor: "0.9", voltageKV: "0.38", quantity: "1", nominalPowerKW: "36", utilizationFactor: "0.3", reactivePowerFactor: "1.52"),
        EquipmentDraft(id: "press", title: "Прес", subtitle: "(16)", symbol: "arrow.down.square.fill", tint: .purple, efficiency: "0.92", powerFactor: "0.9", voltageKV: "0.38", quantity: "1", nominalPowerKW: "20", utilizationFactor: "0.5", reactivePowerFactor: "0.75"),
        EquipmentDraft(id: "polisher", title: "Полірувальний верстат", subtitle: "(24)", symbol: "sparkles", tint: .pink, efficiency: "0.92", powerFactor: "0.9", voltageKV: "0.38", quantity: "1", nominalPowerKW: "40", utilizationFactor: "0.2", reactivePowerFactor: "1.0"),
        EquipmentDraft(id: "milling", title: "Фрезерний верстат", subtitle: "(26-27)", symbol: "hammer.fill", tint: .indigo, efficiency: "0.92", powerFactor: "0.9", voltageKV: "0.38", quantity: "2", nominalPowerKW: "32", utilizationFactor: "0.2", reactivePowerFactor: "1.0"),
        EquipmentDraft(id: "fan", title: "Вентилятор", subtitle: "(36)", symbol: "fan.fill", tint: .teal, efficiency: "0.92", powerFactor: "0.9", voltageKV: "0.38", quantity: "1", nominalPowerKW: "20", utilizationFactor: "0.65", reactivePowerFactor: "0.75")
    ]

    static let controlLargeEquipment: [EquipmentDraft] = [
        EquipmentDraft(id: "weldingTransformer", title: "Зварювальний трансформатор", subtitle: "Від ТП", symbol: "bolt.circle.fill", tint: .orange, efficiency: "0.92", powerFactor: "0.9", voltageKV: "0.38", quantity: "2", nominalPowerKW: "100", utilizationFactor: "0.2", reactivePowerFactor: "3.0"),
        EquipmentDraft(id: "dryingCabinet", title: "Сушильна шафа", subtitle: "Від ТП", symbol: "cabinet.fill", tint: .blue, efficiency: "0.92", powerFactor: "0.9", voltageKV: "0.38", quantity: "2", nominalPowerKW: "120", utilizationFactor: "0.8", reactivePowerFactor: "0.0")
    ]
}

private struct EquipmentValues {
    let id: String
    let title: String
    let subtitle: String
    let tint: Color
    let efficiency: Double
    let powerFactor: Double
    let voltageKV: Double
    let quantity: Double
    let nominalPowerKW: Double
    let utilizationFactor: Double
    let reactivePowerFactor: Double
}

private struct HiddenLoadDraft {
    var equipmentCount: String
    var nominalPowerTotalKW: String
    var weightedActivePowerKW: String
    var weightedReactivePowerKVAR: String
    var squaredNominalPowerSum: String

    static let controlExample = HiddenLoadDraft(
        equipmentCount: "29",
        nominalPowerTotalKW: "522",
        weightedActivePowerKW: "234.52",
        weightedReactivePowerKVAR: "215.094",
        squaredNominalPowerSum: "3223"
    )

    static let empty = HiddenLoadDraft(
        equipmentCount: "",
        nominalPowerTotalKW: "",
        weightedActivePowerKW: "",
        weightedReactivePowerKVAR: "",
        squaredNominalPowerSum: ""
    )

    var parsedValues: EquipmentTotals? {
        guard
            let equipmentCount = parse(equipmentCount),
            let nominalPowerTotalKW = parse(nominalPowerTotalKW),
            let weightedActivePowerKW = parse(weightedActivePowerKW),
            let weightedReactivePowerKVAR = parse(weightedReactivePowerKVAR),
            let squaredNominalPowerSum = parse(squaredNominalPowerSum),
            equipmentCount >= 0,
            nominalPowerTotalKW >= 0,
            weightedActivePowerKW >= 0,
            weightedReactivePowerKVAR >= 0,
            squaredNominalPowerSum >= 0
        else {
            return nil
        }

        return EquipmentTotals(
            equipmentCount: equipmentCount,
            nominalPowerKW: nominalPowerTotalKW,
            weightedActiveKW: weightedActivePowerKW,
            weightedReactiveKVAR: weightedReactivePowerKVAR,
            squaredNominalPower: squaredNominalPowerSum
        )
    }
}

private struct EquipmentLoadResult: Identifiable {
    let id: String
    let title: String
    let currentA: Double
    let nominalPowerTotalKW: Double
    let weightedActiveKW: Double
    let weightedReactiveKVAR: Double
    let squaredNominalPower: Double
    let tint: Color

    init?(values: EquipmentValues) {
        guard
            values.efficiency > 0,
            values.powerFactor > 0,
            values.voltageKV > 0,
            values.quantity > 0,
            values.nominalPowerKW > 0,
            values.utilizationFactor >= 0,
            values.reactivePowerFactor >= 0
        else {
            return nil
        }

        let nominalTotal = values.quantity * values.nominalPowerKW

        id = values.id
        title = values.title
        currentA = nominalTotal / (sqrt(3) * values.voltageKV * values.powerFactor * values.efficiency)
        nominalPowerTotalKW = nominalTotal
        weightedActiveKW = nominalTotal * values.utilizationFactor
        weightedReactiveKVAR = nominalTotal * values.utilizationFactor * values.reactivePowerFactor
        squaredNominalPower = values.quantity * values.nominalPowerKW * values.nominalPowerKW
        tint = values.tint
    }
}

private struct EquipmentTotals {
    let equipmentCount: Double
    let nominalPowerKW: Double
    let weightedActiveKW: Double
    let weightedReactiveKVAR: Double
    let squaredNominalPower: Double

    static let zero = EquipmentTotals(
        equipmentCount: 0,
        nominalPowerKW: 0,
        weightedActiveKW: 0,
        weightedReactiveKVAR: 0,
        squaredNominalPower: 0
    )

    func adding(_ other: EquipmentTotals) -> EquipmentTotals {
        EquipmentTotals(
            equipmentCount: equipmentCount + other.equipmentCount,
            nominalPowerKW: nominalPowerKW + other.nominalPowerKW,
            weightedActiveKW: weightedActiveKW + other.weightedActiveKW,
            weightedReactiveKVAR: weightedReactiveKVAR + other.weightedReactiveKVAR,
            squaredNominalPower: squaredNominalPower + other.squaredNominalPower
        )
    }

    func scaled(by factor: Double) -> EquipmentTotals {
        EquipmentTotals(
            equipmentCount: equipmentCount * factor,
            nominalPowerKW: nominalPowerKW * factor,
            weightedActiveKW: weightedActiveKW * factor,
            weightedReactiveKVAR: weightedReactiveKVAR * factor,
            squaredNominalPower: squaredNominalPower * factor
        )
    }
}

private struct GroupLoadCalculation {
    let totals: EquipmentTotals
    let usageFactor: Double
    let effectiveCountRaw: Double
    let effectiveCountDisplay: String
    let maximumCoefficient: Double
    let usageColumnLabel: String
    let activeLoadKW: Double
    let reactiveLoadKVAR: Double
    let apparentPowerKVA: Double
    let groupCurrentA: Double

    init?(level: LoadLevel, totals: EquipmentTotals, voltageKV: Double) {
        guard totals.nominalPowerKW > 0, totals.squaredNominalPower > 0, voltageKV > 0 else {
            return nil
        }

        let usageFactor = totals.weightedActiveKW / totals.nominalPowerKW
        let effectiveCountRaw = (totals.nominalPowerKW * totals.nominalPowerKW) / totals.squaredNominalPower

        guard usageFactor > 0, effectiveCountRaw > 0 else {
            return nil
        }

        let lookup = level.lookup(usageFactor: usageFactor, effectiveCountRaw: effectiveCountRaw)
        let activeLoad = lookup.coefficient * totals.weightedActiveKW

        let reactiveLoad: Double
        switch level {
        case .feeder:
            reactiveLoad = effectiveCountRaw <= 10 ? 1.1 * totals.weightedReactiveKVAR : totals.weightedReactiveKVAR
        case .workshop:
            reactiveLoad = lookup.coefficient * totals.weightedReactiveKVAR
        }

        self.totals = totals
        self.usageFactor = usageFactor
        self.effectiveCountRaw = effectiveCountRaw
        self.effectiveCountDisplay = lookup.effectiveCountLabel
        self.maximumCoefficient = lookup.coefficient
        self.usageColumnLabel = lookup.usageColumnLabel
        activeLoadKW = activeLoad
        reactiveLoadKVAR = reactiveLoad
        apparentPowerKVA = hypot(activeLoad, reactiveLoad)
        groupCurrentA = activeLoad / voltageKV
    }
}

private enum LoadLevel {
    case feeder
    case workshop

    func lookup(usageFactor: Double, effectiveCountRaw: Double) -> CoefficientLookupResult {
        switch self {
        case .feeder:
            return feederLookup(usageFactor: usageFactor, effectiveCountRaw: effectiveCountRaw)
        case .workshop:
            return workshopLookup(usageFactor: usageFactor, effectiveCountRaw: effectiveCountRaw)
        }
    }

    private func feederLookup(usageFactor: Double, effectiveCountRaw: Double) -> CoefficientLookupResult {
        let columns = [0.1, 0.15, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8]
        let selectedColumn = nearestColumn(to: usageFactor, in: columns)
        let table: [(Double, [Double])] = [
            (1, [8.00, 5.33, 4.00, 2.67, 2.00, 1.60, 1.33, 1.14, 1.00]),
            (2, [6.22, 4.33, 3.39, 2.45, 1.98, 1.60, 1.33, 1.14, 1.00]),
            (3, [4.06, 2.89, 2.31, 1.74, 1.45, 1.34, 1.22, 1.14, 1.00]),
            (4, [3.24, 2.35, 1.91, 1.47, 1.25, 1.21, 1.12, 1.06, 1.00]),
            (5, [2.84, 2.09, 1.72, 1.35, 1.16, 1.16, 1.08, 1.03, 1.00]),
            (6, [2.64, 1.96, 1.62, 1.28, 1.14, 1.13, 1.06, 1.01, 1.00]),
            (7, [2.49, 1.86, 1.54, 1.23, 1.12, 1.10, 1.04, 1.00, 1.00]),
            (8, [2.37, 1.78, 1.48, 1.19, 1.10, 1.08, 1.02, 1.00, 1.00]),
            (9, [2.27, 1.71, 1.43, 1.16, 1.09, 1.07, 1.01, 1.00, 1.00]),
            (10, [2.18, 1.65, 1.39, 1.13, 1.07, 1.05, 1.00, 1.00, 1.00]),
            (12, [2.04, 1.56, 1.32, 1.08, 1.05, 1.03, 1.00, 1.00, 1.00]),
            (14, [1.94, 1.49, 1.27, 1.05, 1.02, 1.00, 1.00, 1.00, 1.00]),
            (16, [1.85, 1.43, 1.23, 1.02, 1.00, 1.00, 1.00, 1.00, 1.00]),
            (18, [1.78, 1.39, 1.19, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00]),
            (20, [1.72, 1.35, 1.16, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00]),
            (25, [1.60, 1.27, 1.10, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00]),
            (30, [1.51, 1.21, 1.05, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00]),
            (35, [1.44, 1.16, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00]),
            (40, [1.40, 1.13, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00]),
            (50, [1.30, 1.07, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00]),
            (60, [1.25, 1.03, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00]),
            (80, [1.16, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00]),
            (100, [1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00, 1.00])
        ]

        let selectedEffectiveCount = ceil(effectiveCountRaw)
        let coefficient = interpolate(table: table, effectiveCount: selectedEffectiveCount, column: selectedColumn.index)

        return CoefficientLookupResult(
            coefficient: coefficient,
            effectiveCountLabel: selectedEffectiveCount.formattedValue(precision: 0),
            usageColumnLabel: selectedColumn.value.formattedValue(precision: 2)
        )
    }

    private func workshopLookup(usageFactor: Double, effectiveCountRaw: Double) -> CoefficientLookupResult {
        let columns = [0.1, 0.15, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7]
        let selectedColumn = nearestColumn(to: usageFactor, in: columns)
        let rows: [(ClosedRange<Double>?, String, [Double])] = [
            (1 ... 1, "1", [8.00, 5.33, 4.00, 2.67, 2.00, 1.60, 1.33, 1.14]),
            (2 ... 2, "2", [5.01, 3.44, 2.69, 1.90, 1.52, 1.24, 1.11, 1.00]),
            (3 ... 3, "3", [2.40, 2.17, 1.80, 1.42, 1.23, 1.14, 1.08, 1.00]),
            (4 ... 4, "4", [2.28, 1.73, 1.46, 1.19, 1.06, 1.04, 1.00, 0.97]),
            (5 ... 5, "5", [1.31, 1.12, 1.02, 1.00, 0.98, 0.96, 0.94, 0.93]),
            (6 ... 8, "6-8", [1.20, 1.00, 0.96, 0.95, 0.94, 0.93, 0.92, 0.91]),
            (9 ... 10, "9-10", [1.10, 0.97, 0.91, 0.90, 0.90, 0.90, 0.90, 0.90]),
            (10 ... 25, "10-25", [0.80, 0.80, 0.80, 0.85, 0.85, 0.85, 0.90, 0.90]),
            (25 ... 50, "25-50", [0.75, 0.75, 0.75, 0.75, 0.75, 0.80, 0.85, 0.85]),
            (51 ... .greatestFiniteMagnitude, ">50", [0.65, 0.65, 0.65, 0.70, 0.70, 0.75, 0.80, 0.80])
        ]

        let row = rows.first(where: { range, _, _ in
            guard let range else { return false }
            return range.contains(effectiveCountRaw)
        }) ?? rows.last!

        return CoefficientLookupResult(
            coefficient: row.2[selectedColumn.index],
            effectiveCountLabel: row.1,
            usageColumnLabel: selectedColumn.value >= 0.7 ? "≥0.7" : selectedColumn.value.formattedValue(precision: 2)
        )
    }

    private func nearestColumn(to value: Double, in columns: [Double]) -> (index: Int, value: Double) {
        let closest = columns.enumerated().min { lhs, rhs in
            abs(lhs.element - value) < abs(rhs.element - value)
        } ?? (0, columns[0])
        return (closest.offset, closest.element)
    }

    private func interpolate(table: [(Double, [Double])], effectiveCount: Double, column: Int) -> Double {
        if let exact = table.first(where: { $0.0 == effectiveCount }) {
            return exact.1[column]
        }

        guard let lower = table.last(where: { $0.0 < effectiveCount }) else {
            return table.first?.1[column] ?? 1
        }
        guard let upper = table.first(where: { $0.0 > effectiveCount }) else {
            return table.last?.1[column] ?? 1
        }

        let span = upper.0 - lower.0
        guard span > 0 else {
            return lower.1[column]
        }

        let progress = (effectiveCount - lower.0) / span
        return lower.1[column] + progress * (upper.1[column] - lower.1[column])
    }
}

private struct CoefficientLookupResult {
    let coefficient: Double
    let effectiveCountLabel: String
    let usageColumnLabel: String
}

private struct WorkshopLoadCalculation {
    let feederCount: Int
    let visibleWorkshopTotals: EquipmentTotals
    let largeTotals: EquipmentTotals
    let hiddenReserve: EquipmentTotals
    let feeder: GroupLoadCalculation
    let workshop: GroupLoadCalculation
    let rowResults: [EquipmentLoadResult]

    init?(
        feederCount: Int,
        busVoltageKV: Double,
        feederEquipment: [EquipmentValues],
        largeEquipment: [EquipmentValues],
        hiddenReserve: EquipmentTotals
    ) {
        guard feederCount > 0 else {
            return nil
        }

        let feederRows = feederEquipment.compactMap(EquipmentLoadResult.init)
        let largeRows = largeEquipment.compactMap(EquipmentLoadResult.init)

        guard feederRows.count == feederEquipment.count, largeRows.count == largeEquipment.count else {
            return nil
        }

        let feederTotals = feederRows.reduce(into: EquipmentTotals.zero) { partial, row in
            partial = partial.adding(
                EquipmentTotals(
                    equipmentCount: feederEquipment.first(where: { $0.id == row.id })?.quantity ?? 0,
                    nominalPowerKW: row.nominalPowerTotalKW,
                    weightedActiveKW: row.weightedActiveKW,
                    weightedReactiveKVAR: row.weightedReactiveKVAR,
                    squaredNominalPower: row.squaredNominalPower
                )
            )
        }

        let largeTotals = largeRows.reduce(into: EquipmentTotals.zero) { partial, row in
            partial = partial.adding(
                EquipmentTotals(
                    equipmentCount: largeEquipment.first(where: { $0.id == row.id })?.quantity ?? 0,
                    nominalPowerKW: row.nominalPowerTotalKW,
                    weightedActiveKW: row.weightedActiveKW,
                    weightedReactiveKVAR: row.weightedReactiveKVAR,
                    squaredNominalPower: row.squaredNominalPower
                )
            )
        }

        let visibleWorkshopTotals = feederTotals.scaled(by: Double(feederCount))
        let workshopTotals = visibleWorkshopTotals
            .adding(largeTotals)
            .adding(hiddenReserve)

        guard
            let feeder = GroupLoadCalculation(level: .feeder, totals: feederTotals, voltageKV: busVoltageKV),
            let workshop = GroupLoadCalculation(level: .workshop, totals: workshopTotals, voltageKV: busVoltageKV)
        else {
            return nil
        }

        self.feederCount = feederCount
        self.visibleWorkshopTotals = visibleWorkshopTotals
        self.largeTotals = largeTotals
        self.hiddenReserve = hiddenReserve
        self.feeder = feeder
        self.workshop = workshop
        rowResults = feederRows + largeRows
    }
}

private struct EquipmentEditorCard: View {
    @Binding var draft: EquipmentDraft

    private var calculation: EquipmentLoadResult? {
        draft.parsedValues.flatMap(EquipmentLoadResult.init)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: draft.symbol)
                    .font(.headline)
                    .foregroundStyle(draft.tint)
                    .frame(width: 34, height: 34)
                    .background(draft.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(draft.title)
                        .font(.headline)
                    Text(draft.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if let calculation {
                    Text(calculation.currentA.formattedValue(precision: 1) + " А")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(draft.tint)
                }
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 12)], spacing: 12) {
                InlineNumberField(title: "ηн", text: $draft.efficiency)
                InlineNumberField(title: "cosφ", text: $draft.powerFactor)
                InlineNumberField(title: "Uн, кВ", text: $draft.voltageKV)
                InlineNumberField(title: "n, шт", text: $draft.quantity)
                InlineNumberField(title: "Pн, кВт", text: $draft.nominalPowerKW)
                InlineNumberField(title: "Кв", text: $draft.utilizationFactor)
                InlineNumberField(title: "tgφ", text: $draft.reactivePowerFactor)
            }

            if let calculation {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                    ResultBadge(title: "n·Pн", value: calculation.nominalPowerTotalKW.formattedValue(precision: 0) + " кВт", tint: draft.tint)
                    ResultBadge(title: "n·Pн·Кв", value: calculation.weightedActiveKW.formattedValue(precision: 2) + " кВт", tint: draft.tint)
                    ResultBadge(title: "n·Pн·Кв·tgφ", value: calculation.weightedReactiveKVAR.formattedValue(precision: 3) + " квар", tint: draft.tint)
                    ResultBadge(title: "n·Pн²", value: calculation.squaredNominalPower.formattedValue(precision: 0), tint: draft.tint)
                }
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.76), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

private struct InlineNumberField: View {
    let title: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            TextField(title, text: $text)
                .textFieldStyle(.roundedBorder)
#if os(iOS)
                .keyboardType(.decimalPad)
#endif
        }
    }
}

private struct ResultBadge: View {
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
            Text(value)
                .font(.subheadline.weight(.medium))
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct ParameterFieldCard: View {
    let title: String
    let subtitle: String
    let unit: String
    let symbol: String
    let tint: Color
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.headline)
                    .foregroundStyle(tint)
                    .frame(width: 30, height: 30)
                    .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            TextField(unit, text: $text)
                .textFieldStyle(.roundedBorder)
#if os(iOS)
                .keyboardType(.decimalPad)
#endif

            Text(unit)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.78), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct MetricCard: View {
    let title: String
    let value: String
    let subtitle: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
            Text(value)
                .font(.title3.weight(.semibold))
                .minimumScaleFactor(0.8)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 122, alignment: .leading)
        .background(Color.white.opacity(0.82), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private extension View {
    func cardStyle() -> some View {
        self
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(Color.white.opacity(0.28), lineWidth: 1)
            )
    }
}

private extension Double {
    func formattedValue(precision: Int) -> String {
        formatted(
            .number
                .grouping(.never)
                .precision(.fractionLength(0 ... precision))
        )
    }
}

private func parse(_ text: String) -> Double? {
    let normalized = text
        .replacingOccurrences(of: ",", with: ".")
        .trimmingCharacters(in: .whitespacesAndNewlines)

    guard !normalized.isEmpty else {
        return nil
    }

    return Double(normalized)
}

#Preview {
    ContentView()
}
