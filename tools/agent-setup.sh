#!/bin/bash
# One command from zero to an agent that continues where the last one stopped (macOS; Linux with Homebrew works too).
# Installs Homebrew, git, the GitHub CLI, Node 22 and the Codex CLI, signs in to GitHub and Codex, clones the repo and
# starts Codex with the handover prompt. Safe to run again: whatever is already there is kept.
#
#   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/jado-op/athle/master/tools/agent-setup.sh)" _ <email> "<name>"
#
# The email and name are only used for git commits on this machine. Passwords are typed by the person, never stored here.
set -e

EMAIL=${1:-}
NAME=${2:-}
REPO=jado-op/athle
DIR="$HOME/athle"

say() { printf '\n\033[1m▶ %s\033[0m\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }

say "1/7 Homebrew"
if ! have brew; then
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    [ -x "$b" ] && eval "$("$b" shellenv)" && break
  done
fi
if ! have brew; then
  echo "Homebrew wird installiert. Gleich fragt der Mac nach deinem Mac-Passwort (beim Tippen ist nichts zu sehen, das ist normal)."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    [ -x "$b" ] && eval "$("$b" shellenv)" && break
  done
  # Keep brew on the PATH in new terminals too.
  if [ -n "${HOMEBREW_PREFIX:-}" ] && ! grep -q "brew shellenv" "$HOME/.zprofile" 2>/dev/null; then
    echo "eval \"\$($HOMEBREW_PREFIX/bin/brew shellenv)\"" >> "$HOME/.zprofile"
  fi
fi
have brew || { echo "Homebrew fehlt noch. Bitte den Befehl noch einmal ausführen."; exit 1; }

say "2/7 git, GitHub CLI, Node 22"
for f in git gh node@22; do brew list "$f" >/dev/null 2>&1 || brew install "$f"; done
NODE_BIN="$(brew --prefix node@22)/bin"
export PATH="$NODE_BIN:$PATH"
grep -q "node@22" "$HOME/.zprofile" 2>/dev/null || echo "export PATH=\"$NODE_BIN:\$PATH\"" >> "$HOME/.zprofile"

say "3/7 Codex CLI"
have codex || npm install -g @openai/codex

say "4/7 Git-Name und E-Mail"
if [ -z "$(git config --global user.email || true)" ]; then
  [ -n "$EMAIL" ] || { printf "Deine E-Mail für Git: "; read -r EMAIL; }
  git config --global user.email "$EMAIL"
fi
if [ -z "$(git config --global user.name || true)" ]; then
  [ -n "$NAME" ] || { printf "Dein Name für Git: "; read -r NAME; }
  git config --global user.name "$NAME"
fi
echo "Git: $(git config --global user.name) <$(git config --global user.email)>"

say "5/7 GitHub-Anmeldung"
if ! gh auth status >/dev/null 2>&1; then
  echo "Gleich erscheint ein Code aus 8 Zeichen. Enter drücken, im Browser bei GitHub anmelden (Passwort selbst eingeben;"
  echo "schickt GitHub einen Bestätigungscode an deine E-Mail, den eingeben) und dann den Code aus dem Terminal eintragen."
  gh auth login --hostname github.com --git-protocol https --web --scopes "repo,workflow"
fi
gh auth setup-git
if [ "$(gh api "repos/$REPO" --jq .permissions.push 2>/dev/null)" != "true" ]; then
  echo "Achtung: Dieses GitHub-Konto darf nicht auf $REPO schreiben. Jacob muss es unter Settings → Collaborators einladen."
  echo "Danach die Einladung annehmen und diesen Befehl noch einmal ausführen."
  exit 1
fi

say "6/7 Repo"
if [ -d "$DIR/.git" ]; then git -C "$DIR" pull --rebase origin master; else gh repo clone "$REPO" "$DIR"; fi
cd "$DIR"

say "7/7 Codex-Anmeldung und Start"
codex login status >/dev/null 2>&1 || codex login

PROMPT='Du übernimmst das Projekt ATHLE (iOS-/watchOS-Trainings-App). Du arbeitest für Dominik, der mit Jacob (dem Owner) an ATHLE arbeitet. Antworte immer auf Deutsch.
1. Lies vollständig, in dieser Reihenfolge: AGENTS.md, docs/HANDOVER.md, CLAUDE.md und die Datei, die docs/HANDOVER.md unter "Now" verlinkt. Diese Regeln gelten für dich genauso wie für Claude.
2. Prüfe, ohne etwas zu ändern: tools/work-lock.sh status, die letzten 10 Commits (git log --oneline -10) und den neuesten check.yml-Lauf (gh run list --workflow check.yml --limit 3).
3. Berichte kurz: wer die Arbeitssperre hält, woran zuletzt gearbeitet wurde und was laut "Now" der genaue nächste Schritt ist. Dann warte.
4. Erst wenn ich "weiter" schreibe oder dir eine Aufgabe gebe: Sperre nehmen (tools/work-lock.sh take "<Aufgabe>"; ist sie besetzt, sag mir wer und warte, außer ich sage, du sollst sie übernehmen). Arbeite nach CLAUDE.md und docs/HANDOVER.md: direkt auf master, vorher git pull --rebase origin master, nie force-push, nichts Geheimes ins öffentliche Repo. Die App kompilierst du nicht selbst: pushen und check.yml in GitHub Actions lesen, rot sofort beheben. Vor jedem Push und jeder Pause "Now" in docs/HANDOVER.md aktualisieren. Am Ende tools/work-lock.sh release.'

echo
echo "Fertig eingerichtet. Codex startet jetzt im Ordner $DIR."
echo "Später wieder starten: cd \"$DIR\" && codex"
exec codex -c sandbox_workspace_write.network_access=true "$PROMPT"
