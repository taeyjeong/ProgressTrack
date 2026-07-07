import SwiftUI

struct SessionSetupSheet: View {
    @Environment(SessionViewModel.self) private var vm
    @Environment(\.dismiss) private var dismiss

    @State private var sessionName = ""
    @State private var selectedCategoryKey: String = SessionCategory.development.rawValue
    @State private var selectedMode: SessionMode = .pomodoro
    @State private var hasFocusGoal = false
    @State private var goalHours = 1
    @State private var goalMinutesPart = 0
    @State private var intervalHours = 0
    @State private var intervalMinutesPart = 30
    @State private var taskText = ""
    @State private var tasks: [String] = []
    @State private var showAddCategory = false

    private var focusGoalMinutes: Int { goalHours * 60 + goalMinutesPart }
    private var focusIntervalMinutes: Int { intervalHours * 60 + intervalMinutesPart }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    nameField
                    categoryPicker
                    modePicker
                    if selectedMode == .custom {
                        focusIntervalSection
                    }
                    focusGoalSection
                    tasksSection
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .background(AppColors.background.ignoresSafeArea())
            .navigationTitle("New Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(AppColors.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start") { startSession() }
                        .fontWeight(.semibold)
                        .foregroundColor(sessionName.trimmingCharacters(in: .whitespaces).isEmpty ? AppColors.textSecondary : AppColors.primary)
                        .disabled(sessionName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .overlay {
            if showAddCategory {
                AddCategoryPopup(isPresented: $showAddCategory) { name, color, icon in
                    vm.addCustomCategory(name, color: color, icon: icon)
                    if let added = vm.customCategories.first(where: { $0.name == name.trimmingCharacters(in: .whitespaces) }) {
                        selectedCategoryKey = added.id
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .center)))
            }
        }
        .animation(.spring(duration: 0.22), value: showAddCategory)
    }

    // MARK: - Name

    private var nameField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("What are you working on?")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(AppColors.textSecondary)
                .textCase(.uppercase)
                .kerning(0.5)

            TextField("e.g. Build the login screen", text: $sessionName)
                .font(.system(size: 16))
                .foregroundStyle(AppColors.text)
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppColors.cardBackground)
                        .shadow(color: AppColors.cardShadow, radius: 4, y: 1)
                )
        }
        .padding(.top, 8)
    }

    // MARK: - Category

    private var categoryPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("Category")

            FlowLayout(spacing: 8) {
                ForEach(vm.availableCategories) { cat in
                    enumCategoryChip(cat)
                }
                ForEach(vm.customCategories) { cat in
                    customCategoryChip(cat)
                }
                addCategoryChip
            }
            .padding(.vertical, 4)
        }
        .onChange(of: vm.availableCategories) { _, cats in
            let keys = cats.map(\.rawValue)
            let customKeys = vm.customCategories.map(\.id)
            if !keys.contains(selectedCategoryKey) && !customKeys.contains(selectedCategoryKey) {
                selectedCategoryKey = cats.first?.rawValue ?? customKeys.first ?? ""
            }
        }
        .onChange(of: vm.customCategories) { _, cats in
            let ids = cats.map(\.id)
            let enumKeys = vm.availableCategories.map(\.rawValue)
            if !enumKeys.contains(selectedCategoryKey) && !ids.contains(selectedCategoryKey) {
                selectedCategoryKey = vm.availableCategories.first?.rawValue ?? ids.first ?? ""
            }
        }
    }

    private func enumCategoryChip(_ cat: SessionCategory) -> some View {
        let selected = selectedCategoryKey == cat.rawValue
        let canDelete = !vm.isCategoryUsed(cat)
        return HStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: cat.icon)
                    .font(.system(size: 12))
                Text(cat.rawValue)
                    .font(.system(size: 13, weight: .medium))
            }
            .contentShape(Rectangle())
            .onTapGesture { selectedCategoryKey = cat.rawValue }

            if canDelete {
                Divider()
                    .frame(width: 1, height: 14)
                    .background(selected ? Color.white.opacity(0.4) : cat.color.opacity(0.4))
                    .padding(.horizontal, 6)

                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .padding(.trailing, 2)
                    .contentShape(Rectangle())
                    .onTapGesture { vm.removeCategory(cat) }
            }
        }
        .foregroundColor(selected ? .white : cat.color)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(selected ? cat.color : cat.color.opacity(0.12))
        )
    }

    private func customCategoryChip(_ category: CustomCategory) -> some View {
        let selected = selectedCategoryKey == category.id
        let color = category.color
        let canDelete = !vm.isCustomCategoryUsed(category.id)
        return HStack(spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: category.icon)
                    .font(.system(size: 11))
                Text(category.name)
                    .font(.system(size: 13, weight: .medium))
            }
            .contentShape(Rectangle())
            .onTapGesture { selectedCategoryKey = category.id }

            if canDelete {
                Divider()
                    .frame(width: 1, height: 14)
                    .background(selected ? Color.white.opacity(0.4) : color.opacity(0.4))
                    .padding(.horizontal, 6)

                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .padding(.trailing, 2)
                    .contentShape(Rectangle())
                    .onTapGesture { vm.removeCustomCategory(category.id) }
            }
        }
        .foregroundColor(selected ? .white : color)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(selected ? color : color.opacity(0.12))
        )
    }

    private var addCategoryChip: some View {
        HStack(spacing: 5) {
            Image(systemName: "plus")
                .font(.system(size: 11, weight: .semibold))
            Text("Add Category")
                .font(.system(size: 13, weight: .medium))
        }
        .foregroundColor(AppColors.primary)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .stroke(AppColors.primary.opacity(0.4), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
        )
        .contentShape(Rectangle())
        .onTapGesture { showAddCategory = true }
    }

    // MARK: - Mode

    private var modePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("Mode")
            HStack(spacing: 10) {
                ForEach(SessionMode.allCases) { mode in
                    modeCard(mode)
                }
            }
        }
        .onChange(of: selectedMode) { _, newMode in
            if newMode == .open { hasFocusGoal = true }
        }
    }

    private func modeCard(_ mode: SessionMode) -> some View {
        let selected = selectedMode == mode
        return Button(action: { selectedMode = mode }) {
            VStack(spacing: 6) {
                Image(systemName: mode.icon)
                    .font(.system(size: 18))
                    .foregroundColor(selected ? AppColors.primary : AppColors.textSecondary)
                Text(mode.rawValue)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(selected ? AppColors.primary : AppColors.text)
                Text(mode.subtitle)
                    .font(.system(size: 10))
                    .foregroundColor(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 8)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(selected ? AppColors.primary.opacity(0.08) : AppColors.cardBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(selected ? AppColors.primary : AppColors.border, lineWidth: selected ? 1.5 : 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Focus Interval (Custom mode only)

    private var focusIntervalSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                sectionLabel("Focus Interval")
                Text("How long each focus interval lasts before a break")
                    .font(.system(size: 12))
                    .foregroundColor(AppColors.textSecondary)
            }
            timeWheelPicker(hours: $intervalHours, minutes: $intervalMinutesPart)
        }
    }

    // MARK: - Focus Goal

    private var focusGoalSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    sectionLabel("Focus Goal")
                    Text("Set a total time target for this session")
                        .font(.system(size: 12))
                        .foregroundColor(AppColors.textSecondary)
                }
                Spacer()
                Toggle("", isOn: $hasFocusGoal)
                    .labelsHidden()
                    .tint(AppColors.primary)
            }

            if hasFocusGoal {
                timeWheelPicker(hours: $goalHours, minutes: $goalMinutesPart)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.spring(duration: 0.25), value: hasFocusGoal)
        .animation(.spring(duration: 0.25), value: selectedMode)
    }

    private func timeWheelPicker(hours: Binding<Int>, minutes: Binding<Int>) -> some View {
        HStack(spacing: 0) {
            Picker("Hours", selection: hours) {
                ForEach(0..<9) { h in
                    Text("\(h) hr").tag(h)
                }
            }
            .pickerStyle(.wheel)
            .frame(maxWidth: .infinity)

            Picker("Minutes", selection: minutes) {
                ForEach([0, 15, 30, 45], id: \.self) { m in
                    Text("\(m) min").tag(m)
                }
            }
            .pickerStyle(.wheel)
            .frame(maxWidth: .infinity)
        }
        .frame(height: 120)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(AppColors.cardBackground)
                .shadow(color: AppColors.cardShadow, radius: 4, y: 1)
        )
    }

    // MARK: - Tasks

    private var tasksSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("Tasks (optional)")

            VStack(spacing: 8) {
                ForEach(tasks.indices, id: \.self) { idx in
                    HStack {
                        Image(systemName: "circle")
                            .foregroundColor(AppColors.border)
                            .font(.system(size: 16))
                        Text(tasks[idx])
                            .font(.system(size: 15))
                            .foregroundColor(AppColors.text)
                        Spacer()
                        Button(action: { tasks.remove(at: idx) }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 12))
                                .foregroundColor(AppColors.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(AppColors.cardBackground)
                    )
                }

                HStack(spacing: 10) {
                    TextField("Add a task...", text: $taskText)
                        .font(.system(size: 15))
                        .foregroundStyle(AppColors.text)
                        .onSubmit { addTask() }

                    if !taskText.trimmingCharacters(in: .whitespaces).isEmpty {
                        Button(action: addTask) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 22))
                                .foregroundColor(AppColors.primary)
                        }
                        .buttonStyle(.plain)
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(AppColors.cardBackground)
                        .shadow(color: AppColors.cardShadow, radius: 4, y: 1)
                )
                .animation(.spring(duration: 0.2), value: taskText.isEmpty)
            }
        }
    }

    // MARK: - Helpers

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(AppColors.textSecondary)
            .textCase(.uppercase)
            .kerning(0.5)
    }

    private func addTask() {
        let trimmed = taskText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        tasks.append(trimmed)
        taskText = ""
    }

    private func startSession() {
        let sessionTasks = tasks.map { SessionTask(title: $0) }
        let useGoal = hasFocusGoal

        let category: SessionCategory
        let customName: String?
        let customColor: Color?
        let customIcon: String?
        let customId: String?
        if let enumCat = SessionCategory(rawValue: selectedCategoryKey) {
            category = enumCat
            customName = nil
            customColor = nil
            customIcon = nil
            customId = nil
        } else if let custom = vm.customCategories.first(where: { $0.id == selectedCategoryKey }) {
            category = .other
            customId = custom.id
            customName = custom.name
            customColor = custom.color
            customIcon = custom.icon
        } else {
            category = .other
            customName = selectedCategoryKey.isEmpty ? nil : selectedCategoryKey
            customColor = vm.colorForCustomCategory(selectedCategoryKey)
            customIcon = vm.iconForCustomCategory(selectedCategoryKey)
            customId = selectedCategoryKey.isEmpty ? nil : selectedCategoryKey
        }

        let session = WorkSession(
            name: sessionName.trimmingCharacters(in: .whitespaces),
            category: category,
            customCategoryId: customId,
            customCategoryName: customName,
            customCategoryColor: customColor,
            customCategoryIcon: customIcon,
            mode: selectedMode,
            customIntervalMinutes: selectedMode == .custom ? max(15, focusIntervalMinutes) : nil,
            plannedDurationMinutes: useGoal ? max(15, focusGoalMinutes) : nil,
            startTime: Date(),
            tasks: sessionTasks
        )
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            vm.startSession(session)
        }
    }
}

// MARK: - Add Category Popup

struct AddCategoryPopup: View {
    @Binding var isPresented: Bool
    let onAdd: (String, Color, String) -> Void

    @State private var name = ""
    @State private var selectedColor: Color = AddCategoryPopup.colorOptions[0]
    @State private var selectedIcon: String = AddCategoryPopup.iconOptions[0]
    @FocusState private var focused: Bool

    static let colorOptions: [Color] = [
        Color(hex: "#007AFF"), Color(hex: "#FF6B35"), Color(hex: "#00C7BE"),
        Color(hex: "#AF52DE"), Color(hex: "#FF3B30"), Color(hex: "#34C759"),
        Color(hex: "#FF9500"), Color(hex: "#5856D6"), Color(hex: "#8E8E93"),
    ]

    static let iconOptions: [String] = [
        "tag.fill", "star.fill", "folder.fill", "book.fill",
        "heart.fill", "bolt.fill", "leaf.fill", "cart.fill",
        "person.2.fill", "gamecontroller.fill", "house.fill", "flag.fill",
    ]

    var body: some View {
        ZStack {
            AppColors.scrim
                .ignoresSafeArea()
                .onTapGesture { isPresented = false }

            VStack(spacing: 0) {
                VStack(spacing: 6) {
                    Text("Add Category")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(AppColors.text)
                    Text("Create a custom category for this session")
                        .font(.system(size: 13))
                        .foregroundColor(AppColors.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 26)
                .padding(.horizontal, 20)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        HStack(spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(selectedColor)
                                    .frame(width: 44, height: 44)
                                Image(systemName: selectedIcon)
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(.white)
                            }

                            TextField("e.g. Marketing, Planning...", text: $name)
                                .font(.system(size: 15))
                                .foregroundStyle(AppColors.text)
                                .padding(14)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(AppColors.background)
                                )
                                .focused($focused)
                                .onSubmit { submit() }
                        }

                        colorPicker
                        iconPicker
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                }
                .frame(maxHeight: 260)

                HStack(spacing: 12) {
                    Button("Cancel") {
                        isPresented = false
                    }
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(AppColors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(AppColors.border, lineWidth: 1)
                    )

                    Button("Add") {
                        submit()
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(trimmed.isEmpty ? AppColors.primary.opacity(0.4) : AppColors.primary)
                    )
                    .disabled(trimmed.isEmpty)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 26)
            }
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(AppColors.cardBackground)
                    .shadow(color: AppColors.modalShadow, radius: 24, y: 8)
            )
            .padding(.horizontal, 28)
        }
        .onAppear { focused = true }
    }

    private var colorPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            popupLabel("Color")
            FlowLayout(spacing: 10) {
                ForEach(Self.colorOptions, id: \.self) { color in
                    Circle()
                        .fill(color)
                        .frame(width: 32, height: 32)
                        .overlay(
                            Circle()
                                .stroke(Color.white, lineWidth: selectedColor == color ? 2.5 : 0)
                        )
                        .overlay(
                            Circle()
                                .stroke(AppColors.border, lineWidth: selectedColor == color ? 1 : 0)
                                .padding(-2)
                        )
                        .contentShape(Circle())
                        .onTapGesture { selectedColor = color }
                }
            }
        }
    }

    private var iconPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            popupLabel("Icon")
            FlowLayout(spacing: 10) {
                ForEach(Self.iconOptions, id: \.self) { icon in
                    let selected = selectedIcon == icon
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(selected ? .white : AppColors.text)
                        .frame(width: 36, height: 36)
                        .background(
                            Circle()
                                .fill(selected ? selectedColor : AppColors.background)
                        )
                        .contentShape(Circle())
                        .onTapGesture { selectedIcon = icon }
                }
            }
        }
    }

    private func popupLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(AppColors.textSecondary)
            .textCase(.uppercase)
            .kerning(0.5)
    }

    private var trimmed: String { name.trimmingCharacters(in: .whitespaces) }

    private func submit() {
        guard !trimmed.isEmpty else { return }
        onAdd(trimmed, selectedColor, selectedIcon)
        isPresented = false
    }
}
