// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
        triggerLabel={currentSelectedModel?.displayName ?? noModelsLabel}
        triggerAriaLabel={`Select ${modelType} Model Dropdown`}
        isDropdownEnabled={selectableModels.length > 0}
        mainMenuItemTestId={`main-menu-item-${modelType}-model-dropdown`}
        selectedMenuItemTestId={`main-menu-item-${modelType}-model-selected`}
        isNew={isNew}
        isGreen={isGreen}
      >
            <React.Fragment key={model.id}>
              <HeaderMenuItem
                aria-label={`Select ${model.name} Model`}
                data-testid={`menu-item-${model.displayName}`}
                onClick={() => {
                  handleSelectModel(model);
                }}
