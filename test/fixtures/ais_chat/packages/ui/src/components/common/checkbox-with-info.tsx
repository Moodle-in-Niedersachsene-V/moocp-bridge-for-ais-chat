// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
            <Checkbox
              id={field.name + '-checkbox'}
              aria-label={label}
              data-testid={testId}
              checked={field.value}
              onCheckedChange={(checked) => {
                field.onChange(checked);
