// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
  });

  return (
    <div data-testid={testId}>
      <Table>
        <TableHeader>
          {table.getHeaderGroups().map((headerGroup) => (
            table.getRowModel().rows.map((row) => (
              <ClickableTableRow
                key={row.id}
                data-testid="data-table-row"
                data-state={row.getIsSelected() && 'selected'}
                onActivate={rowClickHandler && (() => rowClickHandler(row.original))}
                focusable={focusableRows}
