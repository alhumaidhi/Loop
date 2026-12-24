//
//  CarbEntryView.swift
//  Loop
//
//  Created by Noah Brauner on 7/19/23.
//  Copyright © 2023 LoopKit Authors. All rights reserved.
//

import SwiftUI
import LoopKit
import LoopKitUI

struct CarbEntryView: View, HorizontalSizeClassOverride {
    private enum Field: Hashable {
        case amountConsumed
    }

    @EnvironmentObject private var displayGlucosePreference: DisplayGlucosePreference
    @Environment(\.dismissAction) private var dismiss
    @Environment(\.guidanceColors) private var guidanceColors

    @ObservedObject var viewModel: CarbEntryViewModel
        
    @FocusState private var focusedField: Field?
    @State private var expandedRow: Row?
    
    @State private var showHowAbsorptionTimeWorks = false
    @State private var showAddFavoriteFood = false
    @State private var showFavoriteFoodInsights = false
    @State private var showEditFavoriteFoods = false
    
    private let isNewEntry: Bool

    init(viewModel: CarbEntryViewModel) {
        isNewEntry = viewModel.originalCarbEntry == nil
        self.viewModel = viewModel
    }
    
    var body: some View {
        navigationContent
            .sheet(isPresented: $showAddFavoriteFood, onDismiss: clearExpandedRow) {
                FavoriteFoodAddEditView(
                    carbsQuantity: viewModel.carbsQuantity,
                    foodType: viewModel.effectiveFoodType,
                    absorptionTime: viewModel.absorptionTime,
                    onSave: onFavoriteFoodSave(_:)
                )
            }
            .sheet(isPresented: $showHowAbsorptionTimeWorks) {
                HowAbsorptionTimeWorksView()
            }
            .sheet(isPresented: $showFavoriteFoodInsights) {
                if let food = viewModel.selectedFavoriteFood {
                    FavoriteFoodInsightsView(viewModel: FavoriteFoodInsightsViewModel(delegate: viewModel.delegate, food: food))
                }
            }
    }

    @ViewBuilder
    private var navigationContent: some View {
        if isNewEntry {
            NavigationView {
                let title = NSLocalizedString("carb-entry-title-add", value: "Add Carb Entry", comment: "The title of the view controller to create a new carb entry")
                content
                    .navigationBarTitle(title, displayMode: .inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarLeading) {
                            dismissButton
                        }
                    }
            }
            .navigationViewStyle(.stack)
        }
        else {
            content
        }
    }
    
    private var content: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .edgesIgnoringSafeArea(.all)
            
            ScrollView {
               if let currentOverride = viewModel.currentOverride {
                   ActivePresetBanner(override: currentOverride)
                       .padding(.bottom, 8)
               }
                
                warningsCard

                mainCard
                    .padding(.top, 8)

                if isNewEntry, FeatureFlags.allowExperimentalFeatures {
                    favoriteFoodsCard
                        .padding(.top, 8)
                }
                
                if viewModel.selectedFavoriteFoodLastEaten != nil, FeatureFlags.allowExperimentalFeatures {
                    FavoriteFoodInsightsCardView(
                        showFavoriteFoodInsights: $showFavoriteFoodInsights,
                        foodName: viewModel.selectedFavoriteFood?.name,
                        lastEatenDate: viewModel.selectedFavoriteFoodLastEaten,
                        relativeDateFormatter: viewModel.relativeDateFormatter
                    )
                    .padding(.top, 8)
                }
                
                let isBolusViewActive = Binding(get: { viewModel.bolusViewModel != nil }, set: { _, _ in viewModel.bolusViewModel = nil })
                NavigationLink(destination: bolusView, isActive: isBolusViewActive) {
                    EmptyView()
                }
                .frame(width: 0, height: 0)
                .opacity(0)
                .accessibility(hidden: true)

                ActionAreaInlineSlot()
            }
        }
        .initialFocus($focusedField, equals: .amountConsumed, when: viewModel.shouldBeginEditingQuantity)
        .inputForm(focus: $focusedField)
        .actionAreaInset(inlineAtAccessibilitySizes: true) {
            continueActionButton
        }
        .onChange(of: focusedField) { _, field in
            if field != nil {
                expandedRow = nil
            }
        }
        .onDisappear {
            expandedRow = nil
        }
        .alert(item: $viewModel.alert, content: alert(for:))
        .sheet(isPresented: $showEditFavoriteFoods, onDismiss: reloadFavoriteFoods) {
            FavoriteFoodsView()
                .environment(\.dismissAction, { showEditFavoriteFoods = false })
        }
    }

    // Sara's Pancreas: after editing favorites in the sheet, refresh the grid from storage
    private func reloadFavoriteFoods() {
        let stored = UserDefaults.standard.favoriteFoods
        let previousIndex = viewModel.selectedFavoriteFoodIndex
        let selectedId: String? = viewModel.favoriteFoods.indices.contains(previousIndex) ? viewModel.favoriteFoods[previousIndex].id : nil
        let newIndex = selectedId.flatMap { id in stored.firstIndex { $0.id == id } } ?? -1
        viewModel.favoriteFoods = stored
        // Only touch the selection if the selected food moved or was deleted (changing it resets the entry fields)
        if newIndex != previousIndex {
            viewModel.selectedFavoriteFoodIndex = newIndex
        }
    }
    
    private var mainCard: some View {
        VStack(spacing: 10) {
            let timeFocused = focusBinding(for: .time)
            let foodTypeFocused = focusBinding(for: .foodType)
            let absorptionTimeFocused = focusBinding(for: .absorptionTime)
            // Food type row shows an x button next to favorite food chip that clears favorite food by setting this binding to nil
            let selectedFavoriteFoodBinding = Binding(
                get: { viewModel.selectedFavoriteFood },
                set: { food in
                    guard food == nil else { return }
                    viewModel.selectedFavoriteFoodIndex = -1
                }
            )
            
            CarbQuantityRow(quantity: $viewModel.carbsQuantity, focus: $focusedField, equals: .amountConsumed, title: NSLocalizedString("Amount Consumed", comment: "Label for carb quantity entry row on carb entry screen"), preferredCarbUnit: viewModel.preferredCarbUnit)

            CardSectionDivider()
            
            DatePickerRow(date: $viewModel.time, isFocused: timeFocused, minimumDate: viewModel.minimumDate, maximumDate: viewModel.maximumDate)

            CardSectionDivider()
            
            FoodTypeRow(selectedFavoriteFood: selectedFavoriteFoodBinding, foodType: $viewModel.foodType, absorptionTime: $viewModel.absorptionTime, selectedDefaultAbsorptionTimeEmoji: $viewModel.selectedDefaultAbsorptionTimeEmoji, usesCustomFoodType: $viewModel.usesCustomFoodType, absorptionTimeWasEdited: $viewModel.absorptionTimeWasEdited, isFocused: foodTypeFocused, showClearFavoriteFoodButton: !isNewEntry, defaultAbsorptionTimes: viewModel.defaultAbsorptionTimes)

            CardSectionDivider()
            
            AbsorptionTimePickerRow(absorptionTime: $viewModel.absorptionTime, isFocused: absorptionTimeFocused, validDurationRange: viewModel.absorptionRimesRange, showHowAbsorptionTimeWorks: $showHowAbsorptionTimeWorks)
                .padding(.bottom, 2)
        }
        .padding(.vertical, 12)
        .padding(.horizontal)
        .background(CardBackground())
        .padding(.horizontal)
    }

    private func focusBinding(for row: Row) -> Binding<Bool> {
        Binding(
            get: { expandedRow == row },
            set: { focused in
                if focused {
                    focusedField = nil
                    expandedRow = row
                } else if expandedRow == row {
                    expandedRow = nil
                }
            }
        )
    }
    
    @ViewBuilder
    private var bolusView: some View {
        if let viewModel = viewModel.bolusViewModel {
            BolusEntryView(viewModel: viewModel)
                .environmentObject(displayGlucosePreference)
                .environment(\.dismissAction, dismiss)
                .environment(\.guidanceColors, guidanceColors)
        }
    }
    
    private func clearExpandedRow() {
        self.focusedField = nil
        self.expandedRow = nil
    }
}

// MARK: - Warnings & Alerts
extension CarbEntryView {
    private var warningsCard: some View {
        ForEach(Array(viewModel.warnings).sorted(by: { $0.priority < $1.priority })) { warning in
            warningView(for: warning)
                .padding(.vertical, 8)
                .padding(.horizontal)
                .background(CardBackground())
                .padding(.horizontal)
                .padding(.top, 8)
        }
    }
    
    private func warningView(for warning: CarbEntryViewModel.Warning) -> some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(triangleColor(for: warning))
            
            Text(warningText(for: warning))
                .font(.caption)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func triangleColor(for warning: CarbEntryViewModel.Warning) -> Color {
        switch warning {
        case .entryIsMissedMeal:
            return .critical
        case .glucoseRisingRapidly:
            return .critical
        }
    }
    
    private func warningText(for warning: CarbEntryViewModel.Warning) -> String {
        switch warning {
        case .entryIsMissedMeal:
            return NSLocalizedString("Loop has detected an missed meal and estimated its size. Edit the carb amount to match the amount of any carbs you may have eaten.", comment: "Warning displayed when user is adding a meal from an missed meal notification")
        case .glucoseRisingRapidly:
            return NSLocalizedString("Your glucose is rapidly rising. Check that any carbs you've eaten were logged. If you logged carbs, check that the time you entered lines up with when you started eating.", comment: "Warning to ensure the carb entry is accurate")
        }
    }
    
    private func alert(for alert: CarbEntryViewModel.Alert) -> SwiftUI.Alert {
        switch alert {
        case .maxQuantityExceded:
            let message = String(
                format: NSLocalizedString("The maximum allowed amount is %@ grams.", comment: "Alert body displayed for quantity greater than max (1: maximum quantity in grams)"),
                NumberFormatter.localizedString(from: NSNumber(value: viewModel.maxCarbEntryQuantity.doubleValue(for: viewModel.preferredCarbUnit)), number: .none)
            )
            let okMessage = NSLocalizedString("com.loudnate.LoopKit.errorAlertActionTitle", value: "OK", comment: "The title of the action used to dismiss an error alert")
            return SwiftUI.Alert(
                title: Text("Large Meal Entered", comment: "Title of the warning shown when a large meal was entered"),
                message: Text(message),
                dismissButton: .cancel(Text(okMessage), action: viewModel.clearAlert)
            )
        case .warningQuantityValidation:
            let message = String(
                format: NSLocalizedString("Did you intend to enter %1$@ grams as the amount of carbohydrates for this meal?", comment: "Alert body when entered carbohydrates is greater than threshold (1: entered quantity in grams)"),
                NumberFormatter.localizedString(from: NSNumber(value: viewModel.carbsQuantity ?? 0), number: .none)
            )
            return SwiftUI.Alert(
                title: Text("Large Meal Entered", comment: "Title of the warning shown when a large meal was entered"),
                message: Text(message),
                primaryButton: .default(Text("No, edit amount", comment: "The title of the action used when rejecting the the amount of carbohydrates entered."), action: viewModel.clearAlert),
                secondaryButton: .cancel(Text("Yes", comment: "The title of the action used when confirming entered amount of carbohydrates."), action: viewModel.clearAlertAndContinueToBolus)
            )
        }
    }
}

// MARK: - Favorite Foods Card
extension CarbEntryView {
    // Sara's Pancreas: favorite foods are shown as a grid of buttons (4 per row), each with the food's emoji and carb amount.
    private static let favoriteFoodGridColumns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 4)

    private var favoriteFoodsCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("FAVORITE FOODS", comment: "The section title for Carb entry screen where Favorite Foods can be selected")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                Spacer()
                Button(action: { showEditFavoriteFoods = true }) {
                    Text("Edit", comment: "Button label to open the favorite foods editor from the carb entry screen")
                        .font(.footnote)
                }
            }
            .padding(.horizontal, 26)

            VStack(spacing: 10) {
                if !viewModel.favoriteFoods.isEmpty {
                    LazyVGrid(columns: Self.favoriteFoodGridColumns, spacing: 8) {
                        ForEach(Array(viewModel.favoriteFoods.enumerated()), id: \.element.id) { index, food in
                            favoriteFoodButton(index: index, food: food)
                        }
                    }

                    CardSectionDivider()
                }
                
                if viewModel.selectedFavoriteFood == nil {
                    Button(action: saveAsFavoriteFood) {
                        Text("Save as favorite food")
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(viewModel.saveFavoriteFoodButtonDisabled)
                    .accessibilityIdentifier("button_SaveAsFavoriteFood")
                }
            }
            .padding(.vertical, 12)
            .padding(.horizontal)
            .background(CardBackground())
            .padding(.horizontal)
            .onChange(of: viewModel.selectedFavoriteFoodIndex) { _, newIndex in collapseFavoriteFoodsRowIfNeeded(newIndex) }
        }
    }
    
    private func collapseFavoriteFoodsRowIfNeeded(_ newIndex: Int) {
        if newIndex != -1 {
            withAnimation {
                clearExpandedRow()
            }
        }
    }
    
    private func favoriteFoodButton(index: Int, food: StoredFavoriteFood) -> some View {
        let isSelected = viewModel.selectedFavoriteFoodIndex == index
        let grams = food.carbsQuantity.doubleValue(for: .gram)
        let gramsText = NumberFormatter.localizedString(from: NSNumber(value: grams), number: .none)
        return Button(action: {
            withAnimation {
                // Tapping the selected food again clears the selection (same as choosing "None" before)
                viewModel.selectedFavoriteFoodIndex = isSelected ? -1 : index
            }
        }) {
            VStack(spacing: 4) {
                Text(food.foodType.isEmpty ? "🍽️" : food.foodType)
                    .font(.system(size: 28))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text("\(gramsText) g")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(food.name)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, minHeight: 76)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.accentColor.opacity(0.15) : Color(.secondarySystemBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.accentColor : Color(.separator), lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        .foregroundColor(.primary)
        .accessibilityLabel(Text("\(food.name), \(gramsText) grams"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
    
    private func saveAsFavoriteFood() {
        clearExpandedRow()
        self.showAddFavoriteFood = true
    }
    
    private func onFavoriteFoodSave(_ food: NewFavoriteFood) {
        clearExpandedRow()
        self.showAddFavoriteFood = false
        viewModel.onFavoriteFoodSave(food)
    }
}

// MARK: - Other UI Elements
extension CarbEntryView {
    private var dismissButton: some View {
        Button(action: dismiss) {
            Text("Cancel", comment: "Button label for cancel")
        }
    }
    
    private var continueActionButton: some View {
        Button(action: {
            clearExpandedRow()
            viewModel.continueToBolus()
        }) {
            Text("Continue", comment: "Button label for continue")
        }
        .buttonStyle(ActionButtonStyle())
        .disabled(viewModel.continueButtonDisabled)
        .accessibilityIdentifier("button_Continue")
    }
    
}

extension CarbEntryView {
    enum Row {
        case time, foodType, absorptionTime, favoriteFoodSelection
    }
}
