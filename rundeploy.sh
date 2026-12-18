#!/usr/bin/env bash
#
# Copyright (C) 2017-2021 CERN.
#
# Zenodo is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License as
# published by the Free Software Foundation; either version 2 of the
# License, or (at your option) any later version.
#
# Zenodo is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
# General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with Zenodo; if not, write to the Free Software Foundation, Inc.,
# 59 Temple Place, Suite 330, Boston, MA 02111-1307, USA.
#
# In applying this license, CERN does not waive the privileges and immunities
# granted to it by virtue of its status as an Intergovernmental Organization or
# submit itself to any jurisdiction.

set -e

cd databags
mv navigation.json navigation_local.json
mv prefix.ini prefix_local.ini
ln -s navigation_deploy.json navigation.json
ln -s prefix_deploy.ini prefix.ini
cd ..

# Start ssh-agent
eval $(ssh-agent -s)

# Make sure to kill the ssh-agent process and restore
# configs/atom.ini and zenodo-docs-user.lektorproject on EXIT
cleanup() {
  kill -9 "$SSH_AGENT_PID" 2>/dev/null || true

  if [ -f configs/atom.ini.disabled ]; then
    mv configs/atom.ini.disabled configs/atom.ini
  fi
  sed -i '\#^url = https://blog.zenodo.org$#d' zenodo-docs-user.lektorproject
}
trap cleanup EXIT

mv content/ content_root/
ln -s content_root/help content

# configs/atom.ini is only relevant to the blog build: hide
# it until the blog section builds.
mv configs/atom.ini configs/atom.ini.disabled

# Setup and build help pages
ssh-add -D
ssh-add - <<< "${HELP_SSH_PRIVATE_KEY}"
lektor clean --yes
lektor build
python pagefind_index.py "$(lektor project-info --output-path)"
ls -l
lektor deploy ghpageshelp
rm content

# Setup and build about pages
ssh-add -D
ssh-add - <<< "${ABOUT_SSH_PRIVATE_KEY}"
ln -s content_root/about content
lektor clean --yes
lektor build
lektor deploy ghpagesabout
rm content

# Setup and build blog pages
ssh-add -D
ssh-add - <<< "${BLOG_SSH_PRIVATE_KEY}"
ln -s content_root/blog content
mv configs/atom.ini.disabled configs/atom.ini
# lektor-atom needs [project] url to build the feed's absolute links.
# Inject it only for this build
sed -i '/^\[project\]$/a url = https://blog.zenodo.org' zenodo-docs-user.lektorproject
lektor clean --yes
lektor build
sed -i '\#^url = https://blog.zenodo.org$#d' zenodo-docs-user.lektorproject
lektor deploy ghpagesblog
rm content

mv content_root/ content/
rm databags/navigation.json
mv databags/navigation_local.json databags/navigation.json
