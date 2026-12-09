# Bidrock Scoop bucket

From PowerShell with [Scoop](https://scoop.sh) installed:

```powershell
scoop bucket add bidrock https://github.com/bidrock/scoop-bucket
scoop install maskotto
maskotto setup claude-desktop
```

Update with `scoop update maskotto`. To undo local setup, run `maskotto revert claude-desktop` before `scoop uninstall maskotto`. Uninstalling the CLI does not delete private profiles or revoke keys.
