git commit -m '📜 Initial commit: manifesto begins'

Set-Prompt -WithPoshGit
git status
git fetch
git add .
git commit -m '📜 First wave of documents'
# git commit -m "📜 Update of the Day $(Get-Date -f yyMMdd-HHmm)"
git push
# git push -f
