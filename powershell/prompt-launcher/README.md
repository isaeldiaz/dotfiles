# ChatGPT Prompt Launcher

## Install on Windows 11

Run this from the repository root.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\install.ps1
```

This creates two per-user desktop shortcuts. **Ctrl+F10** selects General and **Ctrl+Shift+N** selects Norsk. Rerun the installer after moving the checkout. This installer is independent of the repository's Bash bootstrap.

Choose a different shortcut key or starting profile for the general shortcut. Other custom keys use **Ctrl+Alt**.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\install.ps1 -HotkeyKey F11 -Profile english
```

Use `-Uninstall` to remove both launcher shortcuts.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\install.ps1 -Uninstall
```

## Use

1. Press **Ctrl+Shift+N** for Norsk or **Ctrl+F10** for General. Enter adds a line. Use **Alt+P** to change profiles.
2. Press **Ctrl+Enter** to send the combined prompt to `codex exec --ephemeral` in a terminal. The terminal stays open to show the answer. Escape cancels and blank input leaves the dialog open.
3. For ChatGPT instead, select **Use browser**, then press **Ctrl+Enter** to copy and open Temporary Chat. Check for the **Temporary** label before pasting with **Ctrl+V** and sending. [OpenAI Temporary Chat help](https://help.openai.com/en/articles/8914046-temporary-chat-in-chatgpt)

Install and sign in to Codex CLI once. The launcher looks for `codex.exe` or `codex.cmd` on `PATH`, then checks the OpenAI desktop installation. It starts Windows PowerShell with `-NoProfile` in your user folder and runs Codex with a read-only sandbox. Launcher runs disable Codex hooks and the `noverbose` skill, and suppress automatic skill instructions. The installed shortcuts also start the popup with `-NoProfile`. [Codex CLI options](https://learn.chatgpt.com/docs/cli/reference) · [Codex hooks](https://learn.chatgpt.com/docs/hooks) · [Codex skill settings](https://learn.chatgpt.com/docs/config-file/config-reference)

The launcher reads `templates/<profile>.md` as UTF-8, then adds a blank line and the typed text. Add a Markdown file with a name such as `summarize_notes.md` to see it in the next invocation. `norsk.md` is the existing Norwegian feedback profile.

Run a profile directly with Windows PowerShell 5.1 or substitute `pwsh.exe` for PowerShell 7.

```powershell
powershell.exe -NoProfile -STA -ExecutionPolicy RemoteSigned -File .\powershell\prompt-launcher\Start-PromptLauncher.ps1 -Profile translate
```

Use `-Mode Clipboard` for the earlier desktop-app preference with a browser fallback. Use `-Mode Url` to prefill a browser draft. Installer mode options apply to the General shortcut. The Norsk shortcut defaults to Codex.

## Approach comparison

| Approach | Keyboard flow | Multiline and templates | Setup and reliability |
| --- | --- | --- | --- |
| Command Palette bookmark | Assigned command shortcut or palette shortcut, alias and Enter. Fill placeholder and confirm. | URL and shell placeholders use inline inputs. Reading Markdown requires a script. Multiline, Unicode URL encoding, and hidden-console behavior need verification for this workflow. | Bookmark and shortcut per profile. Passing prompt text through a URL or shell command can expose it to history or process inspection. |
| Command Palette extension | Open a command directly or search profiles, then fill its form and confirm. | A C# extension can discover local Markdown and expose searchable lists and input forms. Multiline would need testing in its form host. | Requires a .NET/WinRT package, development tooling, deployment/signing, and version maintenance. WinGet or the Store can distribute it. |
| Keyboard Manager and PowerShell | Invoke and press Ctrl+Enter for Codex. Browser clipboard mode adds paste and send. | WPF supports multiline and Unicode. Templates are local files. | Set up an Open app mapping and keep PowerToys running. Hidden window mode is available. |
| Explorer shortcut and PowerShell | Same flow as Keyboard Manager. | Same WPF and templates. | Native per-user shortcut. Explorer handles the hotkey. No resident launcher or admin rights. |

This machine runs PowerToys **0.102.3290.0**, with PowerToys Run enabled and Command Palette and Keyboard Manager disabled. The version includes the inline placeholder design introduced in 0.100. PowerToys findings are based on Microsoft’s documentation and implementation change. Live Command Palette behavior remains unverified with the module disabled. [PowerToys release](https://github.com/microsoft/PowerToys/releases/tag/v0.102.3290) · [Bookmarks and placeholder implementation](https://github.com/microsoft/PowerToys/pull/47886) · [Command Palette settings](https://learn.microsoft.com/windows/powertoys/command-palette/settings) · [Extension development](https://learn.microsoft.com/windows/powertoys/command-palette/creating-an-extension) · [Extension publishing](https://learn.microsoft.com/windows/powertoys/command-palette/publish-extension) · [Windows shell shortcuts](https://learn.microsoft.com/en-us/troubleshoot/windows-client/admin-development/create-desktop-shortcut-with-wsh)

For the PowerToys alternative, add a global shortcut under **Keyboard Manager → Open editor → Open app**. Set the program to `%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe`, choose **Hidden**, and use these arguments with your checkout path.

```text
-NoProfile -STA -ExecutionPolicy RemoteSigned -File "<checkout>\powershell\prompt-launcher\Start-PromptLauncher.ps1" -Profile general
```

Use a different key from the Explorer shortcut, or uninstall that shortcut first. Delete only the mapping you added to undo the PowerToys setup. Microsoft’s supported DSC resource replaces the managed profile, including remaps omitted from its configuration. The installer uses Explorer and leaves PowerToys files alone. [Keyboard Manager](https://learn.microsoft.com/windows/powertoys/keyboard-manager) · [PowerToys DSC](https://learn.microsoft.com/windows/powertoys/dsc-configure/microsoft-dsc)

## Privacy and troubleshooting

- **Codex mode** passes the prompt through a current-user named pipe and UTF-8 standard input. The prompt stays out of the clipboard, arguments, and temporary files. `--ephemeral` skips local Codex session files. Terminal scrollback can still contain the prompt and answer, and the service's data policies still apply. [Codex CLI options](https://learn.chatgpt.com/docs/cli/reference)
- **Clipboard mode** keeps prompt text out of the URL and process arguments. It replaces the clipboard text, which can be visible to other apps, clipboard history, or clipboard sync. Send the prompt yourself after checking the Temporary label.
- **URL mode** adds the encoded prompt as `prompt=` on the Temporary Chat URL. A synthetic prompt prefilled the Temporary Chat composer in signed-in Chrome and stayed unsent. This query parameter is undocumented and may change. Browser history, sync, extensions, and full-URL logs may retain the prompt. Use clipboard mode for private or long text. [OpenAI Help Center](https://help.openai.com/en/articles/8914046-temporary-chat-in-chatgpt) · [OpenAI developer community](https://community.openai.com/t/url-query-param-to-open-chat-with-initial-message/64167)
- **Browser automation** would need to verify the authenticated chat mode and track changes to the composer. OpenAI documents address-bar search, with no supported browser interface to send a message specifically to Temporary Chat. The launcher opens the URL with the Windows default browser. [OpenAI Chrome search extension](https://help.openai.com/en/articles/9237897)
- **Ctrl+Shift+N** can take precedence over app shortcuts such as Chrome’s Incognito shortcut. `-HotkeyKey` changes the general shortcut. If double-clicking succeeds while the key does nothing, sign out and back in so Explorer reloads desktop shortcuts. A console can briefly flash during startup on some configurations. [Chrome keyboard shortcuts](https://support.google.com/chrome/answer/157179)
- If PowerShell blocks scripts, check your organization’s execution policy. `RemoteSigned` applies only to the launched process and respects Group Policy.
- If the browser fails to open, the prompt may already be on the clipboard. The dialog stays open for retry.

## Tests

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\powershell\prompt-launcher\Test-PromptLauncher.ps1
```

Use `pwsh.exe` for the same tests under PowerShell 7. For a manual smoke test, try a multiline Norsk prompt and check the answer in the terminal. Use **Use browser** to check the clipboard and Temporary label on the browser path.
