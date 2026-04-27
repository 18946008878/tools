@echo off
setlocal EnableDelayedExpansion

cd /d "%~dp0"
for %%i in ("%CD%") do set "REPO_NAME=%%~nxi"
set "REMOTE_NAME=origin"
set "BRANCH=main"
set "COMMIT_MESSAGE="

:parse_args
if "%~1"=="" goto :main
set "ARG=%~1"
if "!ARG!"=="-m" (
    set "COMMIT_MESSAGE=%~2"
    shift
    shift
    goto :parse_args
)
if "!ARG!"=="--message" (
    set "COMMIT_MESSAGE=%~2"
    shift
    shift
    goto :parse_args
)
if "!ARG!"=="-r" (
    set "REMOTE_NAME=%~2"
    shift
    shift
    goto :parse_args
)
if "!ARG!"=="--remote" (
    set "REMOTE_NAME=%~2"
    shift
    shift
    goto :parse_args
)
if "!ARG!"=="-b" (
    set "BRANCH=%~2"
    shift
    shift
    goto :parse_args
)
if "!ARG!"=="--branch" (
    set "BRANCH=%~2"
    shift
    shift
    goto :parse_args
)
if "!ARG!"=="-h" goto :show_usage
if "!ARG!"=="--help" goto :show_usage
echo Error: Unknown option
goto :show_usage

:show_usage
echo =========================================
echo    Git Auto-Push Script
echo =========================================
echo.
echo Usage: %~nx0 [OPTIONS]
echo.
echo   -m, --message    Commit message
echo   -r, --remote    Remote name
echo   -b, --branch    Branch name
echo   -h, --help      Show help
echo.
pause
exit /b 1

:main
echo =========================================
echo    Git Auto-Push Script
echo    Repository: %REPO_NAME%
echo =========================================
echo.
pause

call :check_git_installed
if errorlevel 1 goto :error_exit
call :check_git_repo
if errorlevel 1 goto :error_exit
call :check_git_status
if errorlevel 1 goto :error_exit
call :add_files
if errorlevel 1 goto :error_exit
call :commit_changes
if errorlevel 1 goto :error_exit
call :push_to_remote
if errorlevel 1 goto :error_exit

echo.
echo =========================================
echo    All operations completed
echo =========================================
echo.
pause
exit /b 0

:error_exit
echo.
echo =========================================
echo    Script terminated with errors
echo =========================================
echo.
pause
exit /b 1

:check_git_installed
git --version >nul 2>&1
if errorlevel 1 (
    echo Error: Git not found
    exit /b 1
)
exit /b 0

:check_git_repo
if not exist ".git" (
    echo Not a Git repository.
    echo.
    choice /c YN /n /m "Initialize? (Y/N): "
    if errorlevel 2 (
        echo Cancelled
        exit /b 1
    )
    echo.
    git init
    if errorlevel 1 (
        echo Error: Init failed
        exit /b 1
    )
    echo Init successful
)
exit /b 0

:check_remote_exists
git remote 2>nul | findstr /i /c:"%REMOTE_NAME%" >nul
exit /b !errorlevel!

:check_gh_installed
gh --version >nul 2>&1
if errorlevel 1 (
    set "GH_INSTALLED=0"
) else (
    set "GH_INSTALLED=1"
)
exit /b 0

:check_git_status
echo === Git Repository Status ===
echo Repository: %REPO_NAME%
echo Remote: %REMOTE_NAME%
echo Branch: %BRANCH%
echo.

call :check_remote_exists
if errorlevel 1 (
    echo Remote not found.
    echo.
    call :check_gh_installed
    if "!GH_INSTALLED!"=="1" (
        choice /c YN /n /m "Create repo on GitHub? (Y/N): "
        if errorlevel 2 (
            echo Add remote manually
            exit /b 1
        )
        echo.
        gh repo create %REPO_NAME% --public --source=. --remote=%REMOTE_NAME%
        if errorlevel 1 (
            echo Error: Create failed. Run: gh auth login
            exit /b 1
        )
        echo Repo created successfully
    ) else (
        echo GitHub CLI not installed.
        echo Install from: https://cli.github.com
        echo.
        set /p REMOTE_URL="Enter remote URL: "
        if "!REMOTE_URL!"=="" (
            echo Error: URL empty
            exit /b 1
        )
        git remote add %REMOTE_NAME% "!REMOTE_URL!"
        if errorlevel 1 (
            echo Error: Add remote failed
            exit /b 1
        )
        echo Remote added
    )
) else (
    echo Current remote URL:
    git remote get-url %REMOTE_NAME%
    echo.
    choice /c YN /n /m "Use this URL? (Y/N): "
    if errorlevel 2 (
        echo Please enter new remote URL.
        echo.
        set /p REMOTE_URL="Enter remote URL: "
        if "!REMOTE_URL!"=="" (
            echo Error: URL empty
            exit /b 1
        )
        git remote set-url %REMOTE_NAME% "!REMOTE_URL!"
        if errorlevel 1 (
            echo Error: Update remote failed
            exit /b 1
        )
        echo Remote URL updated
    )
)

echo.
echo Remote URL:
git remote get-url %REMOTE_NAME%
echo.

git status --short
if errorlevel 1 (
    echo Error: Status failed
    exit /b 1
)
exit /b 0

:add_files
echo.
echo === Adding files ===
git add -A
if errorlevel 1 (
    echo Error: Add failed
    exit /b 1
)
echo Done
exit /b 0

:commit_changes
git status --short 2>nul | findstr /r "^.."
if errorlevel 1 (
    echo No changes to commit. Skipping...
    exit /b 0
)

if "!COMMIT_MESSAGE!"=="" (
    echo.
    set /p USER_MSG="Enter commit msg (Enter for default): "
    if "!USER_MSG!"=="" (
        set "COMMIT_MESSAGE=Update files"
    ) else (
        set "COMMIT_MESSAGE=!USER_MSG!"
    )
)

echo.
echo === Committing ===
git commit -m "!COMMIT_MESSAGE!"
if errorlevel 1 (
    echo Error: Commit failed
    exit /b 1
)
echo Done
exit /b 0

:push_to_remote
echo.
echo === Pushing ===
git push -u %REMOTE_NAME% %BRANCH%
if errorlevel 1 (
    echo Error: Push failed
    echo.
    choice /c YN /n /m "Update remote URL? (Y/N): "
    if errorlevel 1 (
        echo.
        set /p REMOTE_URL="Enter new remote URL: "
        if "!REMOTE_URL!"=="" (
            exit /b 1
        )
        git remote set-url %REMOTE_NAME% "!REMOTE_URL!"
        echo.
        echo Retrying push...
        git push -u %REMOTE_NAME% %BRANCH%
        if errorlevel 1 (
            echo Error: Push failed again
            exit /b 1
        )
    ) else (
        exit /b 1
    )
)
echo Done
exit /b 0
