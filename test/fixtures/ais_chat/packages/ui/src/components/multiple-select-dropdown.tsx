// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
import { cn } from '../lib/utils';
import {
  DropdownMenu,
  DropdownMenuCheckboxItem,
  DropdownMenuContent,
  DropdownMenuTrigger,
} from './dropdown-menu';
  onOpenChange?: (open: boolean) => void;
  optionGroups: MultipleSelectDropdownOptionGroup<T>[];
  placeholder?: string;
  testId: string;
  selectedCountLabel?: (count: number) => string;
  contentClassName?: string;
  showSelectAll?: boolean;
      const nextValues = [...value];

      allOptionValues.forEach((optionValue) => {
        if (!nextValues.includes(optionValue)) {
          nextValues.push(optionValue);
        }
      });

      onValueChange(nextValues);
    }
  };

  const getAllSelectState = () => {
    const allOptionValues = Array.from(new Set(options.map((opt) => opt.value)));
    const selectedCount = allOptionValues.filter((val) => value.includes(val)).length;

    if (selectedCount === 0) {
      return false;
    }

    if (selectedCount === allOptionValues.length) {
      return true;
            }
          }}
          aria-label={label}
          data-testid={testId}
          disabled={disabled}
          className={multipleSelectDropdownTriggerVariants({ size })}
        >
            {showSelectAll && (
              <>
                <div className="flex flex-col gap-2">
                  <DropdownMenuCheckboxItem
                    checked={getAllSelectState()}
                    showIndicator={false}
                    onCheckedChange={toggleAllOptions}
                      ) : null}
                    </span>
                    <span>{selectAllLabel}</span>
                  </DropdownMenuCheckboxItem>
                </div>
                <div className="border-b border-gray-200" />
              </>

                      return (
                        <li key={option.value}>
                          <DropdownMenuCheckboxItem
                            checked={checked}
                            showIndicator={false}
                            onCheckedChange={() => toggleValue(option.value)}
                            onSelect={(event) => event.preventDefault()}
                            aria-labelledby={descriptionId ? `${optionId}-label` : undefined}
                            aria-describedby={descriptionId}
                            className={cn(
                              'focus-visible:ring-ring/50 flex cursor-pointer gap-2 rounded px-1 py-0.5 text-sm text-gray-700 outline-none focus-visible:ring-3',
                            </span>
                            {descriptionId ? (
                              <span className="flex flex-col">
                                <span id={`${optionId}-label`}>{option.label}</span>
                                <span id={descriptionId} className="text-xs text-gray-500 pt-0.5">
                                  {option.description}
                                </span>
                            ) : (
                              <span>{option.label}</span>
                            )}
                          </DropdownMenuCheckboxItem>
                        </li>
                      );
                    })}
