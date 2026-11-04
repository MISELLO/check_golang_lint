# check_golang_lint
This script shows style suggestions on your go code.
It checks that every tool is installed (and tells you how to install it if not), and returns a non-zero exit code if any check reports a problem, while still running all of them.

## Tools used
* gocyclo
* goimports
* misspell
* shadow
* staticcheck
* govulncheck

## Installation
Just use the script on your code, if a tool is missing the script will tell you how to install it.
