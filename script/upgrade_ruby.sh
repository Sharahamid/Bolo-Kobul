#!/bin/bash
# Security update of Ruby (the language the site runs on), run on the server when the weekly
# Security scan asks for a newer Ruby. Stays within the same family (3.4.x), so the site's
# libraries keep working without being rebuilt.
#
#   bash script/upgrade_ruby.sh 3.4.13
#
# 1. Downloads the ready-made Ruby for Ubuntu 24.04 and checks it is genuine (GitHub checksum)
# 2. Saves copies of Gemfile, Gemfile.lock and .ruby-version in your home folder
# 3. Switches the server to the new Ruby, restarts the site and checks it answers
# 4. Prints the change: send that part to Claude so GitHub gets the same files
# If anything fails, the old Ruby and files are put back and the site restarted as before.
set -u
NEW=${1:-}
if ! [[ "$NEW" =~ ^3\.4\.[0-9]+$ ]]; then echo "Usage: bash script/upgrade_ruby.sh 3.4.13"; exit 1; fi
APP=~/apps/bolokobul/current
cd "$APP"
OLD=$(ruby -e 'print RUBY_VERSION')
OLD_TARGET=$(readlink -f /opt/rubies/current)
echo "Ruby now: $OLD   ->   new: $NEW"
if [ "$OLD" = "$NEW" ]; then echo "Already on Ruby $NEW. Nothing to do."; exit 0; fi

NEW_HOME=/opt/hostedtoolcache/Ruby/$NEW/x64
# Ready-made Rubies are published one release per version (e.g. release "ruby-3.4.13",
# file "ruby-3.4.13-ubuntu-24.04-x64.tar.gz"); older ones are in the "toolcache" release.
TAG=ruby-$NEW
NAME=ruby-$NEW-ubuntu-24.04-x64.tar.gz
if [ ! -x "$NEW_HOME/bin/ruby" ]; then
  echo "Downloading Ruby $NEW..."
  DIGEST=$( (curl -fsSL "https://api.github.com/repos/ruby/ruby-builder/releases/tags/$TAG" || echo '{"assets":[]}') |
    python3 -c "import json,sys; a=[x for x in json.load(sys.stdin)['assets'] if x['name']=='$NAME']; print((a[0].get('digest') or '').replace('sha256:','') if a else 'MISSING')")
  # Checksum checked by Claude when the script was written (used if GitHub gives none)
  case "$NEW" in
    3.4.13) KNOWN=8e750fa27c5a8c6522a29e77b09f51dbde1853871d6e79d7f9b92419f1c6924b ;;
    *) KNOWN="" ;;
  esac
  [ -z "$DIGEST" ] || [ "$DIGEST" = "MISSING" ] && [ -n "$KNOWN" ] && DIGEST=$KNOWN
  if [ "$DIGEST" = "MISSING" ] || [ -z "$DIGEST" ]; then
    echo "Ruby $NEW is not available as a ready-made download yet. Nothing changed - please tell Claude."; exit 1
  fi
  if [ -n "$KNOWN" ] && [ "$DIGEST" != "$KNOWN" ]; then
    echo "GitHub's checksum differs from the one Claude checked. Nothing changed - please tell Claude."; exit 1
  fi
  tmp=$(mktemp -d)
  curl -fsSL -o "$tmp/ruby.tar.gz" "https://github.com/ruby/ruby-builder/releases/download/$TAG/$NAME" || { echo "Download failed. Nothing changed."; exit 1; }
  echo "$DIGEST  $tmp/ruby.tar.gz" | sha256sum -c - || { echo "The download did not match GitHub's checksum. Nothing changed."; rm -rf "$tmp"; exit 1; }
  sudo mkdir -p "$(dirname "$NEW_HOME")"
  sudo tar -xzf "$tmp/ruby.tar.gz" -C "$(dirname "$NEW_HOME")"
  rm -rf "$tmp"
fi
"$NEW_HOME/bin/ruby" -v || { echo "The new Ruby does not start. Nothing changed."; exit 1; }

STAMP=$(date +%Y%m%d-%H%M%S)
for f in Gemfile Gemfile.lock .ruby-version; do cp "$f" "$HOME/$f.backup-$STAMP"; done
echo "Copies saved in your home folder (*.backup-$STAMP)"

# Restarts the site (and the background worker, if this server has one)
restart_site() {
  sudo systemctl restart bolokobul-puma
  systemctl list-unit-files bolokobul-sidekiq.service >/dev/null 2>&1 && sudo systemctl restart bolokobul-sidekiq
  return 0
}

restore() {
  echo "Something went wrong - putting Ruby $OLD back..."
  sudo ln -sfn "$OLD_TARGET" /opt/rubies/current
  for f in Gemfile Gemfile.lock .ruby-version; do cp "$HOME/$f.backup-$STAMP" "$f"; done
  restart_site
  sleep 15
  echo "Back on Ruby $OLD. Site answers: $(curl -s -o /dev/null -w '%{http_code}' https://bolokobul.com/about). Please send this to Claude."
  exit 1
}

echo "Switching to Ruby $NEW..."
sudo ln -sfn "$NEW_HOME" "/opt/rubies/ruby-$NEW"
sudo ln -sfn "$NEW_HOME" /opt/rubies/current
hash -r
sudo /opt/rubies/current/bin/gem install bundler -v 2.6.9 --no-document --conservative --silent || restore
sed -i "s/^ruby '[0-9.]*'/ruby '$NEW'/" Gemfile
echo "ruby-$NEW" > .ruby-version
/opt/rubies/current/bin/bundle lock >/dev/null || restore
/opt/rubies/current/bin/bundle install --quiet || restore

restart_site
sleep 20
CODE=$(curl -s -o /dev/null -w '%{http_code}' https://bolokobul.com/about)
[ "$CODE" = "200" ] || restore
RUNNING=$(cd "$APP" && /opt/rubies/current/bin/bundle exec ruby -e 'print RUBY_VERSION' 2>/dev/null)

echo "Site is up on Ruby $RUNNING (answer $CODE)."
echo
echo "===== Send everything below this line to Claude ====="
git diff --no-color Gemfile Gemfile.lock .ruby-version
echo "===== End ====="
