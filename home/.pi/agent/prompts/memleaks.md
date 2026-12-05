---
description: Check for memory leaks in <file> <function>
argument-hint: "<file> <function>"
---
Check the function ${2:-<function>} in ${1:-<file>} for any memory leaks.
Don't extend your analysis to any library source code, just check in the repository.
The file and function are mandatory. If either one is still shown as a <placeholder>, the user left it out: ask for the missing value and do not start the analysis.

