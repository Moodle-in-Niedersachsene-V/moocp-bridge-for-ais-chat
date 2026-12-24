// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
          disabled,
          'aria-invalid': fieldState.invalid,
          'aria-label': label,
          'data-testid': testId,
          ...(!onBlur
            ? {}
            : {
                id={field.name}
                aria-label={label}
                aria-invalid={fieldState.invalid}
                data-testid={testId}
                onBlur={field.onBlur}
                className={className}
              >
