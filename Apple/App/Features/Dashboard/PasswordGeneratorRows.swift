import gryonixNexusCore
import SwiftUI

/// Generate button, options and strength meter for a password field
struct PasswordGeneratorRows: View {
    @Binding var password: String
    @Binding var revealed: Bool
    var saveable: String = ""
    var save: (() async -> Bool)?
    @AppStorage("passwordGenerator.length") private var length = PasswordOptions.defaultLength
    @AppStorage("passwordGenerator.uppercase") private var uppercase = true
    @AppStorage("passwordGenerator.lowercase") private var lowercase = true
    @AppStorage("passwordGenerator.digits") private var digits = true
    @AppStorage("passwordGenerator.symbols") private var symbols = true
    @AppStorage("passwordGenerator.avoidLookAlikes") private var avoidLookAlikes = false
    @State private var expanded = PasswordGeneratorRows.startsExpanded

    private static var startsExpanded: Bool {
        #if DEBUG
        return DemoUsersScreen.mode == "add-generator"
        #else
        return false
        #endif
    }

    var body: some View {
        PasswordStrengthBar(password: password)
        Button {
            password = PasswordGenerator.generate(options)
            revealed = true
        } label: {
            Label("Generate a password", systemImage: "wand.and.stars")
        }
        .rowActionButtonStyle()
        if let save { SavePasswordButton(password: saveable, save: save) }
        DisclosureGroup("Password options", isExpanded: $expanded) { optionRows }
        #if DEBUG
        .onAppear { if Self.startsExpanded, password.isEmpty { password = "Summer2024!x"; revealed = true } }
        #endif
    }

    private var options: PasswordOptions {
        PasswordOptions(length: length, sets: enabledSets, avoidLookAlikes: avoidLookAlikes)
    }

    private var enabledSets: Set<PasswordOptions.CharacterSet> {
        var sets = Set<PasswordOptions.CharacterSet>()
        if uppercase { sets.insert(.uppercase) }
        if lowercase { sets.insert(.lowercase) }
        if digits { sets.insert(.digits) }
        if symbols { sets.insert(.symbols) }
        return sets
    }

    @ViewBuilder
    private var optionRows: some View {
        HStack {
            Text("Length")
            #if os(tvOS)
            Button("−") { length = max(PasswordOptions.lengthRange.lowerBound, length - 1) }
            Button("+") { length = min(PasswordOptions.lengthRange.upperBound, length + 1) }
            #else
            Slider(value: lengthBinding, in: Double(PasswordOptions.lengthRange.lowerBound)...Double(PasswordOptions.lengthRange.upperBound), step: 1)
            #endif
            Text(verbatim: "\(length)").monospacedDigit().frame(minWidth: 28, alignment: .trailing)
        }
        .accessibilityElement(children: .combine)
        setToggle("Uppercase", .uppercase, $uppercase)
        setToggle("Lowercase", .lowercase, $lowercase)
        setToggle("Digits", .digits, $digits)
        setToggle("Symbols", .symbols, $symbols)
        Toggle("Avoid look-alike characters", isOn: $avoidLookAlikes)
    }

    private var lengthBinding: Binding<Double> {
        Binding(get: { Double(length) }, set: { length = Int($0) })
    }

    private func setToggle(_ title: LocalizedStringKey, _ set: PasswordOptions.CharacterSet,
                           _ value: Binding<Bool>) -> some View {
        Toggle(title, isOn: Binding(
            get: { value.wrappedValue },
            set: { on in
                var next = options
                if next.setEnabled(set, on) { value.wrappedValue = next.isEnabled(set) }
            }
        ))
    }
}

/// Four-segment meter with a text label
struct PasswordStrengthBar: View {
    let password: String

    var body: some View {
        if let strength = PasswordStrength.rate(password) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    ForEach(0..<4, id: \.self) { index in
                        Capsule()
                            .fill(index <= strength.level ? strength.color : Color.secondary.opacity(0.25))
                            .frame(height: 6)
                    }
                }
                Text(strength.title).font(.caption).foregroundStyle(strength.color)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Password strength"))
            .accessibilityValue(strength.title)
        }
    }
}

private extension PasswordStrength {
    var level: Int {
        switch self {
        case .weak: return 0
        case .fair: return 1
        case .good: return 2
        case .strong: return 3
        }
    }

    var color: Color {
        switch self {
        case .weak: return .red
        case .fair: return .orange
        case .good: return Color(red: 0.62, green: 0.74, blue: 0.1)
        case .strong: return .green
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .weak: return "Weak"
        case .fair: return "Fair"
        case .good: return "Good"
        case .strong: return "Strong"
        }
    }
}
