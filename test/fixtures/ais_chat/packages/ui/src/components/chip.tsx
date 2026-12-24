// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
          {href ? (
            <a
              className="max-w-37.5 truncate"
              href={href}
              target="_blank"
              rel="noopener noreferrer"
              onClick={(e) => e.currentTarget.blur()} // closes the tooltip after navigation
          {onDelete && (
            <button
              type="button"
              disabled={isProcessing}
              data-icon="inline-end"
              aria-label={ariaDeleteLabel}
