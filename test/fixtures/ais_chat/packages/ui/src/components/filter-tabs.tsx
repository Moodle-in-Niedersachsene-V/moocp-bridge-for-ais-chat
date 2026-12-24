// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
        <button
          key={tab.value}
          type="button"
          data-testid={`filter-tab-${tab.value}`}
          aria-pressed={activeTab === tab.value}
          onClick={() => onTabChange(tab.value)}
          className={cn(
            'px-4 py-1.5 rounded-full text-sm font-medium transition-colors border',
