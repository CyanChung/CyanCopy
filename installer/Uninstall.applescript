on run
  set answer to display alert "Safely uninstall Cyan Copy?" message "Only the Cyan Copy extension is checked and removed. Other Adobe extensions are never scanned, deleted, or changed. Cyan Copy is moved to Trash and can be restored before the Trash is emptied." as warning buttons {"Cancel", "Safely Uninstall"} default button "Safely Uninstall" cancel button "Cancel"
  if button returned of answer is not "Safely Uninstall" then return
  try
    set uninstallerPath to POSIX path of (path to resource "uninstall.sh")
    set resultText to do shell script quoted form of uninstallerPath
    display alert "Cyan Copy uninstalled" message resultText as informational buttons {"OK"} default button "OK"
  on error errorMessage number errorNumber
    display alert "Cyan Copy uninstall did not run" message errorMessage as critical buttons {"OK"} default button "OK"
  end try
end run
