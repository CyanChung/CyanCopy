on run
  try
    set installerPath to POSIX path of (path to resource "install.sh")
    set resultText to do shell script quoted form of installerPath
    display alert "Cyan Copy installed" message resultText as informational buttons {"OK"} default button "OK"
  on error errorMessage number errorNumber
    display alert "Cyan Copy installation did not run" message errorMessage as critical buttons {"OK"} default button "OK"
  end try
end run
