#!/bin/bash
# Removes libraries (gems) the site no longer uses, run on the server.
#
#   bash script/remove_gems.sh twilio-ruby active_storage_validations
#
# 1. Saves copies of Gemfile and Gemfile.lock in your home folder
# 2. Removes the named gems from the Gemfile and lets Bundler tidy Gemfile.lock
# 3. Restarts the site and checks it answers (waits up to 90 seconds)
# 4. Prints what was removed: send that part to Claude so GitHub gets the same files
# If anything fails, both files are put back and the site is restarted as before.
set -u
if [ $# -eq 0 ]; then echo "Usage: bash script/remove_gems.sh <gem names>"; exit 1; fi
cd ~/apps/bolokobul/current

STAMP=$(date +%Y%m%d-%H%M%S)
cp Gemfile "$HOME/Gemfile.backup-$STAMP"; cp Gemfile.lock "$HOME/Gemfile.lock.backup-$STAMP"
echo "Copies saved in your home folder (ending $STAMP)"

restore() {
  cp "$HOME/Gemfile.backup-$STAMP" Gemfile; cp "$HOME/Gemfile.lock.backup-$STAMP" Gemfile.lock
  bundle install --quiet
  sudo systemctl restart bolokobul-puma
  echo "The old files are back and the site was restarted. Nothing changed - please send this to Claude."
  exit 1
}

for g in "$@"; do
  sed -i "/^[[:space:]]*gem ['\"]$g['\"]/d" Gemfile
done
echo "Removing: $* ..."
bundle install --quiet || restore

sudo systemctl restart bolokobul-puma
echo "Waiting for the site to start..."
CODE=000
for i in $(seq 1 18); do
  sleep 5
  CODE=$(curl -s -o /dev/null -w '%{http_code}' https://bolokobul.com/about)
  [ "$CODE" = "200" ] && break
done
if [ "$CODE" != "200" ]; then
  echo "The site answered $CODE - putting things back..."
  echo "----- Last lines of the website's log (for Claude) -----"
  sudo journalctl -u bolokobul-puma -n 25 --no-pager -o cat | cut -c1-220
  echo "--------------------------------------------------------"
  restore
fi

echo "Site is up (answer $CODE)."
echo
echo "===== Send everything below this line to Claude ====="
diff "$HOME/Gemfile.lock.backup-$STAMP" Gemfile.lock | grep -E '^[<>] '
echo "===== End ====="
