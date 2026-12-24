// Excerpt of FWU-DE/ais-chat (AGPL-3.0), commit 01b22834.
        {content && <div className="overflow-y-auto">{content}</div>}
        <AlertDialogFooter>
          <AlertDialogCancel
            data-testid={cancelTestId}
            disabled={isConfirming}
            onClick={handleCancel}
          >
          </AlertDialogCancel>
          <AlertDialogAction
            variant={confirmVariant}
            data-testid={confirmTestId}
            disabled={isConfirming}
            onClick={() => {
              void handleConfirm();
