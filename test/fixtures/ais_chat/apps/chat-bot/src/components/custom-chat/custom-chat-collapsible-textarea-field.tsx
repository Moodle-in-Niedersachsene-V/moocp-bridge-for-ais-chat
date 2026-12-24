// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  toggleAriaLabel: string;
  maxLength: number;
  maxLengthErrorMessage: string;
  toggleTestId: string;
  inputTestId: string;
  onBlur: () => void;
  children?: ReactNode;
};
            variant="ghost"
            size="icon-sm"
            aria-label={toggleAriaLabel}
            data-testid={toggleTestId}
          >
            {isOpen ? <CaretUpIcon /> : <CaretDownIcon />}
          </Button>
              value={field.value ?? ''}
              id={field.name}
              aria-label={label}
              data-testid={inputTestId}
              className="h-27 resize-y"
              maxLength={maxLength}
              maxLengthErrorMessage={maxLengthErrorMessage}
