# cursor-to-vscode project guidance

- The macOS Bash entry point is cursor_to_vscode.sh. Preserve settings, keyboard shortcuts, snippets and extension migration behavior.
- Run `bash -n cursor_to_vscode.sh`. For functional checks use a disposable user profile with fixture settings and stubbed editor commands. Do not overwrite a real editor profile during tests.
